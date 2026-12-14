import 'dart:convert';
import 'dart:io';
import 'package:app/voice_notes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'voice draft survives reopening and keeps the original retry key',
    () async {
      final dir = await Directory.systemTemp.createTemp('daira_voice_test');
      addTearDown(() => dir.delete(recursive: true));
      const id = '062a2083-055e-4191-a0fd-d4ea06a0bf1b';
      final path = '${dir.path}/$id.m4a';
      final draft = VoiceDraft(id, path, 1800, [.2, .3], 14);
      await File(path).writeAsBytes([1, 2, 3]);
      await File(
        '${dir.path}/$id.json',
      ).writeAsString(jsonEncode(draft.toJson()));
      await File('${dir.path}/corrupt.json').writeAsString('{');
      final restored = await loadVoiceDrafts(dir);
      expect(restored, hasLength(1));
      expect(restored.single.toJson(), draft.toJson());
      expect(restored.single.path, path);
      await removeVoiceDraft(restored.single);
      expect(await loadVoiceDrafts(dir), isEmpty);
      expect(await File(path).exists(), isFalse);
    },
  );
}
