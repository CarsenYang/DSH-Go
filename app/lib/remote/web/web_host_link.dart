import 'dart:async';
import 'dart:io';

import 'package:dsh_client/dsh_client.dart';

import '../../l10n/l10n.dart';
import '../link_status.dart';
import 'web_host_config.dart';
import 'web_login.dart';

/// Builds the client for one Web host from its stored session cookie.
typedef WebClientConnector = Future<DshClient> Function({required Uri baseUri, required DshCookie cookie});

Future<DshClient> _defaultConnector({required Uri baseUri, required DshCookie cookie}) =>
    DshClient.connect(baseUri: baseUri, cookie: cookie, backgroundLists: true);

/// A DSH that already runs behind an HTTP login gateway, reached directly over
/// HTTPS/WSS.
///
/// Unlike an SSH host there is no remote process to start and no tunnel: the
/// only credential is the gateway's session cookie, minted by
/// [loginToWebGateway] and kept in the SecretStore. The mux reconnects by
/// itself across network changes; this link only maps its state to the visible
/// status and turns "the gateway no longer accepts the cookie" into a
/// re-sign-in the person can act on.
class WebHostLink implements HostLink {
  WebHostLink({
    required this.config,
    required this.loadCookie,
    WebClientConnector? connectClient,
    Stream<void>? kicks,
  }) : _connectClient = connectClient ?? _defaultConnector {
    _kickSub = kicks?.listen((_) => kick());
  }

  final WebHostConfig config;

  /// The stored gateway cookie value, or null when the person must sign in.
  final Future<String?> Function() loadCookie;
  final WebClientConnector _connectClient;
  StreamSubscription<void>? _kickSub;

  final _statuses = StreamController<HostLinkStatus>.broadcast(sync: true);
  final _clients = StreamController<DshClient>.broadcast();
  StreamSubscription<DshConnectionState>? _muxSub;

  HostLinkStatus _status = HostLinkStatus.idle;
  DshClient? _client;
  bool _closed = false;

  @override
  HostLinkStatus get status => _status;

  @override
  Stream<HostLinkStatus> get statuses => _statuses.stream;

  @override
  DshClient? get currentClient => _client;

  @override
  Stream<DshClient> get clients => _clients.stream;

  @override
  Future<DshClient> open() async {
    _checkOpen();
    final existing = _client;
    if (existing != null && _status.isConnected) return existing;

    _emit(const HostLinkStatus(HostLinkPhase.connecting, step: HostLinkStep.login));

    String? value;
    try {
      value = await loadCookie();
    } catch (e) {
      throw HostLinkError(HostLinkErrorKind.notLoggedIn, appL10n.remoteErrDshSignInExpired, detail: '$e');
    }
    if (value == null || value.trim().isEmpty) {
      throw HostLinkError(HostLinkErrorKind.notLoggedIn, appL10n.remoteErrDshSignInExpired);
    }

    final DshClient client;
    try {
      client = await _connectClient(
        baseUri: config.uri,
        cookie: DshCookie(name: gatewayCookieName, value: value.trim(), authority: config.uri.authority),
      );
    } on DshHttpException catch (e) {
      throw HostLinkError(
        e.statusCode == 401 || e.statusCode == 403 ? HostLinkErrorKind.authFailed : HostLinkErrorKind.loginFailed,
        e.statusCode == 401 || e.statusCode == 403 ? appL10n.remoteErrDshSignInExpired : appL10n.remoteErrDshSignIn,
        detail: '$e',
      );
    } on SocketException catch (e) {
      throw HostLinkError(HostLinkErrorKind.unreachable, appL10n.remoteErrSshAddressUnresponsive(config.uri.host), detail: e.message, retryable: true);
    } on TimeoutException {
      throw HostLinkError(HostLinkErrorKind.unreachable, appL10n.remoteErrSshAddressUnresponsive(config.uri.host), retryable: true);
    } on DshException catch (e) {
      throw HostLinkError(
        HostLinkErrorKind.unreachable,
        appL10n.remoteErrSshAddressUnresponsive(config.uri.host),
        detail: '$e',
        retryable: true,
      );
    }

    if (_closed) {
      await client.close().catchError((_) {});
      throw StateError('link closed');
    }
    _client = client;
    _watchMux(client);
    _emit(HostLinkStatus(HostLinkPhase.connected, completed: HostLinkStep.values.toSet()));
    return client;
  }

  void _watchMux(DshClient client) {
    unawaited(_muxSub?.cancel());
    _muxSub = client.mux.states.listen((state) {
      if (_closed || !identical(client, _client)) return;
      switch (state) {
        case DshConnectionState.connected:
          if (!_status.isConnected) {
            _emit(HostLinkStatus(HostLinkPhase.connected, completed: HostLinkStep.values.toSet()));
          }
        case DshConnectionState.reconnecting:
          if (_status.isConnected) {
            _emit(HostLinkStatus(HostLinkPhase.reconnecting, attempt: 1, nextRetryAt: null));
          }
        case DshConnectionState.unauthorized:
          _emit(HostLinkStatus(
            HostLinkPhase.failed,
            error: HostLinkError(HostLinkErrorKind.authFailed, appL10n.remoteErrDshSignInExpired),
          ));
        case DshConnectionState.idle:
        case DshConnectionState.connecting:
        case DshConnectionState.closed:
          break;
      }
    });
  }

  @override
  void kick() {
    final client = _client;
    if (client == null) return;
    if (client.mux.state == DshConnectionState.reconnecting ||
        client.mux.state == DshConnectionState.closed ||
        client.mux.state == DshConnectionState.unauthorized) {
      client.mux.reconnect();
    }
  }

  @override
  void retry() {
    final client = _client;
    if (client != null) {
      client.mux.reconnect();
      return;
    }
    unawaited(_reopen());
  }

  Future<void> _reopen() async {
    try {
      final client = await open();
      if (!_clients.isClosed) _clients.add(client);
    } catch (_) {
      // Shown through the status stream.
    }
  }

  void _emit(HostLinkStatus status) {
    _status = status;
    if (!_statuses.isClosed) _statuses.add(status);
  }

  void _checkOpen() {
    if (_closed) throw StateError('link closed');
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _emit(HostLinkStatus.idle);
    await _kickSub?.cancel();
    _kickSub = null;
    await _muxSub?.cancel();
    _muxSub = null;
    final client = _client;
    _client = null;
    await client?.close().catchError((_) {});
    await _statuses.close();
    await _clients.close();
  }
}
