import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../data/sources/supabase_media_source.dart';
import '../domain/entities/media.dart';

/// UI state for Supabase-backed avatars and personal recitation recordings.
/// Audio playback stays in [AudioController] so only one player is active.
class MediaController extends ChangeNotifier {
  MediaController(
    this._source, {
    DateTime Function()? now,
    AudioRecorder? recorder,
    ImagePicker? imagePicker,
  })  : _now = now ?? DateTime.now,
        _recorder = recorder ?? AudioRecorder(),
        _picker = imagePicker ?? ImagePicker();

  final SupabaseMediaSource _source;
  final DateTime Function() _now;
  final AudioRecorder _recorder;
  final ImagePicker _picker;

  String? _avatarUrl;
  List<RecordingItem> _recordings = const <RecordingItem>[];
  bool _busy = false;
  String? _error;
  String? _recordingPath;
  String? _recordingFileName;

  String? get avatarUrl => _avatarUrl;
  List<RecordingItem> get recordings => _recordings;
  bool get busy => _busy;
  String? get error => _error;
  bool get isRecording => _recordingPath != null;
  String? get recordingFileName => _recordingFileName;
  bool get available => _source.enabled && _source.hasOwner;
  bool get recordingSupported => !kIsWeb;

  Future<void> load() async {
    if (!available) return;
    await _run(() async {
      _avatarUrl = _source.avatarPublicUrl();
      _recordings = await _source.listRecordings();
    });
  }

  Future<void> uploadAvatar() async {
    if (!available) return _unavailable();
    final image = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    if (image == null) return;
    await _run(() async {
      final bytes = await image.readAsBytes();
      await _source.uploadAvatar(
        bytes: bytes,
        contentType: image.mimeType ?? 'image/jpeg',
      );
      _avatarUrl = _source.avatarPublicUrl(
        cacheNonce: _now().microsecondsSinceEpoch.toString(),
      );
    });
  }

  Future<void> removeAvatar() async {
    if (!available) return _unavailable();
    await _run(() async {
      await _source.deleteAvatar();
      _avatarUrl = null;
    });
  }

  Future<void> startRecording() async {
    if (!available) return _unavailable();
    if (kIsWeb) {
      _error = 'Recording is available in the mobile apps only.';
      notifyListeners();
      return;
    }
    await _run(() async {
      if (!await _recorder.hasPermission()) {
        throw StateError('Microphone permission was not granted.');
      }
      final fileName = MediaPaths.recitationFileName(_now());
      final directory = await getTemporaryDirectory();
      await _recorder.start(const RecordConfig(), path: '${directory.path}/$fileName');
      _recordingFileName = fileName;
      _recordingPath = '${directory.path}/$fileName';
    });
  }

  Future<void> stopAndUploadRecording() async {
    final localPath = _recordingPath;
    if (localPath == null) return;
    await _run(() async {
      final recordedPath = await _recorder.stop();
      _recordingPath = null;
      final fileName = _recordingFileName ?? MediaPaths.recitationFileName(_now());
      _recordingFileName = null;
      if (recordedPath == null) throw StateError('No recording was captured.');
      final bytes = await XFile(recordedPath).readAsBytes();
      await _source.uploadRecording(
        bytes: bytes,
        fileName: fileName,
        contentType: 'audio/mp4',
      );
      _recordings = await _source.listRecordings();
    });
  }

  Future<void> cancelRecording() async {
    if (_recordingPath == null) return;
    await _recorder.stop();
    _recordingPath = null;
    _recordingFileName = null;
    notifyListeners();
  }

  Future<String?> signedUrl(RecordingItem item) async {
    if (!available) {
      _unavailable();
      return null;
    }
    try {
      return await _source.signedRecordingUrl(item.path);
    } on Object catch (error) {
      _error = 'Could not open recording: $error';
      notifyListeners();
      return null;
    }
  }

  Future<void> deleteRecording(RecordingItem item) async {
    if (!available) return _unavailable();
    await _run(() async {
      await _source.deleteRecording(item.path);
      _recordings = await _source.listRecordings();
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await action();
    } on Object catch (error) {
      _error = error.toString();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  void _unavailable() {
    _error = 'Media storage is not configured. Add Supabase credentials to .env.';
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_recorder.dispose());
    super.dispose();
  }
}
