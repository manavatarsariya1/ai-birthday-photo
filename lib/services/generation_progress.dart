import 'dart:math' as math;

/// Shown percent of a creation, smoothed from the server's `progress`
/// (which jumps, e.g. 24 → 48 → 95, and can stay the same for a long time).
///
/// - Behind the server value: moves up to it quickly (12 → 24 in a few
///   seconds).
/// - At or past it: keeps creeping up very slowly, slower the higher it is,
///   never past [maxCreep] — so it never looks stuck.
/// - Never goes back (a lower server value is ignored).
/// - Server says 100 (or the job is done): shows 100 right away.
///
/// Pure Dart: used by the Generation screen and by the background
/// notification isolate, so both show the same kind of progress.
class GenerationProgress {
  GenerationProgress({int introPercent = 0})
    : _target = introPercent.clamp(0, 100);

  /// Highest a creep can reach without the server saying more.
  static const double maxCreep = 98;

  /// Starting goal before the server has said anything.
  static const int introPercent = 18;

  double _shown = 0;
  int _target;

  int get value => _shown.floor().clamp(0, 100);
  bool get isDone => _shown >= 100;

  /// New value from the server (ignored when lower than before).
  void setServer(int? progress) {
    if (progress == null) return;
    final p = progress.clamp(0, 100);
    if (p > _target) _target = p;
    if (p >= 100) _shown = 100;
  }

  void complete() {
    _target = 100;
    _shown = 100;
  }

  /// Moves on by [seconds] of time.
  void step(double seconds) {
    if (seconds <= 0 || _shown >= 100) return;
    if (_target >= 100) {
      _shown = 100;
      return;
    }
    if (_shown < _target) {
      // Catch up: about 30% of the gap a second, at least 4% a second.
      final gap = _target - _shown;
      final move = math.max(gap * (1 - math.exp(-0.35 * seconds)), 4 * seconds);
      _shown = math.min(_target.toDouble(), _shown + move);
      return;
    }
    // Waiting for the server: creep slowly (1% every ~4 s low down, much
    // slower near the end).
    final double perSecond;
    if (_shown < 40) {
      perSecond = 0.25;
    } else if (_shown < 65) {
      perSecond = 0.15;
    } else if (_shown < 80) {
      perSecond = 0.1;
    } else if (_shown < 90) {
      perSecond = 0.05;
    } else {
      perSecond = 0.02;
    }
    _shown = math.min(maxCreep, _shown + perSecond * seconds);
  }
}
