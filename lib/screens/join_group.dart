import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import 'groups.dart';
import 'chat.dart';
import '../strings.dart';

/// الانضمام بكود دعوة: تكتب الكود، تشوف الجروب، وتنضم.
class JoinGroupScreen extends StatefulWidget {
  final String? code;
  const JoinGroupScreen({super.key, this.code});
  @override
  State<JoinGroupScreen> createState() => _JoinGroupScreenState();
}

class _JoinGroupScreenState extends State<JoinGroupScreen> {
  late final TextEditingController code = TextEditingController(text: widget.code ?? '');
  Map<String, dynamic>? preview;
  bool busy = false;
  String? err;

  @override
  void initState() { super.initState(); if (code.text.trim().isNotEmpty) _look(); }

  Future<void> _look() async {
    final s = context.read<AppState>();
    final c = code.text.trim().toUpperCase();
    if (c.isEmpty) return;
    setState(() { busy = true; err = null; preview = null; });
    try {
      final r = await s.api.groupByCode(c);
      if (!mounted) return;
      if (r == null) { setState(() => err = T('code_invalid')); }
      else { setState(() => preview = Map<String, dynamic>.from(r)); }
    } catch (e) { if (mounted) setState(() => err = s.err(e)); }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _join() async {
    final s = context.read<AppState>();
    setState(() { busy = true; err = null; });
    try {
      final cid = await s.api.joinByCode(code.text.trim());
      await s.refreshConvs();
      if (!mounted) return;
      final conv = s.convs.firstWhere((x) => x['id'] == cid, orElse: () => {'id': cid, 'type': 'group', 'name': preview?['name'] ?? T('group_word')});
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => ChatScreen(conv: Map<String, dynamic>.from(conv))));
    } catch (e) {
      if (mounted) setState(() => err = e is ApiError && e.code == 'invalid_code' ? T('code_invalid') : s.err(e));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final p = preview;
    final joined = p?['joined'] == true;
    return Scaffold(
      appBar: AppBar(title: Text(T('join_with_code'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(T('enter_invite_code_received'), style: TextStyle(fontSize: 13.5, color: t.hintColor)),
        const SizedBox(height: 10),
        TextField(
          controller: code,
          autofocus: widget.code == null,
          textCapitalization: TextCapitalization.characters,
          textDirection: TextDirection.ltr,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 20, letterSpacing: 4),
          decoration: InputDecoration(hintText: 'ABC123', filled: true, fillColor: cardColorOf(context), border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none)),
          onSubmitted: (_) => _look(),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 48,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: kMint, foregroundColor: kInk, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            onPressed: busy ? null : _look,
            child: Text(busy ? '...' : T('see_group'), style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        ),
        if (err != null) Padding(padding: const EdgeInsets.only(top: 14), child: Text(err!, style: const TextStyle(color: kPink, fontSize: 13.5))),
        if (p != null) ...[
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: cardColorOf(context), borderRadius: BorderRadius.circular(20)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                GroupAvatar(photo: p['photo'] as String?, kind: p['kind'] as String?, name: '${p['name'] ?? ''}', size: 52),
                const SizedBox(width: 12),
                Expanded(child: Text('${p['name'] ?? ''}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
              ]),
              const SizedBox(height: 6),
              Text('${TP('n_members', {'n': arNum((p['member_count'] as num?)?.toInt() ?? 0)})} · ${T('group_word')}', style: TextStyle(fontSize: 13, color: t.hintColor)),
              if ('${p['description'] ?? ''}'.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text('${p['description']}', style: const TextStyle(fontSize: 14, height: 1.5)),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: kMint, foregroundColor: kInk, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  onPressed: busy ? null : _join,
                  child: Text(joined ? T('open_group') : T('join_group_btn'), style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
            ]),
          ),
        ],
      ]),
    );
  }
}
