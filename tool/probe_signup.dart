import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  final sb = SupabaseClient(
    'https://nwcbwtfwxbiyyqmkcwtk.supabase.co',
    'sb_publishable_dvQYtv956hRCxH8eKg99xg_GGqp_zto',
  );
  for (final body in [
    {'email': 'abdoahmed.vex+t304@gmail.com', 'password': 'Test1234!pass', 'name': 'x', 'invite': 'DAIRA2027'},
    {'email': 'abdoahmed.vex+t306@gmail.com', 'password': 'Test1234!pass', 'name': 'x', 'invite': 'NOPE123'},
  ]) {
    try {
      final r = await sb.functions.invoke('signup', body: body);
      print('OK ${r.status} ${r.data}');
    } catch (e) {
      print('CATCH type=${e.runtimeType}');
      print('  status=${(e as dynamic).status}');
      print('  details=${(e as dynamic).details} (${(e as dynamic).details.runtimeType})');
    }
  }
}
