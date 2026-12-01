import 'dart:async';
import 'dart:io';

import 'package:dsh_client/dsh_client.dart' show DshCookie;

import '../../l10n/l10n.dart';

/// Why a gateway sign-in failed, in the terms the UI can act on.
enum WebLoginFailure {
  /// The gateway answered and refused the username/password.
  badCredentials,

  /// No HTTP answer at all (DNS, TLS, timeout, offline).
  unreachable,

  /// The gateway answered something unexpected, or minted no session cookie.
  unexpected,
}

class WebLoginException implements Exception {
  const WebLoginException(this.failure, this.message, {this.detail, this.statusCode});

  final WebLoginFailure failure;

  /// One sentence for the UI.
  final String message;

  /// Raw technical detail (exception text, HTTP status) for "详情".
  final String? detail;

  final int? statusCode;

  @override
  String toString() => detail == null ? message : '$message ($detail)';
}

/// The cookie the DSH login gateway mints (`deploy/auth/server.mjs`):
/// `Set-Cookie: dsh_login=<random id>; Path=/; HttpOnly; SameSite=Lax`.
const gatewayCookieName = 'dsh_login';

/// Signs in to the HTTP login gateway in front of `dsh web`.
///
/// `POST /auth/login` with `username`, `password` and `next`, form encoded; the
/// gateway answers `303` plus the session cookie. That cookie is the only
/// credential the Harness behind the gateway expects, because a container
/// deployment disables `dsh web`'s own launch-token auth
/// (`deploy/scripts/disable-browser-auth.mjs`).
Future<DshCookie> loginToWebGateway({
  required Uri baseUri,
  required String username,
  required String password,
  Duration timeout = const Duration(seconds: 20),
  HttpClient? httpClient,
}) async {
  final client = httpClient ?? (HttpClient()..connectionTimeout = timeout);
  final ownsClient = httpClient == null;
  final authority = baseUri.hasPort ? '${baseUri.host}:${baseUri.port}' : baseUri.host;
  try {
    final request = await client
        .postUrl(baseUri.replace(path: '/auth/login'))
        .timeout(timeout);
    request
      ..followRedirects = false
      ..headers.contentType = ContentType('application', 'x-www-form-urlencoded', charset: 'utf-8')
      ..headers.set(HttpHeaders.acceptHeader, 'text/html')
      ..write(loginFormBody(username: username, password: password));
    final response = await request.close().timeout(timeout);
    // Drain the body so the connection can be reused or closed cleanly.
    await response.drain<void>().timeout(timeout);

    switch (response.statusCode) {
      case 301:
      case 302:
      case 303:
        final cookie = _sessionCookie(response.cookies);
        if (cookie != null) {
          return DshCookie(
            name: cookie.name,
            value: cookie.value,
            authority: authority,
            expiresAt: cookie.maxAge == null ? null : DateTime.now().add(Duration(seconds: cookie.maxAge!)),
          );
        }
        throw const WebLoginException(
          WebLoginFailure.unexpected,
          '登录成功但服务器没有下发会话 cookie',
          detail: 'no Set-Cookie on the login redirect',
        );
      case 200:
        // The gateway re-renders the form instead of redirecting.
        throw const WebLoginException(
          WebLoginFailure.badCredentials,
          '用户名或密码不对',
        );
      case 401:
      case 403:
        throw WebLoginException(
          WebLoginFailure.badCredentials,
          '用户名或密码不对',
          statusCode: response.statusCode,
        );
      default:
        throw WebLoginException(
          WebLoginFailure.unexpected,
          appL10n.remoteErrDshSignIn,
          detail: 'HTTP ${response.statusCode}',
          statusCode: response.statusCode,
        );
    }
  } on TimeoutException catch (e) {
    throw WebLoginException(
      WebLoginFailure.unreachable,
      appL10n.remoteErrSshAddressUnresponsive(authority),
      detail: '$e',
    );
  } on SocketException catch (e) {
    throw WebLoginException(
      WebLoginFailure.unreachable,
      appL10n.remoteErrSshAddressUnresponsive(authority),
      detail: e.message,
    );
  } on HandshakeException catch (e) {
    throw WebLoginException(
      WebLoginFailure.unreachable,
      appL10n.remoteErrAddressRejected(authority),
      detail: e.message,
    );
  } on HttpException catch (e) {
    throw WebLoginException(WebLoginFailure.unreachable, appL10n.remoteErrSshAddressUnresponsive(authority), detail: e.message);
  } finally {
    if (ownsClient) client.close(force: true);
  }
}

/// The session cookie of a login response: the gateway's own name when it is
/// there, otherwise the first cookie the redirect set.
Cookie? _sessionCookie(List<Cookie> cookies) {
  for (final cookie in cookies) {
    if (cookie.name == gatewayCookieName && cookie.value.isNotEmpty) return cookie;
  }
  for (final cookie in cookies) {
    if (cookie.value.isNotEmpty) return cookie;
  }
  return null;
}

/// Encodes [text] for a form body the way the gateway decodes it.
String formEncode(String text) => Uri.encodeQueryComponent(text);

/// The form body sent to `/auth/login`.
String loginFormBody({required String username, required String password}) =>
    'username=${formEncode(username)}&password=${formEncode(password)}&next=%2F';

