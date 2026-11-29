import 'package:dsh_app/state/chat_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('acceptSnapshot — follow-ownership gate', () {
    test('a resync snapshot that still advances the transcript is applied even after its follow epoch retires', () {
      // The bug: the client already filled the gap and advanced its cursor, but
      // the app dropped the resync snapshot because the epoch had retired while
      // the frame was in flight — stranding those seqs as a permanent hole.
      expect(
        acceptSnapshot(
          isResync: true,
          epochCurrent: false,
          sameMux: false,
          snapshotCursor: 5,
          transcriptCursor: 2,
        ),
        isTrue,
      );
    });

    test('a resync snapshot that cannot advance the transcript is dropped', () {
      expect(
        acceptSnapshot(
          isResync: true,
          epochCurrent: false,
          sameMux: false,
          snapshotCursor: 2,
          transcriptCursor: 5,
        ),
        isFalse,
      );
    });

    test('a replacement (non-resync) snapshot from a retired epoch is dropped — it clears the log', () {
      expect(
        acceptSnapshot(
          isResync: false,
          epochCurrent: false,
          sameMux: true,
          snapshotCursor: 9,
          transcriptCursor: 2,
        ),
        isFalse,
      );
    });

    test('a current-epoch snapshot is always accepted', () {
      expect(
        acceptSnapshot(
          isResync: false,
          epochCurrent: true,
          sameMux: true,
          snapshotCursor: 2,
          transcriptCursor: 2,
        ),
        isTrue,
      );
    });
  });
}
