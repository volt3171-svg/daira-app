import 'dart:convert';
import 'package:flutter/services.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import '../moments.dart';
import '../chat_reasoning.dart';
import '../ai_memory.dart';
import 'ai_persona.dart';
import 'chat.dart' show ChatWallpaper;
import '../strings.dart';
import '../glass_theme.dart';

/// Minimal markdown: bold, italic, code, bullets and numbered lines. Nothing renders as raw asterisks.
/// الأرقام والأسماء اللاتينية جوّه العربي بتقلب النقطة والأقواس (‎.html‎ تطلع html.
/// و‎TextEdit.‎ تطلع .TextEdit)، فبنعزل كل مقطع لاتيني أو رقمي بحرفي LRI و PDI
/// عشان يفضل مرسوم زي ما هو مهما كانت لغة اللي حواليه.
String _bidiIsolate(String s) => s.replaceAllMapped(
  RegExp(r'\.?[A-Za-z0-9][A-Za-z0-9._\-/:+@#]*'),
  (m) => '\u2066${m[0]}\u2069',
);

List<TextSpan> _inline(String s, TextStyle base) {
  final out = <TextSpan>[];
  final re = RegExp(r'\*\*(.+?)\*\*|__(.+?)__|\*(.+?)\*|_(.+?)_|`(.+?)`');
  var i = 0;
  for (final m in re.allMatches(s)) {
    if (m.start > i) {
      out.add(TextSpan(text: _bidiIsolate(s.substring(i, m.start))));
    }
    final bold = m.group(1) ?? m.group(2);
    final ital = m.group(3) ?? m.group(4);
    final code = m.group(5);
    out.add(
      TextSpan(
        text: _bidiIsolate(bold ?? ital ?? code ?? ''),
        style: base.copyWith(
          fontWeight: bold != null ? FontWeight.w800 : null,
          fontStyle: ital != null ? FontStyle.italic : null,
          backgroundColor: code != null ? Colors.white24 : null,
        ),
      ),
    );
    i = m.end;
  }
  if (i < s.length) out.add(TextSpan(text: _bidiIsolate(s.substring(i))));
  return out;
}

String _plain(String s) => s
    .replaceAll(RegExp(r'\*\*(.+?)\*\*'), r'$1')
    .replaceAll(RegExp(r'__(.+?)__'), r'$1')
    .replaceAll(RegExp(r'\*(.+?)\*'), r'$1')
    .replaceAll(RegExp(r'`(.+?)`'), r'$1');

Widget _markdown(String raw, TextStyle style) {
  final lines = raw.replaceAll('\r', '').split('\n');
  final kids = <Widget>[];
  for (final line in lines) {
    final t = line.trimRight();
    if (t.trim().isEmpty) {
      kids.add(const SizedBox(height: 7));
      continue;
    }
    final bullet = RegExp(r'^\s*[-*•]\s+(.*)$').firstMatch(t);
    final num = RegExp(r'^\s*(\d{1,2})[.)-]\s+(.*)$').firstMatch(t);
    final head = RegExp(r'^\s*#{1,6}\s+(.*)$').firstMatch(t);
    if (bullet != null) {
      kids.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('•  ', style: style),
              Expanded(
                child: Text.rich(
                  TextSpan(children: _inline(bullet.group(1)!, style)),
                  style: style,
                ),
              ),
            ],
          ),
        ),
      );
    } else if (num != null) {
      kids.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '\u2066${num.group(1)}.\u2069  ',
                style: style.copyWith(fontWeight: FontWeight.w800),
              ),
              Expanded(
                child: Text.rich(
                  TextSpan(children: _inline(num.group(2)!, style)),
                  style: style,
                ),
              ),
            ],
          ),
        ),
      );
    } else if (head != null) {
      kids.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Text.rich(
            TextSpan(
              children: _inline(
                head.group(1)!,
                style.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            style: style.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
      );
    } else {
      kids.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: Text.rich(TextSpan(children: _inline(t, style)), style: style),
        ),
      );
    }
  }
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: kids,
  );
}

/// زر صغير لنسخ نص الرسالة: الأيقونة بتتحول لعلامة صح والنص لـ«تم النسخ» ١٦٠٠ مللي.
class _CopyChip extends StatefulWidget {
  final String body;
  const _CopyChip({required this.body});
  @override
  State<_CopyChip> createState() => _CopyChipState();
}

class _CopyChipState extends State<_CopyChip> {
  bool _done = false;
  Timer? _t;

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final col = Theme.of(context).hintColor;
    return InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: () async {
        await Clipboard.setData(ClipboardData(text: widget.body.trim()));
        if (!mounted) return;
        setState(() => _done = true);
        _t?.cancel();
        _t = Timer(const Duration(milliseconds: 1600), () {
          if (mounted) setState(() => _done = false);
        });
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
        child: CopyMorph(
          done: _done,
          label: s.t('copy'),
          doneLabel: s.t('copied'),
          iconSize: 12,
          color: col,
          style: TextStyle(fontSize: 10.5, height: 1.2, color: col),
        ),
      ),
    );
  }
}


/// Study assistant. The app only ever calls the ai-chat function; no key and no provider name lives here.
class AiScreen extends StatefulWidget {
  final int? conversationId;

  /// للمعاينة والاختبار بس: بيعرض الشاشة ببيانات ثابتة بدل الشبكة.
  final List<Map<String, dynamic>>? previewMessages;
  final Map<String, dynamic>? previewStatus;
  final String? previewPersona;
  final List<Map<String, dynamic>>? previewPending;
  const AiScreen({
    super.key,
    this.conversationId,
    this.previewMessages,
    this.previewStatus,
    this.previewPersona,
    this.previewPending,
  });
  @override
  State<AiScreen> createState() => _AiScreenState();
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// الصورة الصغيرة بتاعة المساعد في الهيدر، مع شارة اللوجو على طرفها.
class _AiAvatar extends StatelessWidget {
  const _AiAvatar();
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 46,
    height: 46,
    child: Center(
      child: const JellyMotion(size: 42, child: AssistantAvatarFace(size: 42)),
    ),
  );
}

class _AiScreenState extends State<AiScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  List<Map<String, dynamic>> msgs = [];
  Map<String, dynamic>? status;
  String? personaLabel;
  int? convId;
  bool busy = false;
  bool _stopped = false;
  http.Client? _streamClient;
  final List<Map<String, dynamic>> _pending = [];
  // تفكير المساعد في الدور الحالي (السيرفر بيبعته كأحداث لوحدها).
  String _reasoning = '';
  int? _reasoningMs;
  bool _reasoningCut = false;
  DateTime? _reasoningStart;
  bool _reasoningLive = false;

  @override
  void initState() {
    super.initState();
    convId = widget.conversationId;
    if (widget.previewMessages != null) {
      msgs = List<Map<String, dynamic>>.from(widget.previewMessages!);
      status = widget.previewStatus;
      personaLabel = widget.previewPersona;
      if (widget.previewPending != null)
        _pending.addAll(widget.previewPending!);
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _load();
      _notice();
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _notice() async {
    final s = context.read<AppState>();
    if (s.prefs.getBool('ai_notice_v1') == true) return;
    if (!mounted) return;
    await dairaAsk(
      context,
      s,
      title: s.t('ai_notice_title'),
      body: s.t('ai_notice'),
      okLabel: s.t('ai_notice_ok'),
      showCancel: false,
    );
    s.prefs.setBool('ai_notice_v1', true);
  }

  Future<void> _load() async {
    final s = context.read<AppState>();
    Map<String, dynamic>? st;
    try {
      st = await s.api.aiStatus();
    } catch (_) {}
    try {
      personaLabel = '${(await s.api.myPersona())['label'] ?? ''}';
    } catch (_) {}
    List<Map<String, dynamic>>? m;
    try {
      if (convId != null) m = await s.api.aiMessages(convId!);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      if (st != null) status = st;
      if (m != null && m.isNotEmpty) msgs = m;
    });
    _down();
  }

  void _down() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  String _errText(String code) {
    final s = context.read<AppState>();
    switch (code) {
      case 'limit':
        return s.t('ai_limit');
      case 'cooldown':
        return s.t('ai_cooldown');
      case 'too_long':
        return s.t('ai_too_long');
      case 'image_unsupported':
        return s.t('ai_no_image');
      case 'pdf_unreadable':
        return s.t('ai_pdf_bad');
      case 'busy':
        return s.t('ai_busy');
      case 'network':
        return s.t('network');
      default:
        return s.t('error');
    }
  }

  Future<void> _send() async {
    final s = context.read<AppState>();
    final text = _input.text.trim();
    if (busy || (text.isEmpty && _pending.isEmpty)) return;
    final files = _pending.map((f) => Map<String, dynamic>.from(f)).toList();
    // أول صورة في المرفقات بتتحفظ مع الرسالة عشان تتعرض كصورة في الشات.
    String? pic;
    for (final f in files) {
      final d = '${f['data'] ?? ''}';
      if (f['kind'] == 'image' && d.startsWith('data:image')) {
        pic = d;
        break;
      }
    }
    setState(() {
      busy = true;
      _stopped = false;
      _reasoning = '';
      _reasoningMs = null;
      _reasoningCut = false;
      _reasoningStart = null;
      _reasoningLive = true;
      msgs = [
        ...msgs,
        {
          'id': -1,
          'role': 'user',
          'content': text.isEmpty ? s.t('ai_attachment') : text,
          if (pic != null) 'image': pic,
          if (files.isNotEmpty)
            'file_name': files
                .where((f) => f['kind'] != 'image' || files.length > 1)
                .map((f) => '${f['name']}')
                .join('، '),
        },
      ];
      _pending.clear();
      _input.clear();
    });
    _down();
    var streamed = '';
    // ذاكرة الجهاز: بنتعلم من رسالته قبل ما نبعت، وبنبعت اللي اتعلمناه كسياق.
    final memUid = '${s.me?['id'] ?? ''}';
    final mem = await AiMemory.load(memUid);
    if (text.isNotEmpty && mem.learn(text)) await mem.save(memUid);
    _streamClient = http.Client();
    final r = await s.api.aiSendStream(
      conversationId: convId,
      message: text,
      attachments: files,
      client: _streamClient,
      memory: mem.block(),
      isStopped: () => _stopped,
      onReasoning: (chunk) {
        if (!mounted) return;
        setState(() {
          _reasoningStart ??= DateTime.now();
          _reasoning += chunk;
        });
      },
      onReasoningReset: () {
        if (!mounted) return;
        setState(() {
          _reasoning = '';
          _reasoningStart = DateTime.now();
        });
      },
      onDelta: (d) {
        if (!mounted) return;
        final first = streamed.isEmpty;
        streamed += d;
        _reasoningLive = false;
        setState(() {
          if (first) {
            msgs = [
              ...msgs,
              {'id': -2, 'role': 'assistant', 'content': streamed},
            ];
          } else {
            msgs = [
              ...msgs.sublist(0, msgs.length - 1),
              {'id': -2, 'role': 'assistant', 'content': streamed},
            ];
          }
        });
        _down();
      },
    );
    _streamClient = null;
    if (!mounted) return;
    if (_stopped) {
      final keep = streamed.trim();
      setState(() {
        busy = false;
        _stopped = false;
        if (msgs.isNotEmpty && '${msgs.last['id']}' == '-2') {
          if (keep.isEmpty) {
            msgs = msgs.sublist(0, msgs.length - 1);
          } else {
            msgs = [
              ...msgs.sublist(0, msgs.length - 1),
              {...msgs.last, 'content': keep},
            ];
          }
        }
      });
      _down();
      return;
    }
    if (r['ok'] == true)
      convId = (r['conversation_id'] as num?)?.toInt() ?? convId;
    // النص الكامل والمدة من السيرفر بيوصلوا في الحدث الأخير.
    final rz = r['reasoning'];
    if (rz is String && rz.trim().isNotEmpty) _reasoning = rz;
    final rzMs = r['reasoning_ms'];
    if (rzMs is num) _reasoningMs = rzMs.toInt();
    _reasoningCut = r['reasoning_cut'] == true;
    _reasoningLive = false;
    setState(() {
      busy = false;
      if (r['ok'] != true) {
        if (streamed.isNotEmpty && msgs.isNotEmpty)
          msgs = msgs.sublist(0, msgs.length - 1);
        final said = (r['message_ar'] as String?)?.trim() ?? '';
        msgs = [
          ...msgs,
          {
            'id': -3,
            'role': 'error',
            'content': said.isNotEmpty ? said : _errText('${r['error']}'),
          },
        ];
      }
      if (r['remaining'] != null && status != null)
        status = {...status!, 'remaining': r['remaining']};
    });
    // the server is the order of record: reload so the answer sits under its question
    if (r['ok'] == true) {
      final sent = r['answer'];
      final ans = (sent is String && sent.trim().isNotEmpty) ? sent : streamed;
      await _load();
      // if the reload did not bring the answer back, show the one the server sent
      if (mounted &&
          ans.trim().isNotEmpty &&
          !msgs.any(
            (x) =>
                '${x['role']}' == 'assistant' &&
                '${x['content']}'.trim() == ans.trim(),
          )) {
        setState(
          () => msgs = [
            ...msgs,
            {'id': -2, 'role': 'assistant', 'content': ans},
          ],
        );
        _down();
      }
    } else {
      _down();
    }
  }

  Future<void> _attach() async {
    final s = context.read<AppState>();
    if (_pending.length >= 4) {
      showToast(context, T('ai_max_att'));
      return;
    }
    final pick = await showGlassSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.image_outlined),
              title: Text(s.t('ai_pick_img')),
              onTap: () => Navigator.pop(c, 'img'),
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: Text(s.t('ai_pick_pdf')),
              onTap: () => Navigator.pop(c, 'pdf'),
            ),
          ],
        ),
      ),
    );
    if (pick == null) return;
    try {
      if (pick == 'img') {
        final f = await s.api.pickImage();
        if (f == null) return;
        final bytes = await f.readAsBytes();
        if (!mounted) return;
        setState(
          () => _pending.add({
            'kind': 'image',
            'name': s.t('ai_pick_img'),
            'data': 'data:image/jpeg;base64,${base64Encode(bytes)}',
          }),
        );
      } else {
        final f = await s.api.pickPdf();
        if (f == null) return;
        if (!mounted) return;
        setState(
          () => _pending.add({
            'kind': 'pdf',
            'name': f.name,
            'data': base64Encode(f.bytes),
          }),
        );
      }
    } catch (_) {}
  }

  /// بيوقف الرد فعليًا: بنقفل الاتصال بالخادم واللي اتكتب لحد دلوقتي بيفضل مكانه.
  void _stop() {
    _stopped = true;
    _streamClient?.close();
    _streamClient = null;
    if (mounted) setState(() => busy = false);
  }

  Widget _attachChip(int i) {
    final name = '${_pending[i]['name'] ?? ''}';
    final hint = Theme.of(context).hintColor;
    return Container(
      padding: const EdgeInsetsDirectional.only(
        start: 10,
        end: 4,
        top: 5,
        bottom: 5,
      ),
      decoration: BoxDecoration(
        color: hint.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 150),
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
          ),
          const SizedBox(width: 2),
          InkWell(
            customBorder: const CircleBorder(),
            onTap: () => setState(() => _pending.removeAt(i)),
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: Icon(Icons.close_rounded, size: 14, color: hint),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _report(int msgId) async {
    final s = context.read<AppState>();
    final ctl = TextEditingController();
    final ok = await dairaAsk(
      context,
      s,
      title: s.t('ai_report_answer'),
      child: TextField(
        controller: ctl,
        maxLines: 3,
        decoration: InputDecoration(hintText: s.t('report_reason')),
      ),
      okLabel: s.t('send'),
    );
    if (ok != true || ctl.text.trim().length < 3 || convId == null) return;
    try {
      await s.api.reportAiAnswer(convId!, msgId, ctl.text.trim());
      if (!mounted) return;
      showToast(context, s.t('report_sent'), kind: ToastKind.done);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fieldBg = dark ? const Color(0xFF1F2330) : const Color(0xFFF1F3F7);
    final left = (status?['remaining'] as num?)?.toInt();
    final limit = (status?['limit'] as num?)?.toInt();
    // النسبة المتبقية من كوتا رسايل النهاردة (مش عدد رسايل).
    final pct = (left != null && limit != null && limit > 0)
        ? ((left / limit) * 100).round()
        : null;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        titleSpacing: 0,
        title: Row(
          children: [
            const _AiAvatar(),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // العنوان والسطر اللي تحته بيتصغّروا لو المساحة ضاقت، ومابيتقصّوش نص كلمة.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      s.t('ai_header_title'),
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      left != null
                          ? (pct != null
                                ? s
                                      .t('ai_left_pct')
                                      .replaceAll(
                                        '{n}',
                                        s.lang == 'ar' ? arNum(pct) : '$pct',
                                      )
                                : s
                                      .t('ai_left_msgs')
                                      .replaceAll(
                                        '{n}',
                                        s.lang == 'ar' ? arNum(left) : '$left',
                                      ))
                          : (personaLabel ?? ''),
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.normal,
                        color: Theme.of(context).hintColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: s.t('ai_persona_title'),
            icon: const Icon(Icons.tune_rounded, size: 21),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AiPersonaScreen()),
              );
              if (mounted) _load();
            },
          ),
          IconButton(
            tooltip: s.t('ai_library'),
            icon: const Icon(Icons.history_rounded, size: 22),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AiLibraryScreen()),
              );
              if (mounted) _load();
            },
          ),
          IconButton(
            tooltip: s.t('ai_new'),
            icon: const Icon(Icons.edit_square, size: 21),
            onPressed: () => setState(() {
              convId = null;
              msgs = [];
              _load();
            }),
          ),
        ],
      ),
      body: ChatWallpaper(
        study: true,
        child: Column(
          children: [
            Expanded(
              child: msgs.isEmpty
                  ? _welcome(s)
                  : Directionality(
                      textDirection: TextDirection.rtl,
                      child: ListView.builder(
                        controller: _scroll,
                        reverse: true,
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                        itemCount: msgs.length,
                        itemBuilder: (c, i) {
                          final m = msgs[msgs.length - 1 - i];
                          final role = '${m['role']}';
                          final mine = role == 'user';
                          final err = role == 'error';
                          final id = (m['id'] as num?)?.toInt() ?? -1;
                          final reasonBlock = (!mine && i == 0 && _reasoning.trim().isNotEmpty)
                              ? ChatReasoning(
                                  text: _reasoning,
                                  ms: _reasoningMs,
                                  started: _reasoningStart,
                                  live: _reasoningLive,
                                  cut: _reasoningCut,
                                )
                              : null;
                          if (id == -2 && '${m['content'] ?? ''}'.isEmpty) {
                            // streaming bubble: keep it out of the list until the first word arrives
                            if (reasonBlock == null) return const SizedBox.shrink();
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: reasonBlock,
                              ),
                            );
                          }
                          final body = '${m['content'] ?? ''}';
                          final when = DateTime.tryParse(
                            '${m['created_at'] ?? ''}',
                          )?.toLocal();
                          final older = (i + 1 < msgs.length)
                              ? msgs[msgs.length - 2 - i]
                              : null;
                          final olderWhen = older == null
                              ? null
                              : DateTime.tryParse(
                                  '${older['created_at'] ?? ''}',
                                )?.toLocal();
                          final showDay =
                              when != null &&
                              (olderWhen == null || !_sameDay(when, olderWhen));
                          final fileName =
                              '${m['file_name'] ?? m['attachment_name'] ?? ''}'
                                  .trim();
                          final pic =
                              '${m['image'] ?? ''}'.startsWith('data:image')
                              ? '${m['image']}'
                              : '';
                          final opts = m['options'];
                          final style = TextStyle(
                            fontSize: 14.5,
                            height: 1.6,
                            color: mine && !err ? Colors.white : null,
                          );
                          final side = mine
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start;
                          // الفقاعات اللي ورا بعض لنفس الطرف بتتجمع، والساعة تحت آخر واحدة بس
                          final newer = i > 0 ? msgs[msgs.length - i] : null;
                          final lastOfGroup =
                              newer == null || '${newer['role']}' != role;
                          return Column(
                            crossAxisAlignment: side,
                            children: [
                              if (showDay) _dayChip(s, when),
                              if (reasonBlock != null)
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: reasonBlock,
                                ),
                              Align(
                                alignment: mine
                                    ? AlignmentDirectional.centerEnd
                                    : AlignmentDirectional.centerStart,
                                child: Container(
                                  margin: EdgeInsets.only(
                                    top:
                                        (older == null ||
                                            '${older['role']}' != role)
                                        ? 12
                                        : 4,
                                  ),
                                  padding: pic.isNotEmpty
                                      ? EdgeInsets.zero
                                      : (mine
                                            ? const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 11,
                                              )
                                            : const EdgeInsets.symmetric(
                                                horizontal: 2,
                                                vertical: 4,
                                              )),
                                  constraints: BoxConstraints(
                                    maxWidth:
                                        MediaQuery.of(context).size.width *
                                        (pic.isNotEmpty ? 0.76 : 0.80),
                                  ),
                                  decoration: BoxDecoration(
                                    color: err
                                        ? kPink.withValues(alpha: 0.16)
                                        : mine
                                        ? kPrimary
                                        : Colors.transparent,
                                    borderRadius: mine
                                        ? BorderRadius.only(
                                            topLeft: const Radius.circular(18),
                                            topRight: const Radius.circular(18),
                                            bottomLeft: const Radius.circular(
                                              18,
                                            ),
                                            bottomRight: const Radius.circular(
                                              6,
                                            ),
                                          )
                                        : null,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (pic.isNotEmpty)
                                        ClipRRect(
                                          borderRadius:
                                              const BorderRadiusDirectional.only(
                                                topStart: Radius.circular(18),
                                                topEnd: Radius.circular(18),
                                                bottomStart: Radius.zero,
                                                bottomEnd: Radius.zero,
                                              ),
                                          child: ConstrainedBox(
                                            constraints: BoxConstraints(
                                              maxWidth:
                                                  (MediaQuery.of(
                                                            context,
                                                          ).size.width *
                                                          0.55)
                                                      .clamp(140.0, 240.0),
                                              maxHeight: 260,
                                            ),
                                            child: Image.memory(
                                              base64Decode(pic.split(',').last),
                                              fit: BoxFit.scaleDown,
                                              errorBuilder: (_, __, ___) =>
                                                  const SizedBox.shrink(),
                                            ),
                                          ),
                                        ),
                                      if (fileName.isNotEmpty && pic.isEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 7,
                                          ),
                                          child: _fileChip(
                                            fileName,
                                            mine: mine,
                                          ),
                                        ),
                                      GestureDetector(
                                        onLongPress: (!mine && !err && id > 0)
                                            ? () => _report(id)
                                            : null,
                                        child:
                                            pic.isNotEmpty &&
                                                body.trim().isNotEmpty
                                            ? Padding(
                                                padding:
                                                    const EdgeInsets.fromLTRB(
                                                      12,
                                                      8,
                                                      12,
                                                      10,
                                                    ),
                                                child: _markdown(body, style),
                                              )
                                            : _markdown(body, style),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              // صف الوقت والنسخ تحت ردود المساعد بس.
                              // رسايل المستخدم في شات المساعد من غير سطر تحت خالص،
                              // فالرسالة بتقرب من اللي بعدها بالمسافة الطبيعية.
                              if (!mine &&
                                  lastOfGroup &&
                                  (when != null || body.trim().isNotEmpty))
                                Padding(
                                  padding: const EdgeInsets.only(
                                    top: 4,
                                    left: 6,
                                    right: 6,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (!mine &&
                                          !err &&
                                          body.trim().isNotEmpty &&
                                          !(busy && i == 0)) ...[
                                        _CopyChip(body: body),
                                        if (when != null)
                                          const SizedBox(width: 6),
                                      ],
                                      if (when != null)
                                        Text(
                                          _timeLabel(when),
                                          textDirection: TextDirection.ltr,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            height: 1.2,
                                            color: Theme.of(context).hintColor,
                                          ),
                                        ),
                                      if (mine) ...[
                                        if (when != null)
                                          const SizedBox(width: 3),
                                        if (when != null)
                                          Icon(
                                            Icons.done_all_rounded,
                                            size: 12,
                                            color: Theme.of(context).hintColor,
                                          ),
                                        if (body.trim().isNotEmpty) ...[
                                          if (when != null)
                                            const SizedBox(width: 6),
                                          _CopyChip(body: body),
                                        ],
                                      ],
                                    ],
                                  ),
                                ),
                              if (!mine &&
                                  !err &&
                                  opts is List &&
                                  opts.isNotEmpty)
                                _options(s, opts),
                            ],
                          );
                        },
                      ),
                    ),
            ),
            if (busy)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    _TypingDots(color: Theme.of(context).hintColor),
                    const SizedBox(width: 10),
                    Text(
                      s.t('ai_thinking'),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Theme.of(context).hintColor,
                      ),
                    ),
                  ],
                ),
              ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: dark ? 0.55 : 0.45),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_pending.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (var i = 0; i < _pending.length; i++)
                                  _attachChip(i),
                              ],
                            ),
                          ),
                        ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          SizedBox(
                            width: 34,
                            height: 34,
                            child: Material(
                              color: Colors.white,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: busy ? _stop : _send,
                                child: Icon(
                                  busy
                                      ? Icons.stop_rounded
                                      : Icons.arrow_upward_rounded,
                                  size: busy ? 16 : 18,
                                  color: const Color(0xFF11161F),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: TextField(
                              controller: _input,
                              minLines: 1,
                              maxLines: 4,
                              textInputAction: TextInputAction.newline,
                              style: const TextStyle(fontSize: 15, height: 1.4),
                              decoration: InputDecoration(
                                hintText: T('ai_msg_hint'),
                                filled: false,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 8,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            tooltip: s.t('ai_attach_hint'),
                            onPressed: busy ? null : _attach,
                            icon: Icon(
                              Icons.attach_file_rounded,
                              size: 20,
                              color: Theme.of(context).hintColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// ساعة واحدة لكل الفقاعات، من نفس الدالة: «7:26 م» عربي و«7:26 PM» إنجليزي.
  String _timeLabel(DateTime w) => hm12(w.hour, w.minute);

  Widget _dayChip(AppState s, DateTime when) {
    final today = DateTime.now();
    final label = _sameDay(when, today)
        ? s.t('ai_today')
        : (_sameDay(when, today.subtract(const Duration(days: 1)))
              ? s.t('ai_yesterday')
              : '${when.day}/${when.month}/${when.year}');
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: Theme.of(context).hintColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor),
        ),
      ),
    );
  }

  Widget _fileChip(String name, {required bool mine}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
    decoration: BoxDecoration(
      color: mine
          ? Colors.black.withValues(alpha: 0.20)
          : Theme.of(context).colorScheme.surface.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          name.toLowerCase().endsWith('.pdf')
              ? Icons.picture_as_pdf_rounded
              : Icons.image_outlined,
          size: 15,
          color: mine ? Colors.white : kMintText,
        ),
        const SizedBox(width: 6),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 190),
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, color: mine ? Colors.white : null),
          ),
        ),
      ],
    ),
  );

  /// خيارات الرد: شبكة عمودين بارتفاع واحد ومسافات متساوية. لو العدد فردي،
  /// آخر خيار بياخد السطر كله، فالشكل بيبان مرتب مش عشوائي.
  Widget _options(AppState s, List opts) => Padding(
    padding: const EdgeInsets.only(top: 6, bottom: 12),
    child: LayoutBuilder(
      builder: (c, box) {
        const gap = 8.0;
        final items = [for (final o in opts.take(4)) '$o'];
        final half = (box.maxWidth - gap) / 2;
        final rows = <Widget>[];
        for (var i = 0; i < items.length; i += 2) {
          final a = items[i];
          final b = (i + 1 < items.length) ? items[i + 1] : null;
          rows.add(
            Row(
              children: [
                SizedBox(
                  width: b == null ? box.maxWidth : half,
                  child: _pill(a),
                ),
                if (b != null) ...[
                  const SizedBox(width: gap),
                  SizedBox(width: half, child: _pill(b)),
                ],
              ],
            ),
          );
          if (i + 2 < items.length) rows.add(const SizedBox(height: gap));
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        );
      },
    ),
  );

  Widget _pill(String text) => SizedBox(
    height: 40,
    child: GestureDetector(
      onTap: busy
          ? null
          : () {
              _input.text = text;
              _send();
            },
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: accentOn(context).withValues(alpha: 0.45)),
        ),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12.5, color: accentOn(context)),
        ),
      ),
    ),
  );

  Widget _welcome(AppState s) => ListView(
    padding: const EdgeInsets.all(18),
    children: [
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: accentOn(context).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const JellyMotion(size: 44, child: AssistantFace(size: 44)),
                const SizedBox(width: 10),
                Text(
                  s.t('ai_title'),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              s.t('ai_hint'),
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: Theme.of(context).hintColor,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      for (final k in ['ai_suggest1', 'ai_suggest2', 'ai_suggest3'])
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card(
            child: ListTile(
              leading: Icon(Icons.lightbulb_outline, color: accentOn(context)),
              title: Text(
                s.t(k),
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              trailing: const Icon(Icons.north_east_rounded, size: 16),
              onTap: () {
                _input.text = s.t(k);
                _send();
              },
            ),
          ),
        ),
      const SizedBox(height: 10),
      Text(
        s.t('ai_notice'),
        style: TextStyle(
          fontSize: 11.5,
          height: 1.5,
          color: Theme.of(context).hintColor,
        ),
      ),
    ],
  );
}

/// My study library: only this user's saved conversations (RLS).
class AiLibraryScreen extends StatefulWidget {
  const AiLibraryScreen({super.key, this.loader});

  /// Optional data source, used by tests and previews; the app uses the API.
  final Future<List<Map<String, dynamic>>> Function(dynamic state)? loader;
  @override
  State<AiLibraryScreen> createState() => _AiLibraryScreenState();
}

class _AiLibraryScreenState extends State<AiLibraryScreen> {
  List<Map<String, dynamic>> rows = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final s = context.read<AppState>();
    try {
      final r = await (widget.loader?.call(s) ?? s.api.aiConversations());
      if (mounted)
        setState(() {
          rows = r;
          loading = false;
        });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('ai_library'))),
      body: loading
          ? const Center(child: DairaLoader())
          : rows.isEmpty
          ? _emptyState(context, s)
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
              itemCount: rows.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (c, i) => _card(context, s, rows[i]),
            ),
    );
  }

  Widget _emptyState(BuildContext context, dynamic s) {
    final hint = Theme.of(context).hintColor;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: accentOn(context).withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.forum_outlined,
                size: 32,
                color: accentOn(context),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              s.t('ai_empty_lib'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              s.t('ai_empty_lib_sub'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, height: 1.6, color: hint),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AiScreen()),
                );
                load();
              },
              icon: const Icon(Icons.add_comment_outlined, size: 18),
              label: Text(s.t('ai_start_chat')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(BuildContext context, dynamic s, Map<String, dynamic> r) {
    final id = (r['id'] as num).toInt();
    final theme = Theme.of(context);
    final date = '${r['updated_at'] ?? ''}'.split('T').first;
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: theme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.5)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => AiScreen(conversationId: id)),
          );
          load();
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accentOn(context).withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 19,
                  color: accentOn(context),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${r['title'] ?? ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (date.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        date,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: theme.hintColor,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 19),
                tooltip: s.t('ai_delete'),
                onPressed: () async {
                  setState(
                    () => rows = rows
                        .where((e) => (e['id'] as num).toInt() != id)
                        .toList(),
                  );
                  try {
                    await s.api.aiDeleteConversation(id);
                  } catch (_) {
                    if (!mounted) return;
                    showToast(context, s.t('error'), kind: ToastKind.error);
                    load();
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Three dots that pulse while the answer is still coming.
class _TypingDots extends StatefulWidget {
  const _TypingDots({required this.color});
  final Color color;
  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Opacity(
              opacity:
                  0.25 +
                  0.75 *
                      ((1 - ((_c.value - i * 0.22).abs() % 1)).clamp(0.0, 1.0)),
              child: Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: widget.color,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
