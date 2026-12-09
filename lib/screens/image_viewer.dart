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
    barrierColor: Colors.black,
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
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(children: [
          Positioned.fill(
            child: url == null
                ? const Center(child: SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white70)))
                : InteractiveViewer(
                    minScale: 1,
                    maxScale: 5,
                    child: Center(child: Image.network(url!, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined, color: Colors.white54, size: 40))),
                  ),
          ),
          Positioned(
            top: 6,
            left: 6,
            right: 6,
            child: Row(children: [
              _CircleBtn(icon: Icons.close_rounded, onTap: () => Navigator.of(context).pop()),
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
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Icon(icon, size: 20, color: Colors.white),
          ),
        ),
      ),
    );
  }
}
