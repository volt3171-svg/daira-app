import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';

const voiceNoteMaxMs = 60000;
const voiceNoteMaxBytes = 1048576;
bool get voiceNotesSupported =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

/// مفتاح الرسايل الصوتية في نسخة النشر: التسجيل كله لسه في الكود، بس الزر
/// والكارت مقفولين هنا. رجّعها true والتسجيل يرجع زي ما هو.
const voiceNotesInBuild = false;

/// الزر بيظهر لما الشرط ده يبقى true بس.
bool get voiceNotesEnabled => voiceNotesInBuild && voiceNotesSupported;

class VoiceDraft {
  VoiceDraft(this.id, this.path, this.durationMs, this.levels, this.replyTo);
  final String id, path;
  final int durationMs;
  final List<double> levels;
  final int? replyTo;

  Map<String, dynamic> toJson() => {
    'id': id,
    'ms': durationMs,
    'levels': levels,
    'reply': replyTo,
  };
}

Future<Directory> voiceDraftFolder(
  String userId,
  int id, {
  bool room = false,
}) async {
  final base = await getApplicationSupportDirectory();
  return Directory(
    '${base.path}/voice_drafts/$userId/${room ? 'room' : 'chat'}/$id',
  ).create(recursive: true);
}

Future<List<VoiceDraft>> loadVoiceDrafts(Directory dir) async {
  final drafts = <VoiceDraft>[];
  await for (final file in dir.list().where(
    (f) => f is File && f.path.endsWith('.json'),
  )) {
    try {
      final m = jsonDecode(await (file as File).readAsString()) as Map;
      final id = m['id'] as String;
      if (!RegExp(r'^[0-9a-f-]{36}$').hasMatch(id)) continue;
      final path = '${dir.path}/$id.m4a';
      if (!await File(path).exists()) continue;
      drafts.add(
        VoiceDraft(
          id,
          path,
          m['ms'] as int,
          (m['levels'] as List).map((v) => (v as num).toDouble()).toList(),
          m['reply'] as int?,
        ),
      );
    } catch (_) {}
  }
  return drafts;
}

Future<void> removeVoiceDraft(VoiceDraft draft) async {
  for (final path in [
    draft.path.replaceFirst(RegExp(r'\.m4a$'), '.json'),
    draft.path,
  ]) {
    try {
      await File(path).delete();
    } on FileSystemException catch (_) {}
  }
}

class VoiceCapture extends ChangeNotifier {
  AudioRecorder? _recorder;
  Timer? _tick;
  StreamSubscription<Amplitude>? _amplitude;
  final _clock = Stopwatch();
  final _samples = <double>[];
  String? _id, _path;
  bool recording = false,
      starting = false,
      stopping = false,
      cancelArmed = false,
      permissionDenied = false,
      permissionGrantedNow = false;
  bool _disposed = false;
  bool get busy => recording || starting || stopping;
  Duration get elapsed => _clock.elapsed;
  List<double> get waveform => List<double>.generate(27, (i) {
    final j = _samples.length - 27 + i;
    return j < 0 ? 0 : _samples[j];
  });

  Future<bool> start(Directory dir, VoidCallback onLimit) async {
    if (_disposed || busy) return false;
    starting = true;
    cancelArmed = false;
    permissionDenied = false;
    permissionGrantedNow = false;
    try {
      final r = _recorder ??= AudioRecorder();
      if (!await r.hasPermission(request: false)) {
        // First hold asks for the mic. If he grants it while his finger is
        // still down, this same hold records instead of needing a second one.
        if (!await r.hasPermission()) {
          permissionDenied = true;
          return false;
        }
        permissionGrantedNow = true;
      }
      if (_disposed || !starting) return false;
      _samples.clear();
      _id = const Uuid().v4();
      _path = '${dir.path}/$_id.m4a';
      await r.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 48000,
          sampleRate: 24000,
          numChannels: 1,
        ),
        path: _path!,
      );
      if (_disposed || !starting) {
        await r.cancel();
        return false;
      }
      _clock
        ..reset()
        ..start();
      recording = true;
      _tick = Timer.periodic(const Duration(milliseconds: 100), (_) {
        if (elapsed.inMilliseconds >= voiceNoteMaxMs)
          onLimit();
        else if (!_disposed)
          notifyListeners();
      });
      _amplitude = r
          .onAmplitudeChanged(const Duration(milliseconds: 100))
          .listen((v) {
            _samples.add(
              v.current.isFinite
                  ? ((v.current + 55) / 55).clamp(0, 1).toDouble()
                  : 0,
            );
          }, onError: (Object _) {});
      if (!_disposed) notifyListeners();
      return true;
    } finally {
      starting = false;
    }
  }

  void armCancel(bool v) {
    if (cancelArmed == v || !recording) return;
    cancelArmed = v;
    notifyListeners();
  }

  Future<VoiceDraft?> finish({bool cancel = false, int? replyTo}) async {
    starting = false;
    if (!recording) return null;
    recording = false;
    stopping = true;
    try {
      _tick?.cancel();
      _clock.stop();
      await _amplitude?.cancel();
      final r = _recorder!;
      final ms = math.min(_clock.elapsedMilliseconds, voiceNoteMaxMs);
      final drop = cancel || cancelArmed || ms < 300;
      cancelArmed = false;
      if (!_disposed) notifyListeners();
      if (drop) {
        await r.cancel();
        return null;
      }
      final path = await r.stop();
      if (path == null || _id == null) return null;
      final file = File(path);
      if (await file.length() > voiceNoteMaxBytes) {
        await file.delete();
        throw StateError('voice_note_too_large');
      }
      final bins = List<double>.generate(27, (i) {
        final start = i * _samples.length ~/ 27;
        final end = (i + 1) * _samples.length ~/ 27;
        return _samples.skip(start).take(end - start).fold<double>(0, math.max);
      });
      final draft = VoiceDraft(_id!, path, ms, bins, replyTo);
      await File(
        path.replaceFirst(RegExp(r'\.m4a$'), '.json'),
      ).writeAsString(jsonEncode(draft.toJson()), flush: true);
      return draft;
    } finally {
      stopping = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    starting = false;
    _tick?.cancel();
    final r = _recorder;
    if (r != null)
      unawaited(
        () async {
          try {
            await finish(cancel: true);
          } finally {
            await r.dispose();
          }
        }().catchError((Object _) {}),
      );
    super.dispose();
  }
}

class VoicePlayback {
  AudioPlayer? _player;
  AudioPlayer get player => _player ??= AudioPlayer();
  String? key;

  Future<void> toggle(
    String next,
    Future<String?> Function() load, {
    bool local = false,
  }) async {
    final p = player;
    if (key != next) {
      key = next;
      await p.stop();
      final src = await load();
      if (src == null) {
        if (key == next) key = null;
        return;
      }
      if (key != next) return;
      try {
        if (local) {
          await p.setFilePath(src);
        } else {
          await p.setUrl(src);
        }
      } catch (_) {
        if (key == next) key = null;
        rethrow;
      }
    } else if (p.playing && p.processingState != ProcessingState.completed) {
      await p.pause();
      return;
    }
    if (key == next && p.processingState == ProcessingState.completed)
      await p.seek(Duration.zero);
    if (key == next) unawaited(p.play().catchError((Object _) {}));
  }

  void dispose() {
    key = null;
    unawaited(_player?.dispose() ?? Future.value());
  }
}
