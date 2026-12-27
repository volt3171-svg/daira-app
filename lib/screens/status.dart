import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../strings.dart';
import '../widgets.dart';
import '../glass_theme.dart';
import 'daira_tab.dart' show postWhen;
import 'open_profile.dart';

const Color kStatusGold = Color(0xFFE0A63C);
const Color kStatusDark = Color(0xFF1B2130);

/// ألوان خلفية الحالة النصية: هوية التطبيق بس (ذهبي/رمادي/أسود).
const List<List<Color>> kStatusBgs = [
  [Color(0xFF8A6A2E), Color(0xFF3A2E14)],
  [Color(0xFF2C3444), Color(0xFF14171F)],
  [Color(0xFF3A4152), Color(0xFF0F131B)],
  [Color(0xFF5E4A22), Color(0xFF1B2130)],
];

/// حلقة الصورة: بتتقسم بعدد الحالات — ذهبي للجديد ورمادي للمتشاف.
class StatusRing extends StatelessWidget {
  const StatusRing({super.key, required this.count, required this.seen, required this.child, this.size = 44});
  final int count;
  final int seen;
  final Widget child;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _RingPainter(count: count, seen: seen), child: Center(child: child)),
      );
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.count, required this.seen});
  final int count;
  final int seen;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 2.5;
    final rect = Rect.fromLTWH(stroke / 2 + 1, stroke / 2 + 1, size.width - stroke - 2, size.height - stroke - 2);
    if (count <= 1) {
      canvas.drawArc(
        rect,
        0,
        6.2831,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = seen >= 1 ? Colors.white.withValues(alpha: .35) : kStatusGold,
      );
      return;
    }
    final gap = 0.16;
    final sweep = (6.2831 - gap * count) / count;
    for (var i = 0; i < count; i++) {
      canvas.drawArc(
        rect,
        -1.5708 + i * (sweep + gap),
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..color = i < (count - seen) ? kStatusGold : Colors.white.withValues(alpha: .32),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.count != count || old.seen != seen;
}

/// شريط الحالات فوق في «دايرتي».
class StatusStrip extends StatefulWidget {
  const StatusStrip({super.key, this.debug, this.onCompose});
  final List<Map<String, dynamic>>? debug;
  final VoidCallback? onCompose;

  @override
  State<StatusStrip> createState() => StatusStripState();
}

class StatusStripState extends State<StatusStrip> {
  List<Map<String, dynamic>>? list;

  @override
  void initState() {
    super.initState();
    if (widget.debug != null) {
      list = widget.debug;
      return;
    }
    load();
  }

  Future<void> load() async {
    try {
      final r = await context.read<AppState>().api.statusFeed();
      if (mounted) setState(() => list = r);
    } catch (_) {
      if (mounted) setState(() => list ??= const []);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final items = list;
    if (items == null) return const SizedBox(height: 178);
    final mine = items.where((e) => e['mine'] == true).toList();
    final others = items.where((e) => e['mine'] != true).toList();
    return SizedBox(
      height: 178,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          if (mine.isNotEmpty)
            for (final m in mine) _personCard(s, m)
          else
            _addCard(s),
          for (final p in others) _personCard(s, p),
          if (mine.isNotEmpty) _addCard(s),
        ],
      ),
    );
  }

  Widget _addCard(AppState s) => GestureDetector(
        onTap: widget.onCompose ?? () => showStatusComposer(context),
        child: Container(
          width: 108,
          height: 168,
          margin: const EdgeInsets.symmetric(horizontal: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: kStatusDark,
            border: Border.all(color: Colors.white.withValues(alpha: .10)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: kStatusGold.withValues(alpha: .16),
                  border: Border.all(color: kStatusGold, width: 1.5),
                ),
                child: const Icon(Icons.add_rounded, color: kStatusGold, size: 24),
              ),
              const SizedBox(height: 10),
              Text(
                T('status_add'),
                style: const TextStyle(
                    fontFamily: kAppFont,
                    fontFamilyFallback: kAppFallback,
                    fontSize: 11.5,
                    color: kCream,
                    fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      );

  Widget _personCard(AppState s, Map<String, dynamic> p) {
    final items = ((p['items'] as List?) ?? const []).cast<Map>();
    final first = items.isEmpty ? const <String, dynamic>{} : Map<String, dynamic>.from(items.first);
    final body = '${first['body'] ?? ''}'.trim();
    final bg = kStatusBgs[((first['bg'] as num?)?.toInt() ?? 0) % kStatusBgs.length];
    final total = (p['total'] as num?)?.toInt() ?? items.length;
    final seen = (p['seen'] as num?)?.toInt() ?? 0;
    final name = '${p['name'] ?? ''}';
    return GestureDetector(
      onTap: () => openStatusViewer(context, p),
      child: Container(
        width: 108,
        height: 168,
        margin: const EdgeInsets.symmetric(horizontal: 5),
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(colors: bg, begin: Alignment.topCenter, end: Alignment.bottomCenter),
          border: Border.all(color: Colors.white.withValues(alpha: .10)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StatusRing(
              count: total,
              seen: seen,
              child: Avatar(photo: p['photo'] as String?, name: name, size: 34),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: SizedBox(
                width: double.infinity,
                child: Text(
                  body.length > 34 ? '${body.substring(0, 34).trimRight()}…' : body,
                  maxLines: 2,
                  softWrap: true,
                  textAlign: TextAlign.start,
                  textDirection: TextDirection.rtl,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: kAppFont,
                    fontFamilyFallback: kAppFallback,
                    fontSize: 11,
                    height: 1.5,
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              name.split(' ').first,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: kAppFont,
                fontFamilyFallback: kAppFallback,
                fontSize: 11,
                color: Colors.white.withValues(alpha: .92),
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// شاشة العرض الكاملة: تقدم تلقائي، اضغط يمين/شمال للتنقل، سحب لأسفل للقفل.
Future<void> openStatusViewer(BuildContext context, Map<String, dynamic> person) => Navigator.of(context).push(
      PageRouteBuilder(
        opaque: true,
        pageBuilder: (_, __, ___) => StatusViewer(person: person),
        transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
      ),
    );

class StatusViewer extends StatefulWidget {
  const StatusViewer({super.key, required this.person});
  final Map<String, dynamic> person;

  @override
  State<StatusViewer> createState() => _StatusViewerState();
}

class _StatusViewerState extends State<StatusViewer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 5));
  late List<Map<String, dynamic>> items;
  int i = 0;

  @override
  void initState() {
    super.initState();
    items = ((widget.person['items'] as List?) ?? const []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    _start();
  }

  void _start() {
    if (items.isEmpty) return;
    _markSeen();
    _c
      ..reset()
      ..addStatusListener((st) {
        if (st == AnimationStatus.completed) _next();
      })
      ..forward();
  }

  void _markSeen() {
    final id = (items[i]['id'] as num?)?.toInt();
    if (id == null || items[i]['seen'] == true) return;
    final api = context.read<AppState>().api;
    api.statusSeen(id).catchError((_) {});
    items[i]['seen'] = true;
  }

  void _next() {
    if (i + 1 < items.length) {
      setState(() => i++);
      _start();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _prev() {
    if (i > 0) {
      setState(() => i--);
      _start();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _viewers() async {
    final s = context.read<AppState>();
    final id = (items[i]['id'] as num?)?.toInt();
    if (id == null) return;
    List<Map<String, dynamic>> list = const [];
    try {
      list = await s.api.statusViewers(id);
    } catch (_) {}
    if (!mounted) return;
    await showGlassSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(T('status_viewers'),
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Theme.of(ctx).colorScheme.onSurface)),
              const SizedBox(height: 10),
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(T('status_no_viewers'), style: TextStyle(color: Theme.of(ctx).hintColor)),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: ListView(shrinkWrap: true, children: [
                    for (final v in list)
                      ListTile(
                        leading: Avatar(photo: v['photo'] as String?, name: '${v['name'] ?? ''}', size: 36),
                        title: nameWithBadge('${v['name'] ?? ''}',
                            kind: '${v['verified_kind'] ?? ''}',
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                        onTap: () => openUserProfile(ctx, v['viewer_id']),
                      ),
                  ]),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _delete() async {
    final s = context.read<AppState>();
    final id = (items[i]['id'] as num?)?.toInt();
    if (id == null) return;
    try {
      await s.api.statusDelete(id);
    } catch (_) {}
    if (!mounted) return;
    setState(() => items.removeAt(i));
    if (items.isEmpty) {
      Navigator.of(context).maybePop();
    } else {
      if (i >= items.length) i = items.length - 1;
      _start();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final it = items[i];
    final mine = widget.person['mine'] == true;
    final name = '${widget.person['name'] ?? ''}';
    final body = '${it['body'] ?? ''}';
    final image = it['image_path'] as String?;
    final bg = kStatusBgs[((it['bg'] as num?)?.toInt() ?? 0) % kStatusBgs.length];
    return GestureDetector(
      onTapUp: (d) {
        final w = MediaQuery.of(context).size.width;
        if (d.localPosition.dx < w / 3) {
          _prev();
        } else {
          _next();
        }
      },
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) > 200) Navigator.of(context).maybePop();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0B0F16),
        body: Stack(
          children: [
            Positioned.fill(
              child: image == null
                  ? DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: bg, begin: Alignment.topCenter, end: Alignment.bottomCenter),
                      ),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 26),
                          child: Text(
                            body,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: kAppFont,
                              fontFamilyFallback: kAppFallback,
                              fontSize: 19,
                              height: 1.7,
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    )
                  : SignedImage(bucket: 'posts', path: image, fit: BoxFit.cover, width: double.infinity, height: double.infinity, cacheWidth: 1080),
            ),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
                    child: Row(children: [
                      for (var k = 0; k < items.length; k++)
                        Expanded(
                          child: Container(
                            height: 3,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              color: k < i
                                  ? Colors.white
                                  : (k == i
                                      ? kStatusGold
                                      : Colors.white.withValues(alpha: .25)),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                    child: Row(children: [
                      GestureDetector(
                        onTap: () => openUserProfile(context, widget.person['user_id']),
                        child: Avatar(photo: widget.person['photo'] as String?, name: name, size: 34),
                      ),
                      const SizedBox(width: 9),
                      GestureDetector(
                        onTap: () => openUserProfile(context, widget.person['user_id']),
                        child: nameWithBadge(name,
                            kind: '${widget.person['verified_kind'] ?? ''}',
                            style: const TextStyle(
                                fontFamily: kAppFont,
                                fontFamilyFallback: kAppFallback,
                                fontSize: 13,
                                color: kCream,
                                fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        postWhen(it['created_at']),
                        style: TextStyle(
                            fontFamily: kAppFont,
                            fontFamilyFallback: kAppFallback,
                            fontSize: 11,
                            color: kCream.withValues(alpha: .6)),
                      ),
                      const Spacer(),
                      if (mine)
                        PopupMenuButton<String>(
                          color: kStatusDark,
                          icon: Icon(Icons.more_horiz_rounded, color: kCream.withValues(alpha: .85)),
                          onSelected: (v) {
                            if (v == 'delete') _delete();
                            if (v == 'viewers') _viewers();
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(value: 'viewers', child: Text(T('status_viewers'))),
                            PopupMenuItem(value: 'delete', child: Text(T('delete_word'))),
                          ],
                        ),
                    ]),
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                    child: Row(children: [
                      if (mine)
                        GestureDetector(
                          onTap: _viewers,
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(color: kStatusGold.withValues(alpha: .18), shape: BoxShape.circle),
                            child: const Icon(Icons.visibility_rounded, size: 19, color: kStatusGold),
                          ),
                        ),
                    ]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// شيت إضافة حالة: نص على خلفية لون، أو صورة من المعرض.
Future<void> showStatusComposer(BuildContext context) async {
  final s = context.read<AppState>();
  final text = TextEditingController();
  int bg = 0;
  String? imagePath;
  var busy = false;
  await showGlassSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => Padding(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(T('status_new'),
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: Theme.of(ctx).colorScheme.onSurface)),
            const SizedBox(height: 12),
            TextField(
              controller: text,
              maxLines: 3,
              maxLength: 200,
              textDirection: TextDirection.rtl,
              decoration: InputDecoration(hintText: T('status_hint'), counterText: ''),
            ),
            const SizedBox(height: 10),
            Row(children: [
              for (var i = 0; i < kStatusBgs.length; i++)
                GestureDetector(
                  onTap: () => setS(() => bg = i),
                  child: Container(
                    width: 34,
                    height: 34,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: kStatusBgs[i]),
                      border: Border.all(color: bg == i ? kStatusGold : Colors.transparent, width: 2),
                    ),
                  ),
                ),
              const Spacer(),
              TextButton.icon(
                onPressed: busy
                    ? null
                    : () async {
                        final f = await s.api.pickImage();
                        if (f == null) return;
                        setS(() => busy = true);
                        try {
                          final path = await s.api.uploadStatusImage(f);
                          setS(() {
                            imagePath = path;
                            busy = false;
                          });
                        } catch (_) {
                          setS(() => busy = false);
                        }
                      },
                icon: Icon(Icons.image_outlined, size: 18, color: Theme.of(ctx).hintColor),
                label: Text(T('photo_word'), style: TextStyle(fontSize: 12.5, color: Theme.of(ctx).hintColor)),
              ),
            ]),
            if (imagePath != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(T('status_image_ready'), style: TextStyle(fontSize: 11.5, color: Theme.of(ctx).hintColor)),
              ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        final body = text.text.trim();
                        if (body.isEmpty && imagePath == null) return;
                        setS(() => busy = true);
                        try {
                          await s.api.statusCreate(body: body, image: imagePath, bg: bg);
                          if (ctx.mounted) Navigator.pop(ctx);
                        } catch (_) {
                          setS(() => busy = false);
                        }
                      },
                child: Text(T('status_publish')),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
