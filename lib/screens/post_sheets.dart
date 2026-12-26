import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../api.dart';
import '../glass_theme.dart';
import '../widgets.dart';
import 'daira_tab.dart' show postWhen;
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
    _flatSheet<bool>(
      context,
      scrollControlled: true,
      builder: (ctx) => _ComposeSheet(post: post),
    );

class _ComposeSheet extends StatefulWidget {
  const _ComposeSheet({this.post});
  final Map<String, dynamic>? post;
  @override
  State<_ComposeSheet> createState() => _ComposeSheetState();
}

class _ComposeSheetState extends State<_ComposeSheet> {
  final text = TextEditingController();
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
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    editing ? s.t('edit_word') : s.t('post_new'),
                    style: TextStyle(
                      fontFamily: kAppFont,
                      fontFamilyFallback: kAppFallback,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: t.colorScheme.onSurface,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context, false),
                    icon: Icon(Icons.close_rounded, color: t.hintColor),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              TextField(
                controller: text,
                autofocus: true,
                minLines: 3,
                maxLines: 8,
                textInputAction: TextInputAction.newline,
                onChanged: (_) => setState(() {}),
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
                  hintStyle: TextStyle(
                    fontFamily: kAppFont,
                    fontFamilyFallback: kAppFallback,
                    fontSize: 14.5,
                    color: t.hintColor,
                  ),
                ),
              ),
              if (totalImages > 0) ...[
                const SizedBox(height: 10),
                SizedBox(
                  height: 86,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: totalImages,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      // الأول الصور الجديدة من الجهاز، بعدها صور البوست الأصلية.
                      final isNew = idx < images.length;
                      final i = isNew ? idx : idx - images.length;
                      final thumb = isNew
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(File(images[i].path), width: 86, height: 86, fit: BoxFit.cover),
                            )
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: SignedImage(bucket: 'posts', path: kept[i], width: 86, height: 86),
                            );
                      return Stack(
                      children: [
                        thumb,
                        PositionedDirectional(
                          top: 2,
                          start: 2,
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
                              decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                              child: const Icon(Icons.close_rounded, size: 14, color: Colors.white),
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
              Row(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: totalImages >= 6 ? null : _pick,
                    child: Container(
                      height: 42,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: t.dividerColor),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.image_outlined, size: 20, color: kProfGold),
                          const SizedBox(width: 6),
                          Text(
                            qty(totalImages) == '٠' ? '' : qty(totalImages),
                            style: TextStyle(
                              fontFamily: kAppFont,
                              fontFamilyFallback: kAppFallback,
                              fontSize: 12.5,
                              color: t.hintColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: !canPost || sending ? null : _publish,
                    style: FilledButton.styleFrom(
                      backgroundColor: kProfGold,
                      foregroundColor: const Color(0xFF14171F),
                      disabledBackgroundColor: kProfGold.withValues(alpha: .3),
                      minimumSize: const Size(96, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 26),
                    ),
                    child: sending
                        ? const SizedBox(width: 18, height: 18, child: DairaLoader(size: 18, color: Color(0xFF14171F)))
                        : Text(editing ? s.t('save') : s.t('publish')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// شيت التعليقات: بيفتح تحت البوست على جزء من الشاشة (زي فيسبوك) — البوست
/// بيفضل ظاهر فوقه، ويتسحب لفوق فيكبر. بيرجع عدد التعليقات.
Future<int?> showPostComments(
  BuildContext context, {
  required int postId,
  List<Map<String, dynamic>>? debugComments,
}) =>
    showGlassFitSheet<int>(
      context: context,
      maxFraction: .62,
      builder: (ctx) => _CommentsSheet(postId: postId, debugComments: debugComments),
    );

class _CommentsSheet extends StatefulWidget {
  const _CommentsSheet({required this.postId, this.debugComments});
  final int postId;

  /// تعليقات جاهزة للرندر في الاختبارات بس.
  final List<Map<String, dynamic>>? debugComments;
  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> {
  List<Map<String, dynamic>>? list;
  final text = TextEditingController();
  bool sending = false;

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
    text.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final s = context.read<AppState>();
    try {
      final r = await s.api.postComments(widget.postId);
      if (mounted) setState(() => list = r);
    } catch (_) {
      if (mounted) setState(() => list ??= const []);
    }
  }

  Future<void> _send() async {
    final s = context.read<AppState>();
    final body = text.text.trim();
    if (body.isEmpty || sending) return;
    setState(() => sending = true);
    try {
      await s.api.addPostComment(widget.postId, body);
      text.clear();
      await _load();
      if (mounted) setState(() => sending = false);
    } catch (_) {
      if (!mounted) return;
      setState(() => sending = false);
      toast(context, s.t('comment_failed'), kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context);
    final items = list;
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 6),
                child: Row(
                  children: [
                    Text(
                      s.t('comments_title'),
                      style: TextStyle(
                        fontFamily: kAppFont,
                        fontFamilyFallback: kAppFallback,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: t.colorScheme.onSurface,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(context, items?.length ?? 0),
                      icon: Icon(Icons.close_rounded, color: t.hintColor),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: items == null
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: Center(child: DairaLoader(size: 34)),
                      )
                    : items.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 26),
                            child: Center(
                              child: Text(
                                s.t('no_comments_yet'),
                                style: TextStyle(
                                  fontFamily: kAppFont,
                                  fontFamilyFallback: kAppFallback,
                                  fontSize: 13,
                                  color: t.hintColor,
                                ),
                              ),
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                            itemCount: items.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 14),
                            itemBuilder: (_, i) {
                              final c = items[i];
                              final a = (c['author'] as Map?) ?? const {};
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  FramedAvatar(
                                    photo: a['photo'],
                                    name: '${a['name'] ?? ''}',
                                    size: 32,
                                    onTap: () => openUserProfile(context, a['id']),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: .05),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  '${a['name'] ?? ''}',
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontFamily: kAppFont,
                                                    fontFamilyFallback: kAppFallback,
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: t.colorScheme.onSurface,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                postWhen(c['created_at']),
                                                style: TextStyle(
                                                  fontFamily: kAppFont,
                                                  fontFamilyFallback: kAppFallback,
                                                  fontSize: 10.5,
                                                  color: t.hintColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '${c['body'] ?? ''}',
                                            style: TextStyle(
                                              fontFamily: kAppFont,
                                              fontFamilyFallback: kAppFallback,
                                              fontSize: 13,
                                              height: 1.55,
                                              color: t.colorScheme.onSurface,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: t.dividerColor.withValues(alpha: .5))),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: text,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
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
                          fillColor: Colors.white.withValues(alpha: .05),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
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
                        decoration: const BoxDecoration(color: kProfGold, shape: BoxShape.circle),
                        child: sending
                            ? const Padding(
                                padding: EdgeInsets.all(10),
                                child: DairaLoader(size: 20, color: Color(0xFF14171F)),
                              )
                            : const Icon(Icons.send_rounded, size: 19, color: Color(0xFF14171F)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
  }
}

/// شيت الشير: بيفتح تحت البوست زي التعليقات، والخيارات في صف أفقي زي فيسبوك.
/// بيرجع true لو البوست اتشير.
Future<bool?> showPostShare(BuildContext context, {required int postId, required String body}) =>
    showGlassFitSheet<bool>(
      context: context,
      maxFraction: .5,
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
      await s.api.sendMessage(cid, msg);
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
    final t = Theme.of(context);
    // خيار الشير زي فيسبوك: دايرة فيها أيقونة والاسم تحتها، والتلاتة في صف
    // أفقي واحد متساوي المسافات — ماينكسروش على ٣٦٠px ولا نص يدخل في نص.
    Widget opt(IconData i, String label, VoidCallback tap) => Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: tap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: kProfGold.withValues(alpha: .16),
                    ),
                    child: Icon(i, size: 24, color: kProfGold),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: kAppFont,
                      fontFamilyFallback: kAppFallback,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: t.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                s.t('shared_word'),
                style: TextStyle(
                  fontFamily: kAppFont,
                  fontFamilyFallback: kAppFallback,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: t.colorScheme.onSurface,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                opt(Icons.chat_bubble_outline_rounded, s.t('share_to_chat'), _toChat),
                opt(Icons.link_rounded, s.t('copy_link'), _copy),
                opt(Icons.ios_share_rounded, s.t('share_outside'), _outside),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
