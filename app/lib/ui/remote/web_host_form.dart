import 'dart:async';

import 'package:dsh_client/dsh_client.dart' show DshClient, DshCookie;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../remote/web/web_host_config.dart';
import '../../remote/web/web_login.dart';
import '../../state/hosts_state.dart';
import '../providers/provider_widgets.dart' show FormFieldBlock, FormFieldGroup;
import '../settings/settings_widgets.dart';
import '../shell/page_frame.dart';
import '../theme/app_icons.dart';

/// Add or edit a Web host: a DSH that already runs behind an HTTP login
/// gateway, reached by address and account instead of an SSH tunnel.
///
/// "测试连接" signs in for real (it mints the session cookie) and opens the
/// session list, so a wrong password or a closed gateway shows up here rather
/// than on the chat screen.
class WebHostFormPage extends ConsumerStatefulWidget {
  const WebHostFormPage({super.key, this.existing});

  /// Null to add a new host.
  final WebHostConfig? existing;

  @override
  ConsumerState<WebHostFormPage> createState() => _WebHostFormPageState();
}

class _WebHostFormPageState extends ConsumerState<WebHostFormPage> {
  late final String _id = widget.existing?.id ?? WebHostConfig.newId();
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _address = TextEditingController(text: widget.existing?.baseUrl ?? '');
  late final _username = TextEditingController(text: widget.existing?.username ?? '');
  final _password = TextEditingController();

  bool _obscure = true;
  bool _busy = false;
  String? _error;
  String? _notice;

  bool get _editing => widget.existing != null;

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  /// The typed host, or null (with [_error] set) when a field is unusable.
  WebHostConfig? _draft() {
    final baseUrl = WebHostConfig.normalizeBaseUrl(_address.text);
    final username = _username.text.trim();
    if (baseUrl == null) {
      setState(() => _error = context.l10n.remoteSshAddressRequired);
      return null;
    }
    if (username.isEmpty) {
      setState(() => _error = context.l10n.remoteSshUsernameRequired);
      return null;
    }
    final name = _name.text.trim();
    return WebHostConfig(
      id: _id,
      name: name.isEmpty ? Uri.parse(baseUrl).host : name,
      baseUrl: baseUrl,
      username: username,
    );
  }

  /// Signs in and returns the minted session cookie.
  Future<String> _signIn(WebHostConfig config) async {
    if (_password.text.isEmpty) {
      throw WebLoginException(WebLoginFailure.badCredentials, context.l10n.remoteSshPasswordRequired);
    }
    final cookie = await loginToWebGateway(
      baseUri: config.uri,
      username: config.username,
      password: _password.text,
    );
    return cookie.value;
  }

  Future<void> _test() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final config = _draft();
    if (config == null) return;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    DshClient? client;
    try {
      final value = await _signIn(config);
      client = await DshClient.connect(
        baseUri: config.uri,
        cookie: DshCookie(name: gatewayCookieName, value: value, authority: config.uri.authority),
        backgroundLists: true,
      );
      final sessions = await client.listSessions();
      if (mounted) {
        setState(() => _notice = '${context.l10n.remoteConnected} · ${sessions.length}');
      }
    } on WebLoginException catch (e) {
      if (mounted) setState(() => _error = e.detail == null ? e.message : '${e.message}（${e.detail}）');
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      await client?.close().catchError((_) {});
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final config = _draft();
    if (config == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // A new host, or a new address/account: prove the sign-in works before
      // saving. A rename alone keeps the session that already works.
      String? cookie;
      final previous = widget.existing;
      final sameTarget = previous != null &&
          previous.baseUrl == config.baseUrl &&
          previous.username == config.username;
      if (!sameTarget || _password.text.isNotEmpty) {
        cookie = await _signIn(config);
      }
      final saved = await ref.read(hostsProvider.notifier).saveWeb(config, cookie: cookie);
      if (!mounted) return;
      if (!saved) {
        setState(() => _error = context.l10n.commonSaveFailed);
        return;
      }
      Navigator.of(context).pop(config);
    } on WebLoginException catch (e) {
      if (mounted) setState(() => _error = e.detail == null ? e.message : '${e.message}（${e.detail}）');
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(context.l10n.remoteDeleteHostTitle(_name.text.trim().isEmpty ? _address.text.trim() : _name.text.trim())),
        content: Text(context.l10n.remoteDeleteHostBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(context.l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.pop(dialog, true), child: Text(context.l10n.remoteDeleteHost)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await ref.read(hostsProvider.notifier).removeWeb(_id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    return AppPage.list(
      title: _editing ? l10n.remoteEditHost : l10n.remoteConnectComputer,
      subtitle: Text(l10n.remoteSshHostIntro),
      children: [
        SettingsSection(
          title: l10n.remoteHostBasicInfo,
          children: [
            FormFieldGroup(
              children: [
                FormFieldBlock(
                  label: l10n.commonName,
                  child: TextField(
                    controller: _name,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(hintText: l10n.remoteHostNameHint),
                  ),
                ),
                FormFieldBlock(
                  label: l10n.remoteHost,
                  child: TextField(
                    controller: _address,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(hintText: l10n.remoteHostAddressHint),
                  ),
                ),
              ],
            ),
          ],
        ),
        SettingsSection(
          title: l10n.remoteAuthentication,
          children: [
            FormFieldGroup(
              children: [
                FormFieldBlock(
                  label: l10n.remoteUsername,
                  child: TextField(
                    controller: _username,
                    autocorrect: false,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(hintText: 'admin'),
                  ),
                ),
                FormFieldBlock(
                  label: l10n.remotePassword,
                  child: TextField(
                    controller: _password,
                    obscureText: _obscure,
                    obscuringCharacter: '•',
                    autocorrect: false,
                    enableSuggestions: false,
                    enableIMEPersonalizedLearning: false,
                    keyboardType: TextInputType.visiblePassword,
                    decoration: InputDecoration(
                      suffixIcon: IconButton(
                        tooltip: _obscure ? l10n.remoteShow : l10n.commonHide,
                        icon: Icon(_obscure ? AppIcons.showSecret : AppIcons.hideSecret, size: 20),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(_error!, style: TextStyle(color: colors.error)),
          ),
        if (_notice != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(_notice!, style: TextStyle(color: colors.primary)),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: _busy ? null : () => unawaited(_test()),
                  icon: _busy
                      ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(AppIcons.testConnection, size: 19),
                  label: Text(_busy ? l10n.remoteTesting : l10n.remoteTestConnection),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _busy ? null : () => unawaited(_save()),
                  child: Text(l10n.commonSave),
                ),
              ),
            ],
          ),
        ),
        if (_editing)
          Padding(
            padding: const EdgeInsets.only(bottom: 24),
            child: Center(
              child: TextButton.icon(
                onPressed: _busy ? null : () => unawaited(_delete()),
                icon: const Icon(AppIcons.delete, size: 19),
                label: Text(l10n.remoteDeleteHost),
              ),
            ),
          ),
      ],
    );
  }
}
