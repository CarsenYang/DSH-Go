import 'dart:io';

import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/session_sync_host.dart';

// End-to-end reproduction of the remote-history hole, one layer below the
// `acceptSnapshot` unit tests: real client + controller, a *tail* resync
// snapshot that repairs the gap through session/page, whose follow epoch then
// retires before the app layer applies it. The old gate dropped the whole
// snapshot, so the repaired seqs stranded below the client's already-advanced
// cursor as a permanent hole. The fix must apply the additive resync snapshot
// and keep the history that was already on screen.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a tail resync snapshot applied after its epoch retires fills the hole and keeps old history', () async {
    await HttpOverrides.runWithHttpOverrides(() async {
      // Fire the epoch retirement exactly in the window the real `_loop` opens:
      // after the client emitted the snapshot (and already advanced `_lastSeq`
      // to its cursor in `_onSnapshot`), but before the controller's listener
      // runs. The `observe` tap sits inside `watch()` right before that
      // listener, so this is deterministic — no socket race needed.
      var armRetire = false;
      final h = await SyncHarness.start(
        observe: (event) {
          if (armRetire && event is SessionSnapshotEvent && event.isResync) {
            event.followEpoch?.retire();
            armRetire = false;
          }
        },
      );
      try {
        // Initial full snapshot: turn 1 started at seq 0 (the "old history").
        expect(h.observedTurns, [1]);

        // Disconnect: a new mux generation opens a follow we hold, standing in
        // for turns the phone produced while it was away.
        await h.enter('new-mux-ready-snapshot-held');

        // The missing durable middle (seq 1..2) is only reachable via history().
        h.host.handlers['session/page'] = (args) => {
              'ok': true,
              'value': {
                'records': [syncEvent('turn/end', 1, 1), syncEvent('turn/start', 2, 2)],
                'hasMore': false,
              },
            };

        armRetire = true;
        final pending = h.follows.last;
        // Non-full tail snapshot: cursor 3, but records only carry the tail
        // (seq 3). firstSeq 3 > _lastSeq+1 forces _fill(from 1, before 3).
        pending.socket.item(pending.id, {
          ...syncSnapshot(2),
          'cursor': 3,
          'records': [syncEvent('step/start', 3, 2)],
        });

        await waitSync(
          () => h.chat.events.whereType<TurnStartedEvent>().length == 2,
          'repaired tail resync applied (hole filled)',
        );

        // Hole filled: turn 2 (seq 2) and turn 1's end (seq 1) exist only if the
        // resync snapshot's repaired events were applied.
        expect(h.chat.events.whereType<TurnStartedEvent>().map((e) => e.turn), [1, 2]);
        expect(h.chat.events.whereType<TurnEndedEvent>().map((e) => e.turn), contains(1));
        // Old history retained: turn 1's start (seq 0) survived the merge.
        expect(h.chat.events.whereType<TurnStartedEvent>().map((e) => e.turn), contains(1));
        // Every repaired/continued seq (1, 2 = fill; 3 = tail) landed exactly once.
        expect(h.chat.events.map((e) => e.seq), containsAll([0, 1, 2, 3]));
      } finally {
        await h.close();
      }
    }, RealSyncHttp());
  });
}
