import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../data/models/quran_models.dart';

class AudioController extends ChangeNotifier {
  /// [enableAudio] is false only in widget tests, where no platform audio
  /// channels exist. Playback calls then degrade to a visible notice.
  AudioController({bool enableAudio = true}) : _player = enableAudio ? AudioPlayer() : null {
    final player = _player;
    if (player == null) return;
    _stateSub = player.onPlayerStateChanged.listen(_onState);
    _positionSub = player.onPositionChanged.listen(_onPosition);
    _durationSub = player.onDurationChanged.listen(_onDuration);
    _completeSub = player.onPlayerComplete.listen((_) => _onComplete());
  }

  final AudioPlayer? _player;
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;
  StreamSubscription<void>? _completeSub;

  List<Verse> _queue = <Verse>[];
  int _index = 0;
  bool _playing = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  String? _error;
  String _label = 'Recitation';

  bool get playing => _playing;
  Duration get position => _position;
  Duration get duration => _duration;
  String? get error => _error;
  String get label => _label;
  String? get currentReference =>
      _queue.isEmpty ? null : '${_queue[_index].surahNumber}:${_queue[_index].numberInSurah}';

  Future<void> playVerse(Verse verse) =>
      playVerses(<Verse>[verse], label: '${verse.reference} · Alafasy');

  Future<void> playVerses(List<Verse> verses, {String label = 'Recitation'}) async {
    if (verses.isEmpty) return;
    _queue = List<Verse>.from(verses);
    _index = 0;
    _label = label;
    _error = null;
    await _playCurrent();
  }

  /// Plays an arbitrary URL, used for short-lived Supabase signed URLs of the
  /// user's own recitation recordings.
  Future<void> playUrl(String url, {required String label}) async {
    _queue = const <Verse>[];
    _index = 0;
    _label = label;
    _error = null;
    _position = Duration.zero;
    _duration = Duration.zero;
    final player = _player;
    if (player == null) {
      _playing = false;
      _error = 'Audio playback is unavailable in this environment.';
      notifyListeners();
      return;
    }
    notifyListeners();
    try {
      await player.play(UrlSource(url));
      _playing = true;
      _error = null;
    } on Object catch (error) {
      _playing = false;
      _error = 'Audio unavailable: $error';
    }
    notifyListeners();
  }

  Future<void> _playCurrent() async {
    final verse = _queue[_index];
    final player = _player;
    _position = Duration.zero;
    _duration = Duration.zero;
    if (player == null) {
      _playing = false;
      _error = 'Audio playback is unavailable in this environment.';
      notifyListeners();
      return;
    }
    notifyListeners();
    try {
      // Audio URLs come exclusively from the verified AlQuran Cloud CDN in the
      // bundled dataset. No recording or generated audio is used.
      await player.play(UrlSource(verse.audioUrl));
      _playing = true;
      _error = null;
    } on Object catch (error) {
      _playing = false;
      _error = 'Audio unavailable offline: $error';
    }
    notifyListeners();
  }

  Future<void> pause() async {
    final player = _player;
    if (player == null) return;
    await player.pause();
    _playing = false;
    notifyListeners();
  }

  Future<void> resume() async {
    final player = _player;
    if (player == null) return;
    await player.resume();
    _playing = true;
    notifyListeners();
  }

  Future<void> toggle() =>
      _playing ? pause() : (_queue.isEmpty ? Future<void>.value() : resume());

  Future<void> stop() async {
    final player = _player;
    if (player == null) return;
    await player.stop();
    _playing = false;
    _position = Duration.zero;
    notifyListeners();
  }

  Future<void> seek(Duration position) async {
    final player = _player;
    if (player == null) return;
    await player.seek(position);
    _position = position;
    notifyListeners();
  }

  Future<void> skip({required int delta}) async {
    final next = _index + delta;
    if (next < 0 || next >= _queue.length) return;
    _index = next;
    await _playCurrent();
  }

  bool get canSkipBack => _index > 0;
  bool get canSkipForward => _index < _queue.length - 1;

  void _onState(PlayerState state) {
    final playing = state == PlayerState.playing;
    if (playing != _playing) {
      _playing = playing;
      notifyListeners();
    }
  }

  void _onPosition(Duration position) {
    _position = position;
    notifyListeners();
  }

  void _onDuration(Duration duration) {
    _duration = duration;
    notifyListeners();
  }

  void _onComplete() {
    if (canSkipForward) {
      _index++;
      unawaited(_playCurrent());
      return;
    }
    _playing = false;
    _position = Duration.zero;
    notifyListeners();
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _completeSub?.cancel();
    final player = _player;
    if (player != null) unawaited(player.dispose());
    super.dispose();
  }
}
