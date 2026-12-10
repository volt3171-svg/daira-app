import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import 'chat.dart';
import '../strings.dart';
import '../ink_switch.dart';

/// إنشاء جروب جديد: اسم، صورة، وصف، وجروب عام أو مقفول.
class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});
  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final name = TextEditingController();
  final desc = TextEditingController();
  XFile? photo;
  bool isPublic = true;
  bool busy = false;

  Future<void> _pick() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 900, imageQuality: 82);
    if (x != null) setState(() => photo = x);
  }

  Future<void> _create() async {
    final s = context.read<AppState>();
    if (name.text.trim().isEmpty) { toast(context, T('enter_group_name')); return; }
    setState(() => busy = true);
    try {
      final cid = await s.api.createGroup2(name.text.trim(), desc.text.trim(), isPublic);
      final ph = photo;
      if (ph != null) {
        try { await s.api.setGroupPhoto(cid, ph); } catch (_) {}
      }
      await s.refreshConvs();
      if (!mounted) return;
      final conv = s.convs.firstWhere((x) => x['id'] == cid,
          orElse: () => {'id': cid, 'type': 'group', 'name': name.text.trim(), 'kind': 'interest'});
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => ChatScreen(conv: Map<String, dynamic>.from(conv))));
    } catch (e) {
      if (mounted) { setState(() => busy = false); toast(context, s.err(e), kind: ToastKind.error); }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(T('new_group'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Center(
          child: InkWell(
            borderRadius: BorderRadius.circular(60),
            onTap: _pick,
            child: Container(
              width: 104, height: 104,
              decoration: BoxDecoration(shape: BoxShape.circle, color: cardColorOf(context)),
              clipBehavior: Clip.antiAlias,
              child: photo == null
                  ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.add_a_photo_rounded, color: kMint, size: 26),
                      SizedBox(height: 6),
                      Text(T('image'), style: TextStyle(fontSize: 11.5, color: kMint)),
                    ])
                  : FutureBuilder(
                      future: photo!.readAsBytes(),
                      builder: (_, snap) => snap.hasData
                          ? Image.memory(snap.data!, fit: BoxFit.cover, width: 104, height: 104)
                          : const SizedBox.shrink()),
            ),
          ),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: name, maxLength: 60,
          decoration: InputDecoration(labelText: T('group_name_2'), filled: true, fillColor: cardColorOf(context),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none)),
        ),
        TextField(
          controller: desc, maxLines: 3, maxLength: 300,
          decoration: InputDecoration(labelText: T('group_desc'), hintText: T('group_purpose'), filled: true, fillColor: cardColorOf(context),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none)),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(color: cardColorOf(context), borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(isPublic ? T('group_public') : T('group_closed'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(isPublic ? T('anyone_with_code') : T('invite_only_join'), style: TextStyle(fontSize: 12, color: t.hintColor)),
            ])),
            InkSwitch(scale: kInkSwitchRowScale, value: isPublic, onChanged: (v) => setState(() => isPublic = v)),
          ]),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 50,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: kMint, foregroundColor: kInk, elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            onPressed: busy ? null : _create,
            child: Text(busy ? '...' : T('create_group_title'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          ),
        ),
      ]),
    );
  }
}
