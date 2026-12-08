import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';

/// How the study assistant talks to you: presets in one tap, or your own words.
class AiPersonaScreen extends StatefulWidget {
  const AiPersonaScreen({super.key});
  @override
  State<AiPersonaScreen> createState() => _AiPersonaScreenState();
}

class _AiPersonaScreenState extends State<AiPersonaScreen> {
  final _custom = TextEditingController();
  List<Map<String, dynamic>> presets = [];
  Map<String, dynamic>? current;
  String selected = '';
  bool loading = true;
  bool busy = false;

  @override
  void initState() { super.initState(); _load(); }

  @override
  void dispose() { super.dispose(); }

  Future<void> _load() async {
    final s = context.read<AppState>();
    try {
      final p = await s.api.personaList();
      final c = await s.api.myPersona();
      if (!mounted) return;
      setState(() {
        presets = p; current = c; loading = false;
        selected = '${c['preset'] ?? 'masri'}';
      });
    } catch (_) { if (mounted) setState(() => loading = false); }
  }

  Future<void> _save(String preset, {String? body}) async {
    final s = context.read<AppState>();
    setState(() => busy = true);
    try {
      final r = await s.api.setPersona(preset, body);
      if (!mounted) return;
      setState(() { current = r; selected = preset; busy = false; });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.t('ai_persona_saved'))));
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.err(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('ai_persona_title')), actions: [
        IconButton(tooltip: s.t('ai_persona_reset'), icon: const Icon(Icons.restart_alt_rounded), onPressed: busy ? null : () async {
          try {
            final r = await s.api.resetPersona();
            if (!mounted) return;
            setState(() { current = r; selected = 'masri'; _custom.clear(); });
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.t('ai_persona_saved'))));
          } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.err(e)))); }
        }),
      ]),
      body: loading ? const Center(child: CircularProgressIndicator()) : ListView(padding: const EdgeInsets.all(14), children: [
        Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: kPrimary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            const Icon(Icons.auto_awesome_rounded, color: kPrimary, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.t('ai_persona_current'), style: TextStyle(fontSize: 11.5, color: Theme.of(context).hintColor)),
              Text('${current?['label'] ?? ''}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            ])),
          ])),
        const SizedBox(height: 12),
        Text(s.t('ai_persona_hint'), style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
        const SizedBox(height: 10),
        for (final p in presets) Padding(padding: const EdgeInsets.only(bottom: 8), child: Card(child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: busy ? null : () => _save('${p['key']}'),
          child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [
            Icon(selected == p['key'] ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
              color: selected == p['key'] ? kMint : Theme.of(context).hintColor, size: 20),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${p['label']}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('${p['body']}'.split('\n').take(2).join(' '), maxLines: 2, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, height: 1.4, color: Theme.of(context).hintColor)),
            ])),
          ])),
        ))),
        const SizedBox(height: 14),
        FilledButton(onPressed: busy || selected.isEmpty ? null : () => _save(selected), child: Text(s.t('save'))),
        const SizedBox(height: 10),
        Text(s.t('ai_notice'), style: TextStyle(fontSize: 11, height: 1.5, color: Theme.of(context).hintColor)),
      ]),
    );
  }
}
