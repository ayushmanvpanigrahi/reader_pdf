import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_reader/features/library/data/cover/thumbnail_queue.dart';
import 'package:pdf_reader/features/library/domain/cover/cover_thumbnail_service.dart';

Future<void> _pump() => Future<void>.delayed(Duration.zero);

void main() {
  test('never runs more than maxConcurrent tasks', () async {
    final queue = ThumbnailQueue(maxConcurrent: 2);
    final gates = List.generate(3, (_) => Completer<CoverResult>());
    final started = <int>[];

    for (var i = 0; i < 3; i++) {
      final index = i;
      queue.submit(() {
        started.add(index);
        return gates[index].future;
      });
    }
    await _pump();

    expect(started, hasLength(2));
    expect(queue.runningCount, 2);
    expect(queue.pendingCount, 1);

    gates[0].complete(CoverReady(File('a.png')));
    await _pump();
    await _pump();

    expect(queue.runningCount, 2);
    expect(started, hasLength(3));
    for (final gate in gates) {
      if (!gate.isCompleted) gate.complete(CoverReady(File('done.png')));
    }
    await _pump();
    expect(queue.runningCount, 0);
  });

  test('runs newest queued task first (LIFO)', () async {
    final queue = ThumbnailQueue(maxConcurrent: 1);
    final firstGate = Completer<CoverResult>();
    final started = <String>[];

    queue.submit(() {
      started.add('first');
      return firstGate.future;
    });
    final second = queue.submit(() async {
      started.add('second');
      return CoverReady(File('second.png'));
    });
    final third = queue.submit(() async {
      started.add('third');
      return CoverReady(File('third.png'));
    });
    await _pump();

    expect(started, ['first']);
    firstGate.complete(CoverReady(File('first.png')));
    await second.future;
    await third.future;

    expect(started, ['first', 'third', 'second']);
  });

  test('cancelled queued jobs do not run', () async {
    final queue = ThumbnailQueue(maxConcurrent: 1);
    final gate = Completer<CoverResult>();
    var ran = 0;

    queue.submit(() {
      ran++;
      return gate.future;
    });
    final cancelled = queue.submit(() async {
      ran++;
      return CoverReady(File('should-not-run.png'));
    });
    cancelled.cancel();

    gate.complete(CoverReady(File('first.png')));
    await _pump();
    await _pump();

    final result = await cancelled.future;
    expect(result, isA<CoverUnavailable>());
    expect((result as CoverUnavailable).reason, CoverFailureReason.cancelled);
    expect(ran, 1);
  });

  test('a throwing task does not stall the queue', () async {
    final queue = ThumbnailQueue(maxConcurrent: 1);
    final failing = queue.submit(
      () => Future<CoverResult>.error(StateError('render failed')),
    );
    final next = queue.submit(() async => CoverReady(File('ok.png')));

    await expectLater(failing.future, throwsA(isA<StateError>()));
    final result = await next.future;
    expect(result, isA<CoverReady>());
    expect(queue.runningCount, 0);
  });
}
