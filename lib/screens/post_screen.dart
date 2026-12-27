import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../strings.dart';
import '../widgets.dart';
import 'daira_tab.dart' show PostCard, postWhen;
import 'open_profile.dart';

/// شاشة بوست واحد: بتفتح من كارت المشاركة في الشات أو من أي مكان عنده post_id.
class PostScreen extends StatefulWidget {
  const PostScreen({super.key, required this.postId});
  final int postId;

  @override
  State<PostScreen> createState() => _PostScreenState();
}

class _PostScreenState extends State<PostScreen> {
  Map<String, dynamic>? post;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await context.read<AppState>().api.postCard(widget.postId);
      if (mounted) setState(() => post = r.isEmpty ? null : r);
    } catch (_) {
      if (mounted) setState(() => post ??= null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = post;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('post_word'))),
      body: p == null
          ? const Center(child: DairaLoader())
          : ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              children: [PostCard(post: p, onChanged: _load)],
            ),
    );
  }
}

/// كارت مشاركة بوست جوه رسالة شات: صاحب البوست + أول سطرين + أول صورة.
class PostShareCard extends StatefulWidget {
  const PostShareCard({super.key, required this.postId, this.mine = false});
  final int postId;
  final bool mine;

  @override
  State<PostShareCard> createState() => _PostShareCardState();
}

class _PostShareCardState extends State<PostShareCard> {
  Map<String, dynamic>? post;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await context.read<AppState>().api.postCard(widget.postId);
      if (mounted) setState(() => post = r.isEmpty ? null : r);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final p = post;
    if (p == null) {
      return Container(
        width: 230,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .06),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const SizedBox(height: 44, child: Center(child: BlockWait(size: 18))),
      );
    }
    final a = (p['author'] as Map?) ?? const {};
    final body = '${p['body'] ?? ''}'.trim();
    final imgs = ((p['images'] as List?) ?? const []).map((e) => '$e').where((e) => e.isNotEmpty).toList();
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => PostScreen(postId: widget.postId)),
      ),
      child: Container(
        width: 236,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: .12)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () => openUserProfile(context, a['id']),
                  child: Avatar(photo: a['photo'] as String?, name: '${a['name'] ?? ''}', size: 26),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: GestureDetector(
                    onTap: () => openUserProfile(context, a['id']),
                    child: nameWithBadge(
                      '${a['name'] ?? ''}',
                      kind: '${a['verified_kind'] ?? ''}',
                      style: TextStyle(
                        fontFamily: kAppFont,
                        fontFamilyFallback: kAppFallback,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: t.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (body.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                body,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: kAppFont,
                  fontFamilyFallback: kAppFallback,
                  fontSize: 12.5,
                  height: 1.5,
                  color: t.colorScheme.onSurface,
                ),
              ),
            ],
            if (imgs.isNotEmpty) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SignedImage(
                  bucket: 'posts',
                  path: imgs.first,
                  width: 216,
                  height: 120,
                  cacheWidth: 440,
                  fit: BoxFit.cover,
                ),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              postWhen(p['created_at']),
              style: TextStyle(
                fontFamily: kAppFont,
                fontFamilyFallback: kAppFallback,
                fontSize: 10.5,
                color: t.hintColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
