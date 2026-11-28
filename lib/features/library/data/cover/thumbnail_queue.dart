import 'dart:async';

import '../../domain/cover/cover_thumbnail_service.dart';

typedef CoverTask = Future<CoverResult> Function();

final class _Job {
  _Job(this.run);

  final CoverTask run;
  final completer = Completer<CoverResult>();
  bool started = false;
  bool cancelled = false;
}

/// Small LIFO render queue: at most [maxConcurrent] renders run at once.
///
/// Newest requests win (they belong to the currently visible cards). Cancelling
/// a job before it starts prevents the render entirely; a running render is
/// allowed to finish so its result is still cached for later reuse.
final class ThumbnailQueue {
  ThumbnailQueue({this.maxConcurrent = 2}) : assert(maxConcurrent > 0);

  final int maxConcurrent;
  final List<_Job> _stack = <_Job>[];
  int _running = 0;

  int get runningCount => _running;

  int get pendingCount => _stack.where((job) => !job.cancelled).length;

  CoverHandle submit(CoverTask run) {
    final job = _Job(run);
    _stack.add(job);
    _pump();
    return CoverHandle(job.completer.future, () {
      if (job.completer.isCompleted) return;
      if (!job.started) {
        job.cancelled = true;
        _stack.remove(job);
      }
      _complete(job, const CoverUnavailable(CoverFailureReason.cancelled));
    });
  }

  void _pump() {
    while (_running < maxConcurrent && _stack.isNotEmpty) {
      final job = _stack.removeLast();
      if (job.cancelled) {
        _complete(job, const CoverUnavailable(CoverFailureReason.cancelled));
        continue;
      }
      job.started = true;
      _running++;
      Future.sync(job.run)
          .then(
            (result) {
              _complete(job, result);
            },
            onError: (Object error, StackTrace stack) {
              if (!job.completer.isCompleted) {
                job.completer.completeError(error, stack);
              }
            },
          )
          .whenComplete(() {
            _running--;
            _pump();
          });
    }
  }

  static void _complete(_Job job, CoverResult result) {
    if (!job.completer.isCompleted) {
      job.completer.complete(result);
    }
  }
}
