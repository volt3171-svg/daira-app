import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../glass_theme.dart';
import '../strings.dart';
import '../widgets.dart';
import '../mention.dart';
import 'post_sheets.dart';
import 'image_viewer.dart';
import 'open_profile.dart';
import 'post_action_menu.dart';
import 'profile_home.dart' show kProfGold;

/// ريأكشنز البوست: زي فيسبوك، بتيجي من ضغط مطوّل على «عجبني».
/// الريأكشنز المدعومة في السيرفر دلوقتي (post_likes_kind_check).
/// «غاضب» متجهّز في الأصول بس لسه محتاج migration قبل ما يظهر.
const List<String> kReactionOrder = ['like', 'love', 'haha', 'wow', 'sad'];

/// إيموجي القائمة (ستايل ١ و٢) والأيقونات الأحادية (ستايل ٣).
const List<String> kReactionEmoji = ['👍', '❤️', '😂', '😮', '😢', '😡'];


/// إيموجي الريأكشنز بشكل 3D ملوّن (PNG جوّه التطبيق، مش إيموجي النظام).
const Map<String, String> kReactionAsset = {
  'like': 'assets/reactions/like.png',
  'love': 'assets/reactions/love.png',
  'haha': 'assets/reactions/haha.png',
  'wow': 'assets/reactions/wow.png',
  'sad': 'assets/reactions/sad.png',
  'angry': 'assets/reactions/angry.png',
};

const Map<String, IconData> kReactionIcons = {
  'like': Icons.thumb_up_alt_rounded,
  'love': Icons.favorite_rounded,
  'haha': Icons.sentiment_very_satisfied_rounded,
  'wow': Icons.sentiment_very_satisfied_outlined,
  'sad': Icons.sentiment_dissatisfied_rounded,
  'angry': Icons.sentiment_very_dissatisfied_rounded,
};

const Map<String, Color> kReactionColors = {
  'like': kSealGold,
  'love': Color(0xFFE0574C),
  'haha': Color(0xFFE0A63C),
  'wow': Color(0xFFE0A63C),
  'sad': Color(0xFF6B8AFD),
  'angry': Color(0xFFDD5A3C),
};

/// تبويب «دايرتي»: فيد بوستاتك وبوستات الناس اللي في دايرتك — نشر، لايك،
/// تعليق، وشير. نفس لغة باقي التابات: كروت التطبيق وألوانه.
class DairaTab extends StatefulWidget {
  const DairaTab({super.key, this.debugFeed});

  /// بيانات جاهزة للرندر في الاختبارات بس.
  final List<Map<String, dynamic>>? debugFeed;

  @override
  State<DairaTab> createState() => _DairaTabState();
}

class _DairaTabState extends State<DairaTab> {
  List<Map<String, dynamic>>? feed;
  bool busy = false;
  bool failed = false;
  StreamSubscription? _sub;
  Timer? _rt;

  @override
  void initState() {
    super.initState();
    if (widget.debugFeed != null) {
      feed = widget.debugFeed;
      return;
    }
    load();
    // بوست جديد من أي حد في الدايرة بيوصل من الريلتايم: بنجمّع التحديثات
    // في طلب واحد بدل ما كل بوست يعمل طلب لوحده.
    final s = context.read<AppState>();
    _sub = s.events.stream.listen((e) {
      if (e['type'] != 'post' || !mounted) return;
      if (_rt?.isActive ?? false) return;
      _rt = Timer(const Duration(milliseconds: 900), load);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _rt?.cancel();
    super.dispose();
  }

  Future<void> load() async {
    final s = context.read<AppState>();
    if (mounted) setState(() => busy = true);
    try {
      final r = await s.api.feed();
      if (mounted) setState(() { feed = r; failed = false; busy = false; });
    } catch (_) {
      if (mounted) setState(() { feed ??= const []; failed = true; busy = false; });
    }
  }

  Future<void> _compose() async {
    final ok = await showPostCompose(context);
    if (ok == true) load();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    final list = feed;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(s.t('dayrati')),
        actions: [
          IconButton(
            tooltip: s.t('post_new'),
            icon: const Icon(Icons.edit_note_rounded),
            onPressed: _compose,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, kTabBarListPad),
          children: [
            _composerRow(s, t),
            const SizedBox(height: 14),
            if (list == null)
              Padding(
                padding: const EdgeInsets.only(top: 40),
                child: const Center(child: DairaLoader(size: 34)),
              )
            else if (list.isEmpty)
              _empty(s, t)
            else ...[
              for (final p in list) ...[
                PostCard(post: p, onChanged: load),
                const SizedBox(height: 12),
              ],
            ],
            if (failed && list != null && list.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  s.t('try_again'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: t.hintColor),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _composerRow(AppState s, ThemeData t) {
    final me = s.me ?? const <String, dynamic>{};
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: t.cardTheme.color, borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _compose,
        child: Row(
          children: [
            FramedAvatar(photo: me['photo'], name: '${me['name'] ?? ''}', size: 38),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                height: 38,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: AlignmentDirectional.centerStart,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .05),
                  borderRadius: BorderRadius.circular(19),
                  border: Border.all(color: Colors.white.withValues(alpha: .08)),
                ),
                child: Text(
                  s.t('dayrati_hint'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: kAppFont,
                    fontFamilyFallback: kAppFallback,
                    fontSize: 13,
                    color: t.hintColor,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.image_outlined, size: 21, color: kProfGold),
          ],
        ),
      ),
    );
  }

  Widget _empty(AppState s, ThemeData t) => Container(
        padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
        decoration: BoxDecoration(color: t.cardTheme.color, borderRadius: BorderRadius.circular(18)),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: kProfGold, width: 1.6),
              ),
              child: Icon(Icons.edit_note_rounded, size: 24, color: kProfGold),
            ),
            const SizedBox(height: 10),
            Text(
              s.t('feed_empty'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: kAppFont,
                fontFamilyFallback: kAppFallback,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: t.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              s.t('feed_empty_sub'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: kAppFont,
                fontFamilyFallback: kAppFallback,
                fontSize: 12.5,
                color: t.hintColor,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 42,
              child: FilledButton(
                onPressed: _compose,
                style: FilledButton.styleFrom(backgroundColor: kProfGold, foregroundColor: const Color(0xFF14171F)),
                child: Text(s.t('write_first_post')),
              ),
            ),
          ],
        ),
      );
}

/// كارت البوست (التصميم ٢ اللي اتوافق عليه): هيدر بصورة واسم ووقت، النص،
/// الصور، وتحت خط فاصل شريط اللايك والتعليق والشير.
class PostCard extends StatefulWidget {
  const PostCard({
    super.key,
    required this.post,
    this.onChanged,
    this.debugComments,
  });
  final Map<String, dynamic> post;
  final VoidCallback? onChanged;

  /// تعليقات جاهزة للرندر في الاختبارات بس.
  final List<Map<String, dynamic>>? debugComments;

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> with SingleTickerProviderStateMixin {
  late bool liked;
  late int likes, comments, shares;

  /// نوع الريأكشن بتاعي على البوست ('' = مفيش).
  late String reaction;

  /// مفتاح زرار «عجبني» عشان قائمة الريأكشنز تطلع فوقه بالظبط.
  final GlobalKey _likeKey = GlobalKey();

  /// التعليقات بتفتح جوه الكارت نفسه، مش في شيت.
  bool commentsOpen = false;

  /// أنيميشن الإيموجي: بيطلع فوق زرار «عجبني» وينزل يستقر عليه.
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 640),
  );
  String? burstKind;

  Map<String, dynamic> get p => widget.post;

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    liked = p['liked'] == true;
    reaction = '${p['my_reaction'] ?? ''}';
    likes = (p['likes'] as num?)?.toInt() ?? 0;
    comments = (p['comments'] as num?)?.toInt() ?? 0;
    shares = (p['shares'] as num?)?.toInt() ?? 0;
  }

  void _playBurst(String kind) {
    setState(() => burstKind = kind);
    _burst.forward(from: 0).whenComplete(() {
      if (mounted) setState(() => burstKind = null);
    });
  }

  Future<void> _setReaction(String kind) async {
    final s = context.read<AppState>();
    final id = (p['id'] as num?)?.toInt();
    if (id == null) return;
    final prevKind = reaction, prevLiked = liked, prevLikes = likes;
    setState(() {
      if (prevKind == kind) {
        reaction = '';
        liked = false;
        likes = (likes - 1).clamp(0, 1 << 30);
      } else {
        reaction = kind;
        _playBurst(kind);
        if (!prevLiked) likes += 1;
        liked = true;
      }
    });
    try {
      final r = await s.api.setReaction(id, kind);
      if (!mounted) return;
      setState(() {
        reaction = '${r['kind'] ?? ''}';
        liked = r['liked'] == true;
        likes = (r['likes'] as num?)?.toInt() ?? likes;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        reaction = prevKind;
        liked = prevLiked;
        likes = prevLikes;
      });
    }
  }

  /// قائمة الريأكشنز: كبسولة زجاجية فوق زرار «عجبني»، والإيموجيز
  /// بتطلع واحدة ورا التانية بحركة spring زي فيسبوك.
  Widget _reactionBar(BuildContext ctx, OverlayEntry entry) {
    final dark = Theme.of(ctx).brightness == Brightness.dark;
    return _ReactionPicker(
      dark: dark,
      onPick: (k) {
        entry.remove();
        _setReaction(k);
      },
    );
  }

  OverlayEntry? _reactionEntry;

  /// قائمة الريأكشنز: بتطلع فوق زرار «عجبني» زي فيسبوك.
  void _openReactionPicker() {
    final box = _likeKey.currentContext?.findRenderObject();
    if (box is! RenderBox) return;
    _reactionEntry?.remove();
    _reactionEntry = null;
    final origin = box.localToGlobal(Offset.zero);
    final screen = MediaQuery.of(context).size;
    final overlay = Overlay.of(context);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => entry.remove(),
            ),
          ),
          Positioned(
            bottom: (screen.height - origin.dy).clamp(0.0, screen.height) + 8,
            left: origin.dx.clamp(10.0, screen.width - 290),
            child: Material(
              color: Colors.transparent,
              child: _reactionBar(ctx, entry),
            ),
          ),
        ],
      ),
    );
    overlay.insert(entry);
    _reactionEntry = entry;
  }

  /// بتحرّك الفيد بحيث البوست ده يبقى من أول الشاشة، فاللي تحت منه فاضي
  /// لشيت التعليقات/الشير — فمفيش حاجة بتتغطّى من غير ما تبان.
  Future<void> _revealPost() async {
    try {
      await Scrollable.ensureVisible(
        context,
        alignment: 0,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } catch (_) {}
  }

  void _openComments() {
    if ((p['id'] as num?)?.toInt() == null) return;
    setState(() => commentsOpen = !commentsOpen);
  }

  Future<void> _share() async {
    final id = (p['id'] as num?)?.toInt();
    if (id == null) return;
    await _revealPost();
    if (!mounted) return;
    final done = await showPostShare(context, postId: id, body: '${p['body'] ?? ''}');
    if (!mounted) return;
    if (done == true) setState(() => shares += 1);
  }

  String _when(Object? iso) => postWhen(iso);

  bool get mine {
    final s = context.read<AppState>();
    final me = '${s.me?['id'] ?? ''}';
    final author = '${(p['author'] as Map?)?['id'] ?? ''}';
    return me.isNotEmpty && me == author;
  }

  Widget _postMenu(AppState s, ThemeData t) => Builder(
    builder: (btnCtx) => IconButton(
      tooltip: s.t('more_word'),
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      icon: Icon(Icons.more_horiz_rounded, color: t.hintColor),
      onPressed: () async {
        final rb = btnCtx.findRenderObject();
        final rect = rb is RenderBox && rb.hasSize
            ? rb.localToGlobal(Offset.zero) & rb.size
            : Rect.zero;
        final v = await showPostActionMenu(context, anchor: rect);
        if (!mounted || v == null) return;
        if (v == 'edit') {
          final ok = await showPostCompose(context, post: p);
          if (ok == true) widget.onChanged?.call();
          return;
        }
        await _confirmDelete(s);
      },
    ),
  );

  Future<void> _confirmDelete(AppState s) async {
    final id = (p['id'] as num?)?.toInt();
    if (id == null) return;
    final ok = await showGlassDialog<bool>(
      context: context,
      builder: (c) => PostDeleteDialog(
        question: s.t('delete_post_q'),
        cancelLabel: s.t('cancel'),
        deleteLabel: s.t('delete_word'),
        onCancel: () => Navigator.pop(c, false),
        onDelete: () => Navigator.pop(c, true),
      ),
    );
    if (ok != true || !mounted) return;
    final done = await s.api.deletePost(id);
    if (!mounted) return;
    if (done) {
      toast(context, s.t('post_deleted'), kind: ToastKind.done);
      widget.onChanged?.call();
    } else {
      toast(context, s.t('post_failed'), kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = context.read<AppState>();
    final author = (p['author'] as Map?) ?? const {};
    final name = '${author['name'] ?? ''}'.trim();
    final body = '${p['body'] ?? ''}'.trim();
    final images = ((p['images'] as List?) ?? const []).map((e) => '$e').where((e) => e.isNotEmpty).toList();
    final shared = p['shared_from'] as Map?;

    return Container(
      decoration: BoxDecoration(color: t.cardTheme.color, borderRadius: BorderRadius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  // العلامة ⋯ على نفس سطر الاسم مش على نص الكارت.
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FramedAvatar(
                      photo: author['photo'],
                      name: name,
                      size: 44,
                      onTap: () => openUserProfile(context, author['id']),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => openUserProfile(context, author['id']),
                            child: nameWithBadge(
                              name.isEmpty ? s.t('you_word') : name,
                              kind: '${author['verified_kind'] ?? ''}',
                              style: TextStyle(
                                fontFamily: kAppFont,
                                fontFamilyFallback: kAppFallback,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: t.colorScheme.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _when(p['created_at']),
                            style: TextStyle(
                              fontFamily: kAppFont,
                              fontFamilyFallback: kAppFallback,
                              fontSize: 11,
                              color: t.hintColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // صاحب البوست بس: قائمة ⋯ فيها تعديل ومسح.
                    if (mine) _postMenu(s, t),
                  ],
                ),
                if (body.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  MentionText(
                    body,
                    align: TextAlign.start,
                    style: TextStyle(
                      fontFamily: kAppFont,
                      fontFamilyFallback: kAppFallback,
                      fontSize: 13.5,
                      height: 1.65,
                      color: t.colorScheme.onSurface,
                    ),
                  ),
                ],
                if (shared != null) ...[
                  const SizedBox(height: 10),
                  _sharedBox(s, t, shared),
                ],
                if (images.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _images(images),
                ],
                const SizedBox(height: 12),
              ],
            ),
          ),
          // عدد التعليقات بس — مفيش دواير ريأكشنز ولا عدد لايكات.
          if (comments > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 2),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  TP('comments_count', {'n': qty(comments)}),
                  style: TextStyle(
                    fontFamily: kAppFont,
                    fontFamilyFallback: kAppFallback,
                    fontSize: 11.5,
                    color: t.hintColor,
                  ),
                ),
              ),
            ),
          Divider(
            height: 1,
            thickness: 1,
            indent: 12,
            endIndent: 12,
            color: t.dividerColor.withValues(alpha: .35),
          ),
          // صف الأكشنز: عجبني / تعليق / مشاركة، بالتساوي.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Row(
              children: [
                _likeAction(s, t),
                _action(s, t, Icons.chat_bubble_outline_rounded, s.t('comment_word'),
                    _openComments),
                _action(s, t, Icons.share_outlined, s.t('share_word'), _share),
              ],
            ),
          ),
          // التعليقات جوه الكارت نفسه: القائمة + مربع الكتابة، من غير X ولا عنوان.
          if (commentsOpen) ...[
            Divider(
              height: 1,
              thickness: 1,
              indent: 12,
              endIndent: 12,
              color: t.dividerColor.withValues(alpha: .35),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: PostCommentsBody(
                postId: (p['id'] as num?)?.toInt() ?? 0,
                inline: true,
                debugComments: widget.debugComments,
                onCount: (n) {
                  if (!mounted || n == comments) return;
                  setState(() => comments = n);
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// زرار «عجبني» ومعاه أنيميشن الإيموجي: بيطلع كبير فوق الزرار
  /// وينزل يستقر عليه (زي فيسبوك). الزرار نفسه بيفضى وقت الطلوع
  /// عشان مفيش حاجة تتراكب على التانية.
  Widget _likeAction(AppState s, ThemeData t) {
    final on = reaction.isNotEmpty;
    final icon = on ? kReactionIcons[reaction]! : Icons.thumb_up_alt_outlined;
    final c = on ? kReactionColors[reaction]! : t.hintColor;
    final label = on && reaction != 'like'
        ? s.t('react_$reaction')
        : s.t('like_word');
    return Expanded(
      child: AnimatedBuilder(
        animation: _burst,
        builder: (_, __) {
          final v = _burst.value.clamp(0.0, 1.0);
          final bursting = burstKind != null && _burst.isAnimating;
          // الزرار بيرجع يبان في آخر الأنيميشن بس.
          final showButton = !bursting || v >= 0.86;
          final btnOp = !bursting ? 1.0 : ((v - 0.86) / 0.14).clamp(0.0, 1.0);

          double dy = 0, scale = 1, emojiOp = 0;
          if (bursting) {
            if (v < 0.30) {
              final k = Curves.easeOutBack.transform((v / 0.30).clamp(0.0, 1.0));
              scale = 0.60 + 1.00 * k;
              dy = -18.0 * Curves.easeOutCubic.transform((v / 0.30).clamp(0.0, 1.0));
              emojiOp = (v / 0.12).clamp(0.0, 1.0);
            } else if (v < 0.55) {
              final k = ((v - 0.30) / 0.25).clamp(0.0, 1.0);
              scale = 1.60 - 0.25 * k;
              dy = -18.0 - 16.0 * Curves.easeOutCubic.transform(k);
              emojiOp = 1;
            } else if (v < 0.90) {
              final k = ((v - 0.55) / 0.35).clamp(0.0, 1.0);
              scale = 1.35 - 0.75 * Curves.easeInCubic.transform(k);
              dy = -34.0 * (1 - Curves.easeInCubic.transform(k));
              emojiOp = 1;
            } else {
              emojiOp = (1 - (v - 0.90) / 0.10).clamp(0.0, 1.0);
              scale = 0.60;
            }
          }

          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Opacity(
                opacity: btnOp,
                child: IgnorePointer(
                  ignoring: !showButton,
                  child: InkWell(
                    key: _likeKey,
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _setReaction('like'),
                    onLongPress: _openReactionPicker,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: 9, horizontal: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (on)
                            Image.asset(kReactionAsset[reaction]!,
                                width: 20, height: 20)
                          else
                            Icon(icon, size: 18, color: c),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: kAppFont,
                                fontFamilyFallback: kAppFallback,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: c,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (burstKind != null && emojiOp > 0)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Transform.translate(
                      offset: Offset(0, dy),
                      child: Opacity(
                        opacity: emojiOp,
                        child: Transform.scale(
                          scale: scale,
                          child: Center(
                            child: Image.asset(
                              kReactionAsset[burstKind] ??
                                  kReactionAsset['like']!,
                              width: 34,
                              height: 34,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  /// زرار أكشن واحد في صف «عجبني / تعليق / مشاركة».
  Widget _action(
    AppState s,
    ThemeData t,
    IconData icon,
    String label,
    VoidCallback tap, {
    Color? color,
    Key? key,
    VoidCallback? onLongPress,
  }) {
    final c = color ?? t.hintColor;
    return Expanded(
      child: InkWell(
        key: key,
        borderRadius: BorderRadius.circular(12),
        onTap: tap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: c),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: kAppFont,
                    fontFamilyFallback: kAppFallback,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: c,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sharedBox(AppState s, ThemeData t, Map shared) {
    final a = (shared['author'] as Map?) ?? const {};
    final body = '${shared['body'] ?? ''}'.trim();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: t.dividerColor.withValues(alpha: .6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              FramedAvatar(
                photo: a['photo'],
                name: '${a['name'] ?? ''}',
                size: 26,
                onTap: () => openUserProfile(context, a['id']),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => openUserProfile(context, a['id']),
                  child: Text(
                    TP('shared_from', {'name': '${a['name'] ?? ''}'}),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: kAppFont,
                      fontFamilyFallback: kAppFallback,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: t.hintColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (body.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              body,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: kAppFont,
                fontFamilyFallback: kAppFallback,
                fontSize: 12.5,
                height: 1.55,
                color: t.colorScheme.onSurface,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _images(List<String> paths) {
    // الضغط على أي صورة بيفتحها كاملة، وبتتنقل بين صور نفس البوست بالسحب.
    Widget img(String path, {double? h}) => GestureDetector(
          onTap: () => openPostImages(context, paths, paths.indexOf(path)),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SignedImage(bucket: 'posts', path: path, width: double.infinity, height: h, cacheWidth: 900, fit: BoxFit.cover),
          ),
        );
    if (paths.length == 1) {
      return AspectRatio(aspectRatio: 16 / 10, child: img(paths.first));
    }
    if (paths.length == 2) {
      return Row(
        children: [
          Expanded(child: AspectRatio(aspectRatio: 1, child: img(paths[0]))),
          const SizedBox(width: 6),
          Expanded(child: AspectRatio(aspectRatio: 1, child: img(paths[1]))),
        ],
      );
    }
    return Column(
      children: [
        AspectRatio(aspectRatio: 16 / 10, child: img(paths[0])),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(child: AspectRatio(aspectRatio: 1, child: img(paths[1]))),
            const SizedBox(width: 6),
            Expanded(
              child: AspectRatio(
                aspectRatio: 1,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    img(paths[2]),
                    if (paths.length > 3)
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: .45),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '+${qty(paths.length - 3)}',
                          style: const TextStyle(
                            fontFamily: kAppFont,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// وقت البوست بشكل قصير: «من ٥ دقيقة»، «من ٣ ساعات»، «امبارح»، «من ٤ يوم».
String postWhen(Object? iso) {
  final d = DateTime.tryParse('$iso')?.toLocal();
  if (d == null) return '';
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return T('now_word');
  if (diff.inMinutes < 60) return TP('minutes_ago', {'n': qty(diff.inMinutes)});
  if (diff.inHours < 24) return TP('hours_ago', {'n': qty(diff.inHours)});
  if (diff.inDays == 1) return T('yesterday_word');
  return TP('days_ago', {'n': qty(diff.inDays)});
}

/// ديالوج تأكيد حذف البوست: زجاج غامق صغير، «إلغاء» نص عادي، و«احذف» أحمر
/// من غير أي حدود.
class PostDeleteDialog extends StatelessWidget {
  const PostDeleteDialog({
    super.key,
    required this.question,
    required this.cancelLabel,
    required this.deleteLabel,
    required this.onCancel,
    required this.onDelete,
  });

  final String question;
  final String cancelLabel;
  final String deleteLabel;
  final VoidCallback onCancel;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final fg = Theme.of(context).colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            question,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: kAppFont,
              fontFamilyFallback: kAppFallback,
              fontSize: 14,
              height: 1.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: onCancel,
                  style: TextButton.styleFrom(
                    minimumSize: const Size.fromHeight(38),
                    padding: EdgeInsets.zero,
                    foregroundColor: Theme.of(context).hintColor,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                    ),
                  ),
                  child: Text(cancelLabel,
                      style: const TextStyle(
                          fontFamily: kAppFont,
                          fontFamilyFallback: kAppFallback,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: onDelete,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(38),
                    padding: EdgeInsets.zero,
                    elevation: 0,
                    backgroundColor: const Color(0xFFE0574C),
                    foregroundColor: Colors.white,
                    side: BorderSide.none,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                    ),
                  ),
                  child: Text(deleteLabel,
                      style: const TextStyle(
                          fontFamily: kAppFont,
                          fontFamilyFallback: kAppFallback,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// كبسولة الريأكشنز: كل إيموجي بيكبر بحركة spring ورا اللي قبله (زي فيسبوك).
class _ReactionPicker extends StatefulWidget {
  const _ReactionPicker({required this.dark, required this.onPick});
  final bool dark;
  final ValueChanged<String> onPick;

  @override
  State<_ReactionPicker> createState() => _ReactionPickerState();
}

class _ReactionPickerState extends State<_ReactionPicker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: widget.dark
            ? Colors.white.withValues(alpha: .10)
            : Colors.white.withValues(alpha: .62),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: widget.dark
              ? Colors.white.withValues(alpha: .16)
              : Colors.black.withValues(alpha: .06),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < kReactionOrder.length; i++)
            AnimatedBuilder(
              animation: _c,
              builder: (_, __) {
                final t = ((_c.value - i * 0.08) / 0.55).clamp(0.0, 1.0);
                final s = Curves.easeOutBack.transform(t);
                return Opacity(
                  opacity: t,
                  child: Transform.scale(
                    scale: 0.45 + 0.55 * s,
                    child: Transform.translate(
                      offset: Offset(0, 10 * (1 - s)),
                      child: GestureDetector(
                        key: ValueKey('rx-${kReactionOrder[i]}'),
                        onTap: () => widget.onPick(kReactionOrder[i]),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Image.asset(
                            kReactionAsset[kReactionOrder[i]]!,
                            width: 36,
                            height: 36,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
