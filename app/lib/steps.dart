import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart' as frb;

import 'host.dart';
import 'src/rust/api.dart' as core;
import 'src/rust/api/model.dart';

/// Steps: what was on the screen, and the requests of that moment. The core makes and keeps them
/// (`steps.rs`); the host films the screen for it while the user lets it (ScreenFilmService.kt).
final steps = Steps();

class Steps extends ChangeNotifier {
  /// Oldest first, without those swiped away.
  List<StepInfo> list = const [];

  /// All that the core has.
  List<StepInfo> _all = const [];

  /// Swiped away: deleted once their Undo is over.
  final _hidden = <int>{};

  /// The screen is to be filmed along with the capture. Not saved: Android asks every time.
  bool wanted = false;

  /// It is filmed now.
  bool filming = false;

  /// The filming ended and the capture goes on: Android does so when the phone is locked or another
  /// app films, the user from the status bar.
  bool ended = false;

  int _revision = 0;
  bool _asking = false;

  /// Turns the filming on or off: at once while the capture runs, else with the next Start.
  Future<void> want(bool on, {required bool capturing}) async {
    wanted = on;
    ended = false;
    notifyListeners();
    if (!on) return _stop();
    if (capturing) await captureStarted();
  }

  /// Android's question comes now, not before Start: its answer is good for one filming.
  Future<void> captureStarted() async {
    if (!wanted || filming || _asking) return;
    _asking = true;
    try {
      final allowed = await Host.startFilm();
      filming = allowed == true;
      ended = allowed == null;
    } catch (e) {
      debugPrint('film: $e');
    } finally {
      _asking = false;
    }
    if (!filming) wanted = false;
    notifyListeners();
  }

  Future<void> captureStopped() => _stop();

  Future<void> _stop() async {
    if (!filming) return;
    filming = false;
    notifyListeners();
    await Host.stopFilm();
  }

  /// The host's filming ended: by [_stop], or by Android.
  void filmStopped() {
    if (!filming) return;
    filming = wanted = false;
    ended = true;
    notifyListeners();
  }

  /// The interface came back to a filming that went on without it.
  Future<void> resume() async {
    filming = wanted = await Host.filming();
    notifyListeners();
  }

  /// The core's steps changed.
  Future<void> refresh(int revision) async {
    if (revision == _revision) return;
    _revision = revision;
    try {
      final next = await core.stepsList();
      // A newer read is on its way.
      if (revision != _revision) return;
      _show(next);
    } catch (e) {
      debugPrint('steps: $e');
    }
  }

  void _show(List<StepInfo> next) {
    _all = next;
    final ids = {for (final s in next) s.id};
    _hidden.retainWhere(ids.contains);
    list = _hidden.isEmpty ? next : [for (final s in next) if (!_hidden.contains(s.id)) s];
    notifyListeners();
  }

  /// Takes a step out of the list until [restore] or [delete].
  void hide(int id) {
    _hidden.add(id);
    _show(_all);
  }

  void restore(int id) {
    _hidden.remove(id);
    _show(_all);
  }

  /// Deletes steps with their pictures; the requests stay.
  Future<void> delete(Iterable<int> ids) async {
    final gone = ids.toList();
    if (gone.isEmpty) return;
    _hidden.addAll(gone);
    _show(_all);
    try {
      await core.stepsDelete(ids: frb.Int64List.fromList(gone));
    } catch (e) {
      debugPrint('steps: $e');
    }
  }

  /// The step request [id] is in, with its place in the list.
  (int, StepInfo)? of(int id) {
    // These lists hold big integers, which are equal to no int.
    bool has(frb.Int64List flows) => flows.any((f) => f.toInt() == id);
    return list.indexed.where((s) => has(s.$2.flows) || has(s.$2.background)).firstOrNull;
  }

  @visibleForTesting
  void debugSet(List<StepInfo> next) {
    _hidden.clear();
    _show(next);
  }
}

/// A picture of a step: read from the core once, then kept by Flutter's cache of pictures.
@immutable
class StepImage extends ImageProvider<StepImage> {
  const StepImage(this.step, {required this.after});
  final int step;
  final bool after;

  @override
  Future<StepImage> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(StepImage key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(codec: _load(decode), scale: 1);

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    final bytes = await core.stepPicture(step: step, after: after);
    if (bytes == null) throw StateError('the picture is gone');
    return decode(await ui.ImmutableBuffer.fromUint8List(bytes));
  }

  @override
  bool operator ==(Object other) => other is StepImage && other.step == step && other.after == after;

  @override
  int get hashCode => Object.hash(step, after);
}
