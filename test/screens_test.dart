import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

/// Guards the app against screens that exist in the code but nothing ever opens
/// (that is how the welcome, create-group, join-by-code and image viewer screens
/// went missing). Two rules:
///  1. every file under lib/screens must be reachable from lib/main.dart through imports
///  2. every class whose name ends in Screen or Tab must be instantiated somewhere in lib

String _norm(String path) {
  final out = <String>[];
  for (final part in path.split('/')) {
    if (part == '.' || part.isEmpty) continue;
    if (part == '..') {
      if (out.isNotEmpty) out.removeLast();
    } else {
      out.add(part);
    }
  }
  return out.join('/');
}

void main() {
  final libFiles = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();
  final src = {for (final f in libFiles) _norm(f.path): f.readAsStringSync()};

  test('every screen file is reachable from main.dart', () {
    final graph = <String, List<String>>{};
    src.forEach((path, body) {
      final dir = path.substring(0, path.lastIndexOf('/'));
      final deps = <String>[];
      for (final m in RegExp(r"""import\s+'([^']+)'""").allMatches(body)) {
        final target = m.group(1)!;
        if (target.startsWith('package:app/')) {
          deps.add('lib/${target.substring('package:app/'.length)}');
        } else if (!target.contains(':')) {
          deps.add(_norm('$dir/$target'));
        }
      }
      graph[path] = deps;
    });

    final seen = <String>{};
    final stack = <String>['lib/main.dart'];
    while (stack.isNotEmpty) {
      final at = stack.removeLast();
      if (!seen.add(at)) continue;
      for (final dep in graph[at] ?? const <String>[]) {
        if (graph.containsKey(dep)) stack.add(dep);
      }
    }

    final unreachable = src.keys
        .where((p) => p.startsWith('lib/screens/'))
        .where((p) => !seen.contains(p))
        .toList()
      ..sort();
    expect(unreachable, isEmpty, reason: 'screen files nothing opens: $unreachable');
  });

  test('every Screen and Tab class is instantiated somewhere', () {
    final all = src.values.join('\n');
    final dead = <String>[];
    src.forEach((path, body) {
      if (!path.startsWith('lib/screens/')) return;
      for (final m in RegExp(r'^class ([A-Z][A-Za-z0-9_]*)', multiLine: true).allMatches(body)) {
        final name = m.group(1)!;
        if (!name.endsWith('Screen') && !name.endsWith('Tab')) continue;
        final used = RegExp('\\b$name\\(').allMatches(all).where((u) {
          final tail = all.substring(u.end, (u.end + 2).clamp(0, all.length));
          return !tail.startsWith('{');
        });
        if (used.isEmpty) dead.add('$name ($path)');
      }
    });
    dead.sort();
    expect(dead, isEmpty, reason: 'screens never opened: $dead');
  });
}
