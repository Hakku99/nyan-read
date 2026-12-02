import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/modules/reader/page_turn_input_gate.dart';

void main() {
  Duration at(int ms) => Duration(milliseconds: ms);

  test('duplicate dispatch of one tap is dropped', () {
    final gate = PageTurnInputGate();
    expect(gate.offer(forward: true, at: at(0)), isTrue);
    expect(gate.offer(forward: true, at: at(5)), isFalse);
  });

  test('tap during a running turn is queued and runs after it', () {
    final gate = PageTurnInputGate();
    gate.offer(forward: true, at: at(0));
    expect(gate.take(at(0)).forward, isTrue);

    // Second real tap 120ms later, while the first turn animates.
    expect(gate.offer(forward: true, at: at(120)), isTrue);
    expect(gate.take(at(120)).forward, isNull);

    gate.finish(succeeded: true);
    // Turn ended at 300ms, past the min interval: queued tap starts.
    expect(gate.take(at(300)).forward, isTrue);
    expect(gate.hasQueued, isFalse);
  });

  test('queued tap waits out the min interval after a fast turn', () {
    final gate = PageTurnInputGate();
    gate.offer(forward: true, at: at(0));
    gate.take(at(0));
    gate.offer(forward: false, at: at(80));
    gate.finish(succeeded: true);

    final early = gate.take(at(100));
    expect(early.forward, isNull);
    expect(early.retryAfter, const Duration(milliseconds: 120));
    expect(gate.take(at(220)).forward, isFalse);
  });

  // Runs every queued turn to completion, 500ms apart (a real turn's length).
  List<bool> drain(PageTurnInputGate gate, int from) {
    final turned = <bool>[];
    for (var t = from;; t += 500) {
      final next = gate.take(at(t)).forward;
      if (next == null) return turned;
      turned.add(next);
      gate.finish(succeeded: true);
    }
  }

  test('four fast taps turn four pages (audit N11)', () {
    final gate = PageTurnInputGate();
    gate.offer(forward: true, at: at(0));
    expect(gate.take(at(0)).forward, isTrue); // first tap starts at once
    for (var i = 1; i < 4; i++) {
      gate.offer(forward: true, at: at(i * 150));
    }
    gate.finish(succeeded: true);
    expect(drain(gate, 500), [true, true, true]);
  });

  test('queue is capped at maxQueued behind the running turn', () {
    final gate = PageTurnInputGate();
    gate.offer(forward: true, at: at(0));
    gate.take(at(0));
    for (var i = 1; i <= 6; i++) {
      gate.offer(forward: true, at: at(i * 100));
    }
    gate.finish(succeeded: true);
    expect(drain(gate, 1000), hasLength(PageTurnInputGate.maxQueued));
  });

  test('an opposite tap cancels one queued turn', () {
    final gate = PageTurnInputGate();
    gate.offer(forward: true, at: at(0));
    gate.take(at(0));
    gate.offer(forward: true, at: at(100));
    gate.offer(forward: true, at: at(200));
    gate.offer(forward: false, at: at(300));
    gate.finish(succeeded: true);
    expect(drain(gate, 500), [true]);
  });

  test('opposite taps beyond the queue turn the other way', () {
    final gate = PageTurnInputGate();
    gate.offer(forward: true, at: at(0));
    gate.take(at(0));
    gate.offer(forward: true, at: at(100));
    gate.offer(forward: false, at: at(200));
    gate.offer(forward: false, at: at(300));
    gate.finish(succeeded: true);
    expect(drain(gate, 500), [false]);
  });

  test('clearQueue drops every waiting turn', () {
    final gate = PageTurnInputGate();
    gate.offer(forward: true, at: at(0));
    gate.take(at(0));
    gate.offer(forward: true, at: at(100));
    gate.offer(forward: true, at: at(200));
    gate.clearQueue();
    gate.finish(succeeded: true);
    expect(gate.hasQueued, isFalse);
    expect(drain(gate, 500), isEmpty);
  });

  test('cancelled turn drops the queue', () {
    final gate = PageTurnInputGate();
    gate.offer(forward: true, at: at(0));
    gate.take(at(0));
    gate.offer(forward: true, at: at(100));
    gate.offer(forward: true, at: at(200));
    gate.finish(succeeded: false);
    expect(gate.take(at(400)).forward, isNull);
  });

  test('busy stays true while a chained turn waits out the interval', () {
    final gate = PageTurnInputGate();
    addTearDown(gate.dispose);
    gate.offer(forward: true, at: at(0));
    gate.take(at(0));
    gate.offer(forward: true, at: at(60));
    gate.finish(succeeded: true); // a fast turn: landed at 100ms
    expect(gate.take(at(100)).forward, isNull);
    expect(gate.busy.value, isTrue, reason: 'shield must not lift (N17)');
    expect(gate.take(at(220)).forward, isTrue);
    gate.finish(succeeded: true);
    expect(gate.busy.value, isFalse);
  });

  test('clearing the queue releases busy when nothing is in flight', () {
    final gate = PageTurnInputGate();
    addTearDown(gate.dispose);
    gate.offer(forward: true, at: at(0));
    gate.take(at(0));
    gate.finish(succeeded: true);
    gate.offer(forward: true, at: at(100)); // waits for the interval
    expect(gate.busy.value, isTrue);
    gate.clearQueue();
    expect(gate.busy.value, isFalse);
  });

  test('busy is listenable and cleared on every finish', () {
    final gate = PageTurnInputGate();
    addTearDown(gate.dispose);
    final seen = <bool>[];
    gate.busy.addListener(() => seen.add(gate.busy.value));
    gate.offer(forward: true, at: at(0));
    gate.take(at(0));
    gate.finish(succeeded: true);
    gate.offer(forward: true, at: at(400));
    gate.take(at(400));
    gate.finish(succeeded: false);
    expect(seen, [true, false, true, false]);
  });
}
