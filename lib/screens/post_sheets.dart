import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../api.dart';
import '../glass_theme.dart';
import '../mention.dart';
import '../widgets.dart';
import '../share_sheet.dart';
import 'daira_tab.dart' show postWhen;
import '../strings.dart' show TP;
import 'open_profile.dart';
import 'profile_home.dart' show kProfGold;

/// شيت التطبيق القياسي: نفس الزجاج والشفافية والحد والـradius بتاع كل شيتات
/// التطبيق. الهالات اللي في الخلفية بتتشال وهي مفتوح (gSheetOpen) فمفيش
/// توهج بيبان ورا السطح، والشفافية زي ما هي.
Future<T?> _flatSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool scrollControlled = false,
}) =>
    showGlassSheet<T>(
      context: context,
      isScrollControlled: scrollControlled,
      builder: builder,
    );

/// شيت كتابة بوست: النص + الصور، وزرار النشر.
/// لو اتبعت له post، بيفتح في وضع التعديل: نفس النص والصور الحالية،
/// وزرار الحفظ بيحدّث نفس البوست بدل ما يعمل واحد جديد.
Future<bool?> showPostCompose(BuildContext context, {Map<String, dynamic>? post}) =>
    Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ComposePostScreen(post: post),
      ),
    );

/// كتابة البوست شاشة كاملة (مش شيت): رجوع في الهيدر، الكيبورد بيفتح على طول،
/// وزرار النشر ظاهر فوق الكيبورد.
class ComposePostScreen extends StatefulWidget {
  const ComposePostScreen({super.key, this.post});
  final Map<String, dynamic>? post;
  @override
  State<ComposePostScreen> createState() => _ComposePostScreenState();
}

class _ComposePostScreenState extends State<ComposePostScreen> {
  final text = TextEditingController();
  late final MentionController mention =
      MentionController((q) => context.read<AppState>().api.searchPeople(q));
  final images = <XFile>[];

  /// صور البوست الأصلي اللي لسه موجودة (بتتشال بالضغط على ×).
  late final List<String> kept =
      ((widget.post?['images'] as List?) ?? const []).map((e) => '$e').toList();
  bool sending = false;
  bool get editing => widget.post != null;
  int get totalImages => images.length + kept.length;

  @override
  void initState() {
    super.initState();
    if (editing) text.text = '${widget.post!['body'] ?? ''}';
  }

  @override
  void dispose() {
    mention.dispose();
    text.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    try {
      final x = await ImagePicker().pickMultiImage(imageQuality: 88, maxWidth: 1600);
      if (x.isEmpty) return;
      setState(() => images.addAll(x.take(6 - totalImages)));
    } catch (_) {}
  }

  Future<void> _publish() async {
    final s = context.read<AppState>();
    final body = text.text.trim();
    if (body.isEmpty && totalImages == 0) return;
    setState(() => sending = true);
    try {
      final paths = <String>[...kept];
      for (final f in images) {
        paths.add(await s.api.uploadPostImage(f));
      }
      if (editing) {
        final ok = await s.api.editPost(
          (widget.post!['id'] as num).toInt(),
          body,
          paths,
        );
        if (!ok) throw 'edit_failed';
      } else {
        await s.api.createPost(body, paths);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() => sending = false);
      toast(context, s.t('post_failed'), kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    final canPost = text.text.trim().isNotEmpty || totalImages > 0;
    final field = t.brightness == Brightness.dark
        ? Colors.white.withValues(alpha: .04)
        : const Color(0xFFF7F3EA);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context, false),
        ),
        title: Text(
          editing ? s.t('edit_word') : s.t('post_new'),
          style: TextStyle(
            fontFamily: kAppFont,
            fontFamilyFallback: kAppFallback,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: t.colorScheme.onSurface,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 14),
            child: FilledButton(
              onPressed: !canPost || sending ? null : _publish,
              style: FilledButton.styleFrom(
                backgroundColor: kProfGold,
                foregroundColor: const Color(0xFF14171F),
                disabledBackgroundColor: kProfGold.withValues(alpha: .28),
                disabledForegroundColor: const Color(0xFF14171F),
                minimumSize: const Size(84, 38),
                padding: const EdgeInsets.symmetric(horizontal: 22),
              ),
              child: sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: DairaLoader(size: 18, color: Color(0xFF14171F)),
                    )
                  : Text(
                      editing ? s.t('save') : s.t('publish'),
                      style: const TextStyle(
                        fontFamily: kAppFont,
                        fontFamilyFallback: kAppFallback,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MentionSuggestions(controller: mention, field: text),
              // مربع الكتابة: بياخد باقي الشاشة، مدوّر وبحدود خفيفة زي باقي التطبيق.
              Expanded(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  decoration: BoxDecoration(
                    color: field,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: t.dividerColor.withValues(alpha: .55),
                    ),
                  ),
                  child: TextField(
                    controller: text,
                    autofocus: true,
                    expands: true,
                    maxLines: null,
                    minLines: null,
                    textAlignVertical: TextAlignVertical.top,
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.newline,
                    onChanged: (_) {
                      mention.update(text.text, text.selection);
                      setState(() {});
                    },
                    style: TextStyle(
                      fontFamily: kAppFont,
                      fontFamilyFallback: kAppFallback,
                      fontSize: 14.5,
                      height: 1.6,
                      color: t.colorScheme.onSurface,
                    ),
                    decoration: InputDecoration(
                      hintText: s.t('post_placeholder'),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      isCollapsed: true,
                      hintStyle: TextStyle(
                        fontFamily: kAppFont,
                        fontFamilyFallback: kAppFallback,
                        fontSize: 14.5,
                        color: t.hintColor,
                      ),
                    ),
                  ),
                ),
              ),
              if (totalImages > 0) ...[
                const SizedBox(height: 10),
                SizedBox(
                  height: 96,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: totalImages,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      final isNew = idx < images.length;
                      final i = isNew ? idx : idx - images.length;
                      final thumb = isNew
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.file(File(images[i].path),
                                  width: 96, height: 96, fit: BoxFit.cover),
                            )
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: SignedImage(
                                  bucket: 'posts',
                                  path: kept[i],
                                  width: 96,
                                  height: 96),
                            );
                      return Stack(
                        children: [
                          thumb,
                          PositionedDirectional(
                            top: 3,
                            start: 3,
                            child: InkWell(
                              onTap: () => setState(() {
                                if (isNew) {
                                  images.removeAt(i);
                                } else {
                                  kept.removeAt(i);
                                }
                              }),
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: const BoxDecoration(
                                    color: Colors.black54,
                                    shape: BoxShape.circle),
                                child: const Icon(Icons.close_rounded,
                                    size: 14, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 12),
              // شريط الأدوات: مش عايم في الفراغ، ليه خلفية وحدود.
              Container(
                height: 54,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: field,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: t.dividerColor.withValues(alpha: .55),
                  ),
                ),
                child: Row(
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: totalImages >= 6 ? null : _pick,
                      child: Container(
                        height: 38,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: kProfGold.withValues(alpha: .14),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.add_photo_alternate_outlined,
                                size: 20, color: kProfGold),
                            const SizedBox(width: 7),
                            const Text(
                              'صورة',
                              style: TextStyle(
                                fontFamily: kAppFont,
                                fontFamilyFallback: kAppFallback,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: kProfGold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${qty(totalImages)} من ٦ صور',
                      style: TextStyle(
                        fontFamily: kAppFont,
                        fontFamilyFallback: kAppFallback,
                        fontSize: 11.5,
                        color: t.hintColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// جسم التعليقات: قائمة التعليقات + مربع الكتابة.
/// بيستخدم جوه الكارت نفسه (inline) وفي الشيت لو احتجناه.
class PostCommentsBody extends StatefulWidget {
  const PostCommentsBody({
    super.key,
    required this.postId,
    this.debugComments,
    this.onCount,
    this.inline = false,
  });

  final int postId;

  /// تعليقات جاهزة للرندر في الاختبارات بس.
  final List<Map<String, dynamic>>? debugComments;

  /// بتبلّغ الأب بعدد التعليقات بعد كل تحميل/إرسال.
  final ValueChanged<int>? onCount;

  /// جوه الكارت: من غير سكرول داخلي ومن غير حدود برة.
  final bool inline;

  @override
  State<PostCommentsBody> createState() => _PostCommentsBodyState();
}

class _PostCommentsBodyState extends State<PostCommentsBody> {
  List<Map<String, dynamic>>? list;
  final text = TextEditingController();
  late final MentionController mention =
      MentionController((q) => context.read<AppState>().api.searchPeople(q));
  bool sending = false;

  /// الرد على تعليق: بنمسك التعليق اللي بترد عليه والاسم بتاع صاحبه،
  /// عشان الرد يروح عليه ويظهر تحته — مش كتعليق جديد في آخر اللستة.
  int? replyTo;
  String replyName = '';

  void _startReply(int? id, String name) {
    if (id == null) return;
    setState(() {
      replyTo = id;
      replyName = name;
    });
    _focus.requestFocus();
  }

  void _cancelReply() {
    if (replyTo == null) return;
    setState(() {
      replyTo = null;
      replyName = '';
    });
  }

  /// مربع الكتابة والمفتاح بتاعه: لما الكيبورد يفتح بنزحزح الفيد عشان المربع
  /// يفضل باين فوق الكيبورد، مش يتخبى تحته ولا يطلع فوق الهيدر.
  final FocusNode _focus = FocusNode();
  final GlobalKey _composerKey = GlobalKey();
  Timer? _revealTimer;

  @override
  void initState() {
    super.initState();
    if (widget.debugComments != null) {
      list = widget.debugComments;
      return;
    }
    _load();
  }

  @override
  void dispose() {
    mention.dispose();
    _revealTimer?.cancel();
    _focus.dispose();
    text.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.postComments(widget.postId);
      if (!mounted) return;
      setState(() => list = r);
      widget.onCount?.call(r.length);
    } catch (_) {
      if (!mounted) return;
      setState(() => list ??= const []);
      widget.onCount?.call(list?.length ?? 0);
    }
  }

  Future<void> _send() async {
    final s = context.read<AppState>();
    final body = text.text.trim();
    if (body.isEmpty || sending) return;
    final parent = replyTo;
    setState(() => sending = true);
    try {
      await s.api.addPostComment(widget.postId, body, parent: parent);
      text.clear();
      if (mounted) {
        setState(() {
          replyTo = null;
          replyName = '';
        });
      }
      await _load();
      if (mounted) setState(() => sending = false);
    } catch (_) {
      if (!mounted) return;
      setState(() => sending = false);
      toast(context, s.t(parent == null ? 'comment_failed' : 'reply_failed'),
          kind: ToastKind.error);
    }
  }

  /// لايك التعليق: بيتغيّر على طول في الشكل، ولو السيرفر رفض بنرجّعه.
  Future<void> _toggleLike(int id) async {
    final s = context.read<AppState>();
    final all = list;
    if (all == null) return;
    final i = all.indexWhere((c) => _idOf(c) == id);
    if (i < 0) return;
    final before = Map<String, dynamic>.from(all[i]);
    final wasLiked = before['liked'] == true;
    final n = (before['likes'] as num?)?.toInt() ?? 0;
    setState(() {
      all[i] = {
        ...before,
        'liked': !wasLiked,
        'likes': wasLiked ? (n > 0 ? n - 1 : 0) : n + 1,
      };
    });
    try {
      final r = await s.api.toggleCommentLike(id);
      if (!mounted) return;
      setState(() {
        all[i] = {
          ...all[i],
          'liked': r['liked'] == true,
          'likes': (r['likes'] as num?)?.toInt() ?? all[i]['likes'],
        };
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => all[i] = before);
    }
  }

  /// لون الفقاعة ومربع الكتابة: في الفاتح بيبان على الكارت الأبيض.
  Color _tint(ThemeData t) => t.brightness == Brightness.dark
      ? Colors.white.withValues(alpha: .05)
      : const Color(0xFFF2EDE2);

  int _idOf(Map<String, dynamic> c) => (c['id'] as num?)?.toInt() ?? 0;

  /// التعليقات الجذرية: اللي مش رد على تعليق تاني موجود في نفس اللستة.
  List<Map<String, dynamic>> _rootsOf(List<Map<String, dynamic>> all) {
    final ids = all.map(_idOf).toSet();
    return all.where((c) {
      final p = (c['parent_id'] as num?)?.toInt();
      return p == null || !ids.contains(p);
    }).toList();
  }

  List<Map<String, dynamic>> _repliesOf(List<Map<String, dynamic>> all, int id) =>
      all.where((c) => (c['parent_id'] as num?)?.toInt() == id).toList();

  /// تعليق بشكل فيسبوك: مفيش فقاعة ولا حدود — الأفاتار والاسم والكلام
  /// على خلفية البوست نفسها، وتحتها سطر «أعجبني · رد · الوقت».
  Widget _item(BuildContext context, Map<String, dynamic> c,
      {List<Map<String, dynamic>> replies = const []}) {
    final t = Theme.of(context);
    final a = (c['author'] as Map?) ?? const {};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FramedAvatar(
              photo: a['photo'],
              name: '${a['name'] ?? ''}',
              size: 32,
              onTap: () => openUserProfile(context, a['id']),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _nameLine(t, a),
                  const SizedBox(height: 1),
                  _body(t, c),
                  _actionsLine(t, c),
                ],
              ),
            ),
          ],
        ),
        if (replies.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 40, top: 4),
            child: Container(
              // الخط الرأسي اللي بيوصل الردود بالتعليق الأصلي.
              decoration: BoxDecoration(
                border: BorderDirectional(
                  start: BorderSide(
                    color: t.dividerColor.withValues(alpha: .55),
                    width: 1.5,
                  ),
                ),
              ),
              padding: const EdgeInsetsDirectional.only(start: 10, top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final r in replies)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: _replyItem(context, r),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _nameLine(ThemeData t, Map a) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => openUserProfile(context, a['id']),
        child: nameWithBadge(
          '${a['name'] ?? ''}',
          kind: '${a['verified_kind'] ?? ''}',
          style: TextStyle(
            fontFamily: kAppFont,
            fontFamilyFallback: kAppFallback,
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: t.colorScheme.onSurface,
          ),
        ),
      );

  Widget _body(ThemeData t, Map<String, dynamic> c) => MentionText(
        '${c['body'] ?? ''}',
        style: TextStyle(
          fontFamily: kAppFont,
          fontFamilyFallback: kAppFallback,
          fontSize: 13,
          height: 1.5,
          color: t.colorScheme.onSurface,
        ),
      );

  /// عدّاد اللايكات فوق سطر الأفعال، زي فيسبوك: إيد صغيرة + الرقم.
  Widget _reactionsCount(ThemeData t, Map<String, dynamic> c) {
    final likes = (c['likes'] as num?)?.toInt() ?? 0;
    if (likes <= 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 10),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.thumb_up_alt_rounded, size: 12, color: kProfGold),
          const SizedBox(width: 4),
          Text(
            qty(likes),
            style: TextStyle(
              fontFamily: kAppFont,
              fontFamilyFallback: kAppFallback,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: t.hintColor,
            ),
          ),
        ],
      ),
    );
  }

  /// سطر الأفعال: «أعجبني · رد · الوقت» — نص رمادي صغير، مش أيقونات.
  Widget _actionsLine(ThemeData t, Map<String, dynamic> c) {
    final s = context.watch<AppState>();
    final id = _idOf(c);
    final a = (c['author'] as Map?) ?? const {};
    final liked = c['liked'] == true;
    final muted = TextStyle(
      fontFamily: kAppFont,
      fontFamilyFallback: kAppFallback,
      fontSize: 11.5,
      fontWeight: FontWeight.w700,
      color: t.hintColor,
    );
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 3),
      child: Row(
        children: [
          const Spacer(),
          _CommentLikeButton(
            key: ValueKey('comment_like_$id'),
            liked: liked,
            label: s.t('like_word'),
            onTap: () => _toggleLike(id),
          ),
          _dot(t),
          InkWell(
            key: ValueKey('comment_reply_$id'),
            borderRadius: BorderRadius.circular(8),
            onTap: () => _startReply(id, '${a['name'] ?? ''}'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
              child: Text(s.t('reply_word'),
                  style: muted.copyWith(color: t.hintColor)),
            ),
          ),
          _dot(t),
          Text(postWhen(c['created_at']), style: muted),
          // العدد في آخر السطر (الشمال في RTL) زي فيسبوك، مش سطر لوحده.
          _reactionsCount(t, c),
        ],
      ),
    );
  }

  Widget _dot(ThemeData t) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Text(
          '·',
          style: TextStyle(
            fontFamily: kAppFont,
            fontFamilyFallback: kAppFallback,
            fontSize: 11.5,
            color: t.hintColor.withValues(alpha: .7),
          ),
        ),
      );

  /// الرد: أفاتار أصغر، ونفس التخطيط من غير فقاعة، وجوه الخط الرأسي.
  Widget _replyItem(BuildContext context, Map<String, dynamic> r) {
    final t = Theme.of(context);
    final a = (r['author'] as Map?) ?? const {};
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FramedAvatar(
          photo: a['photo'],
          name: '${a['name'] ?? ''}',
          size: 26,
          onTap: () => openUserProfile(context, a['id']),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _nameLine(t, a),
              const SizedBox(height: 1),
              _body(t, r),
              _actionsLine(t, r),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    final items = list;
    // الردود بتتبني تحت التعليق الأصلي، فالليستة بتتعرض بالجذور بس.
    final roots = items == null ? const <Map<String, dynamic>>[] : _rootsOf(items);

    final Widget listPart = items == null
        ? const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(child: DairaLoader(size: 30)),
          )
        : items.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Center(
                  child: Text(
                    s.t('no_comments_yet'),
                    style: TextStyle(
                      fontFamily: kAppFont,
                      fontFamilyFallback: kAppFallback,
                      fontSize: 12.5,
                      color: t.hintColor,
                    ),
                  ),
                ),
              )
            : widget.inline
                // جوه الكارت: لستة بتسكرول في مساحة محدودة، مش Column بيفيض.
                ? ListView.separated(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    itemCount: roots.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => _item(context, roots[i],
                        replies: _repliesOf(items, _idOf(roots[i]))),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    itemCount: roots.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 14),
                    itemBuilder: (_, i) => _item(context, roots[i],
                        replies: _repliesOf(items, _idOf(roots[i]))),
                  );

    final composer = Padding(
      padding: widget.inline
          ? const EdgeInsets.only(top: 10)
          : const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // بترد على مين: شريط صغير فوق المربع، وبينشال بالضغط على ×
          // أو لما الرد يتبعت.
          if (replyTo != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsetsDirectional.fromSTEB(10, 5, 6, 5),
                      decoration: BoxDecoration(
                        color: kProfGold.withValues(alpha: .14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.reply_rounded,
                              size: 13, color: kProfGold),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              TP('replying_to', {'name': replyName}),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: kAppFont,
                                fontFamilyFallback: kAppFallback,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: kProfGold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: _cancelReply,
                            child: const Padding(
                              padding: EdgeInsets.all(2),
                              child: Icon(Icons.close_rounded,
                                  size: 14, color: kProfGold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          MentionSuggestions(controller: mention, field: text),
          Row(
        children: [
          Expanded(
            child: TextField(
              key: _composerKey,
              focusNode: _focus,
              controller: text,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              onChanged: (_) => mention.update(text.text, text.selection),
              style: TextStyle(
                fontFamily: kAppFont,
                fontFamilyFallback: kAppFallback,
                fontSize: 13.5,
                color: t.colorScheme.onSurface,
              ),
              decoration: InputDecoration(
                hintText: s.t('comment_hint'),
                isDense: true,
                filled: true,
                fillColor: _tint(t),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide.none,
                ),
                hintStyle: TextStyle(
                  fontFamily: kAppFont,
                  fontFamilyFallback: kAppFallback,
                  fontSize: 13,
                  color: t.hintColor,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: sending ? null : _send,
            child: Container(
              width: 40,
              height: 40,
              decoration:
                  const BoxDecoration(color: kProfGold, shape: BoxShape.circle),
              child: sending
                  ? const Padding(
                      padding: EdgeInsets.all(10),
                      child: DairaLoader(size: 20, color: Color(0xFF14171F)),
                    )
                  : const Icon(Icons.send_rounded,
                      size: 19, color: Color(0xFF14171F)),
            ),
          ),
        ],
          ),
        ],
      ),
    );

    if (widget.inline) {
      // التعليقات في مساحة محدودة: هي اللي بتعمل scroll، والصفحة والكارت ثابتين.
      final maxH = MediaQuery.of(context).size.height * .20;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // المساحة المحدودة للتعليقات بس (مش للحالة الفاضية عشان ميبقاش فيه فراغ).
          items != null && items.isNotEmpty
              ? ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: maxH),
                  child: listPart,
                )
              : listPart,
          composer,
        ],
      );
    }
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: listPart),
          Container(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: t.dividerColor.withValues(alpha: .5)),
              ),
            ),
            child: composer,
          ),
        ],
      ),
    );
  }
}


/// شيت الشير: بيفتح تحت البوست زي التعليقات، والخيارات في صف أفقي زي فيسبوك.
/// بيرجع true لو البوست اتشير.
Future<bool?> showPostShare(BuildContext context, {required int postId, required String body}) =>
    showGlassSheet<bool>(
      context: context,
      isScrollControlled: true,
      // سطح معتم: مفيش بوست ولا شريط تابات بيبان من ورا الشيت.
      opaque: true,
      backgroundColor: kShareSheetBase,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => _SharePostSheet(postId: postId, body: body),
    );

class _SharePostSheet extends StatefulWidget {
  const _SharePostSheet({required this.postId, required this.body});
  final int postId;
  final String body;
  @override
  State<_SharePostSheet> createState() => _SharePostSheetState();
}

class _SharePostSheetState extends State<_SharePostSheet> {
  String get link => 'https://dayra-link.surge.sh/?t=post&id=${widget.postId}';

  String get msg {
    final cut = widget.body.trim();
    final text = cut.length > 120 ? '${cut.substring(0, 120)}…' : cut;
    return [if (text.isNotEmpty) text, link].join('\n');
  }

  Future<void> _toChat() async {
    final s = context.read<AppState>();
    List<Map<String, dynamic>> convs = const [];
    try {
      convs = await s.api.listConversations();
    } catch (_) {}
    if (!mounted) return;
    final cid = await _flatSheet<int>(
      context,
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * .6,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Row(
                  children: [
                    Text(
                      s.t('pick_chat'),
                      style: TextStyle(
                        fontFamily: kAppFont,
                        fontFamilyFallback: kAppFallback,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Theme.of(ctx).colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: convs.length,
                  itemBuilder: (_, i) {
                    final c = convs[i];
                    final id = (c['id'] as num?)?.toInt();
                    return ListTile(
                      leading: FramedAvatar(photo: c['photo'], name: '${c['name'] ?? ''}', size: 38),
                      title: Text(
                        '${c['name'] ?? c['title'] ?? ''}',
                        style: TextStyle(
                          fontFamily: kAppFont,
                          fontFamilyFallback: kAppFallback,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onTap: id == null ? null : () => Navigator.pop(ctx, id),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (cid == null || !mounted) return;
    try {
      // كارت مشاركة جوه الرسالة: الرسالة نفسها فاضية والكارت بيتعرض من post_id.
      await s.api.sendMessage(cid, '', payload: {'share': 'post', 'id': widget.postId});
      await s.api.sharePost(widget.postId, convId: cid);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) toast(context, s.t('share_fail'), kind: ToastKind.error);
    }
  }

  Future<void> _copy() async {
    final s = context.read<AppState>();
    await Clipboard.setData(ClipboardData(text: link));
    if (mounted) {
      toast(context, s.t('link_copied'), kind: ToastKind.done);
      Navigator.pop(context, false);
    }
  }

  Future<void> _outside() async {
    final s = context.read<AppState>();
    try {
      await SharePlus.instance.share(ShareParams(text: msg));
      await s.api.sharePost(widget.postId);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) toast(context, s.t('share_fail'), kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    // شيت المشاركة القياسي: مقبض سحب، زرار مشاركة بيفتح شيت الأندرويد،
    // وبعده صفوف (نسخ / شير في شات / إلغاء). مفيش X ومفيش عناصر متراكبة.
    return _PostShareBody(
      title: s.t('share_word'),
      link: link,
      message: msg,
      onCopy: _copy,
      onShareToChat: _toChat,
      onShareOutside: _outside,
    );
  }
}

/// جسم شيت مشاركة البوست — بيستخدم نفس شكل شيت المشاركة القياسي.
class _PostShareBody extends StatelessWidget {
  const _PostShareBody({
    required this.title,
    required this.link,
    required this.message,
    required this.onCopy,
    required this.onShareToChat,
    required this.onShareOutside,
  });

  final String title;
  final String link;
  final String message;
  final Future<void> Function() onCopy;
  final Future<void> Function() onShareToChat;
  final Future<void> Function() onShareOutside;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 10),
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .28),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
            child: Text(
              title,
              style: const TextStyle(
                fontFamily: kAppFont,
                fontFamilyFallback: kAppFallback,
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: kCream,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: SizedBox(
              width: double.infinity,
              height: 46,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: kPrimary,
                  foregroundColor: kInk,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(14)),
                  ),
                ),
                onPressed: () => onShareOutside(),
                icon: const Icon(Icons.ios_share_rounded, size: 18),
                label: Text(
                  s.t('share_outside'),
                  style: const TextStyle(
                    fontFamily: kAppFont,
                    fontFamilyFallback: kAppFallback,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
          _shareRow(context, Icons.copy_rounded, s.t('copy_link'), () => onCopy()),
          _shareRow(context, Icons.chat_bubble_outline_rounded, s.t('share_to_chat'), () => onShareToChat()),
          _shareRow(context, Icons.close_rounded, s.t('cancel'), () async => Navigator.pop(context), dim: true),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _shareRow(BuildContext context, IconData icon, String label, Future<void> Function() onTap, {bool dim = false}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Material(
        color: const Color(0xFF1E2531),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => onTap(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Icon(icon, size: 19, color: dim ? kCream.withValues(alpha: .65) : kCream),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: kAppFont,
                      fontFamilyFallback: kAppFallback,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: dim ? kCream.withValues(alpha: .65) : kCream,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


/// «أعجبني» تحت التعليق: نص رمادي، وبيبقى ذهبي لما يتفعّل،
/// وبياخد نفس حركة لايك التطبيق (يكبر وينزل مكانه) لما تدوس عليه.
class _CommentLikeButton extends StatefulWidget {
  const _CommentLikeButton({
    super.key,
    required this.liked,
    required this.label,
    required this.onTap,
  });

  final bool liked;
  final String label;
  final VoidCallback onTap;

  @override
  State<_CommentLikeButton> createState() => _CommentLikeButtonState();
}

class _CommentLikeButtonState extends State<_CommentLikeButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 260));
  late final Animation<double> _pop = TweenSequence<double>([
    TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.35)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 45),
    TweenSequenceItem(
        tween: Tween(begin: 1.35, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 55),
  ]).animate(_c);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _tap() {
    final wasLiked = widget.liked;
    widget.onTap();
    if (!wasLiked) _c.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: _tap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        child: ScaleTransition(
          scale: _pop,
          alignment: Alignment.centerLeft,
          child: Text(
            widget.label,
            style: TextStyle(
              fontFamily: kAppFont,
              fontFamilyFallback: kAppFallback,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: widget.liked ? kProfGold : t.hintColor,
            ),
          ),
        ),
      ),
    );
  }
}
