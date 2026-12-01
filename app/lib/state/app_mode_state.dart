// 模式: what the app is for right now — 工作 (the DSH chat, in either 界面),
// 伙伴 (the companion room) or 酒馆 (role play, docs/design/roleplay.md).
// 工作 is the home; the other two are full pages over it, so everything the
// home keeps running (links, shares, updates, notifications) keeps running.
//
// [AppModeState.startup] is kept: the next launch opens straight into that
// mode (lib/ui/modes/mode_switch.dart). Not to be confused with 界面
// (ui_mode_state.dart), which picks how 工作 is drawn.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppMode { work, companion, tavern }

class AppModeState {
  const AppModeState({this.startup = AppMode.work, this.loaded = false});

  /// The mode a launch opens in.
  final AppMode startup;
  final bool loaded;
}

class AppModeController extends Notifier<AppModeState> {
  static const key = 'app_mode.startup';

  @override
  AppModeState build() {
    unawaited(_load());
    return const AppModeState();
  }

  Future<void> _load() async {
    // 工作 is the only mode this build offers: 伴侣 and 酒馆 both need the
    // on-device engine or the dsh-go bridge, and a remote-only shell has
    // neither. A mode stored by an older build opens 工作 instead.
    //
    // The await is load-bearing: an async body runs synchronously until its
    // first await, and writing state while the notifier is still building is
    // invalid. Without the gap the launch gate never sees `loaded` and the
    // app sits on the bare backdrop forever (it did, on 2.0.0).
    try {
      await SharedPreferences.getInstance();
    } catch (_) {
      // No preferences backend (tests): 工作 all the same.
    }
    if (!state.loaded) state = const AppModeState(startup: AppMode.work, loaded: true);
  }

  Future<void> setStartup(AppMode mode) async {
    // This build offers 工作 only: 伴侣 and 酒馆 need the local engine or the
    // bridge, neither of which a remote-only shell has.
    final effective = AppMode.work;
    state = AppModeState(startup: effective, loaded: true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, effective.name);
    } catch (_) {}
  }
}

final appModeProvider = NotifierProvider<AppModeController, AppModeState>(AppModeController.new);
