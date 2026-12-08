import 'dart:convert';
import 'package:http/http.dart' as http;

// Same parse loop the app uses in Api.aiSendStream, run against the live function.
Future<void> main(List<String> args) async {
  final token = args[0];
  final url = Uri.parse('https://nwcbwtfwxbiyyqmkcwtk.supabase.co/functions/v1/ai-chat');
  const key = 'sb_publishable_dvQYtv956hRCxH8eKg99xg_GGqp_zto';
  final sw = Stopwatch()..start();
  final req = http.Request('POST', url);
  req.headers.addAll({'apikey': key, 'Authorization': 'Bearer $token', 'Content-Type': 'application/json', 'Accept': 'text/event-stream'});
  req.body = jsonEncode({'message': 'اكتبلي ٣ نصايح للمذاكرة', 'stream': true});
  final res = await req.send();
  final ct = (res.headers['content-type'] ?? '').toLowerCase();
  if (!ct.contains('event-stream')) { print('NOT STREAMING: $ct'); return; }
  var buf = '';
  double? first;
  var text = '';
  await for (final chunk in res.stream.transform(utf8.decoder)) {
    buf += chunk;
    while (buf.contains('\n\n')) {
      final i = buf.indexOf('\n\n');
      final ev = buf.substring(0, i);
      buf = buf.substring(i + 2);
      for (final line in ev.split('\n')) {
        final l = line.trim();
        if (!l.startsWith('data:')) continue;
        try {
          final d = jsonDecode(l.substring(5).trim());
          if (d is! Map) continue;
          final delta = d['delta'];
          if (delta is String && delta.isNotEmpty) { first ??= sw.elapsedMilliseconds / 1000; text += delta; }
          if (d['done'] == true) print('done: remaining=${d['remaining']} conv=${d['conversation_id']}');
        } catch (_) {}
      }
    }
  }
  print('first word: ${first}s | full: ${sw.elapsedMilliseconds / 1000}s | chars=${text.length}');
  print('answer: ${text.replaceAll('\n', ' ')}');
}
