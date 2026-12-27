import 'dart:io';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../widgets.dart';
import '../strings.dart';

/// عارض الصورة بحجم كامل: زوم بالإيدين، وشير.
void openImageViewer(BuildContext context, String path, {String bucket = 'chat'}) {
  Navigator.of(context, rootNavigator: true).push(PageRouteBuilder(
    opaque: false,
    // مش أسود مصمت: الشاشة اللي تحته تفضل باينة، فمفيش إطار أسود في النص.
    barrierColor: const Color(0xB3000000),
    transitionDuration: const Duration(milliseconds: 180),
    reverseTransitionDuration: const Duration(milliseconds: 140),
    pageBuilder: (_, __, ___) => ImageViewer(path: path, bucket: bucket),
    transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
  ));
}

class ImageViewer extends StatefulWidget {
  final String path;
  final String bucket;
  const ImageViewer({super.key, required this.path, this.bucket = 'chat'});
  @override
  State<ImageViewer> createState() => _ImageViewerState();
}

class _ImageViewerState extends State<ImageViewer> {
  String? url;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final u = await context.read<AppState>().api.signedUrl(widget.bucket, widget.path);
    if (mounted) setState(() => url = u);
  }

  Future<void> _save() async {
    final u = url;
    if (u == null || busy) return;
    setState(() => busy = true);
    try {
      if (!await Gal.hasAccess(toAlbum: true)) {
        if (!await Gal.requestAccess(toAlbum: true)) throw Exception('no_access');
      }
      final r = await http.get(Uri.parse(u));
      if (r.statusCode != 200) throw Exception('http_${r.statusCode}');
      await Gal.putImageBytes(r.bodyBytes, album: 'Daira');
      if (mounted) showToast(context, T('image_saved'), kind: ToastKind.done);
    } catch (_) {
      if (mounted) showToast(context, T('save_failed'), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _share() async {
    final u = url;
    if (u == null || busy) return;
    setState(() => busy = true);
    try {
      final r = await http.get(Uri.parse(u));
      final name = widget.path.split('/').last;
      final f = File('${Directory.systemTemp.path}/$name');
      await f.writeAsBytes(r.bodyBytes);
      await SharePlus.instance.share(ShareParams(files: [XFile(f.path, mimeType: 'image/jpeg')]));
    } catch (_) {
      if (mounted) showToast(context, T('share_photo_fail'), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // شفاف عشان السكریم الشفاف يبان من تحته بدل ما الشاشة تبقى سودة.
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Stack(children: [
          // الضغط على الخلفية بيقفل الصورة — مفيش X.
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).pop(),
              child: url == null
                ? const Center(child: BlockWait(size: 34, color: Colors.white70))
                : InteractiveViewer(
                    minScale: 1,
                    maxScale: 5,
                    child: Center(child: Image.network(url!, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined, color: Colors.white54, size: 40))),
                  ),
            ),
          ),
          Positioned(
            top: 6,
            left: 6,
            right: 6,
            child: Row(children: [
              const Spacer(),
              _CircleBtn(icon: Icons.download_rounded, onTap: _save, spin: busy),
              _CircleBtn(icon: Icons.ios_share_rounded, onTap: _share, spin: busy),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _CircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool spin;
  const _CircleBtn({required this.icon, required this.onTap, this.spin = false});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Material(
        color: Colors.white.withValues(alpha: 0.14),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: spin
                ? const BlockWait(size: 22, color: Colors.white)
                : Icon(icon, size: 20, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

/// عارض صور البوست: يتنقل بينهم بالسحب، والقفل بضغطة على الخلفية (مفيش X).
void openPostImages(BuildContext context, List<String> paths, int index, {String bucket = 'posts'}) {
  if (paths.isEmpty) return;
  Navigator.of(context, rootNavigator: true).push(PageRouteBuilder(
    opaque: false,
    barrierColor: const Color(0xB3000000),
    transitionDuration: const Duration(milliseconds: 180),
    reverseTransitionDuration: const Duration(milliseconds: 140),
    pageBuilder: (_, __, ___) => PostImagesViewer(paths: paths, index: index, bucket: bucket),
    transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
  ));
}

class PostImagesViewer extends StatefulWidget {
  const PostImagesViewer({super.key, required this.paths, required this.index, this.bucket = 'posts'});
  final List<String> paths;
  final int index;
  final String bucket;

  @override
  State<PostImagesViewer> createState() => _PostImagesViewerState();
}

class _PostImagesViewerState extends State<PostImagesViewer> {
  late final PageController _pc = PageController(initialPage: widget.index);
  late int i = widget.index;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _warm(i);
  }

  /// بيسخّن الصورة الحالية واللي قبلها واللي بعدها، فالسحب يبقى ناعم.
  void _warm(int at) {
    final near = <String>[
      if (at - 1 >= 0) widget.paths[at - 1],
      widget.paths[at],
      if (at + 1 < widget.paths.length) widget.paths[at + 1],
    ];
    SignedImage.warm(context, widget.bucket, near);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).maybePop(),
      child: ColoredBox(
        // نفس لون البار لكن مش مصمت: البروفايل يفضل ملموس تحته.
        color: const Color(0xE60A0D14),
        child: Stack(
        children: [
          PageView.builder(
            controller: _pc,
            allowImplicitScrolling: true,
            itemCount: widget.paths.length,
            onPageChanged: (v) {
              setState(() => i = v);
              _warm(v);
            },
            itemBuilder: (_, k) => InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: Center(
                child: SignedImage(
                  bucket: widget.bucket,
                  path: widget.paths[k],
                  fit: BoxFit.contain,
                  width: double.infinity,
                  height: double.infinity,
                ),
              ),
            ),
          ),
          if (widget.paths.length > 1)
            Positioned(
              top: 46,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withValues(alpha: .18)),
                    ),
                    child: Text(
                      '${qty(i + 1)} / ${qty(widget.paths.length)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontFamily: kAppFont,
                        fontFamilyFallback: kAppFallback,
                        decoration: TextDecoration.none,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      ),
    );
  }
}
