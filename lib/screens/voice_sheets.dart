import 'dart:async';
import 'dart:io';
import 'package:just_audio/just_audio.dart' show ProcessingState;
import 'package:permission_handler/permission_handler.dart'
    show openAppSettings;
import 'package:provider/provider.dart';
import '../api.dart';
import '../voice_notes.dart';
import 'voice_note_controls.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../widgets.dart';
import '../strings.dart';

/// ألوان غرفة الصوت نفسها، عشان الشيتات تطلع من نفس العيلة.
const _bg = Color(0xFF0F131C);
const _ink = Color(0xFFF5EFDF);
const _dim = Color(0xFFC4C9D4);
const _green = Color(0xFF64748B);
const _gold = Color(0xFFE9B04A);
const _red = Color(0xFFD32F2F);

/// إطار الشيت: مقبض، عنوان، وقفل.
class SheetFrame extends StatelessWidget {
  const SheetFrame({
    super.key,
    required this.title,
    required this.child,
    this.action,
    this.maxHeight,
  });
  final String title;
  final Widget child;
  final Widget? action;
  final double? maxHeight;
  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight ?? 620),
      decoration: const BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Color(0x59000000),
            blurRadius: 40,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    textAlign: TextAlign.start,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: kHeadFont,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                      color: _ink,
                    ),
                  ),
                ),
                if (action != null) ...[const SizedBox(width: 8), action!],
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: () => Navigator.maybePop(context),
                  child: Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0x1AFFFFFF),
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: _ink,
                      textDirection: TextDirection.ltr,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Flexible(child: child),
        ],
      ),
    );
  }
}

/// شيت المحادثة: رسايل الغرفة + خانة كتابة.
class VoiceChatSheet extends StatefulWidget {
  const VoiceChatSheet({
    super.key,
    required this.notes,
    required this.onSend,
    this.me = 'أنت',
    this.roomId,
    this.canRecord,
    this.onVoiceSent,
    this.previewAudio,
    this.previewRecorder,
  });
  final List<Map<String, dynamic>> notes;
  final ValueChanged<String> onSend;
  final String me;
  final int? roomId;
  final bool Function()? canRecord;
  final VoidCallback? onVoiceSent;
  final Widget Function(Map<String, dynamic>)? previewAudio;
  final Widget? previewRecorder;
  @override
  State<VoiceChatSheet> createState() => _VoiceChatSheetState();
}

class _VoiceChatSheetState extends State<VoiceChatSheet>
    with WidgetsBindingObserver {
  final capture = VoiceCapture();
  final playback = VoicePlayback();
  Directory? draftFolder;
  bool ready = false;
  final drafts = <VoiceDraft>[];
  final uploading = <String>{};
  bool holding = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_setupVoice());
  }

  Future<void> _setupVoice() async {
    final id = widget.roomId;
    if (id == null || !voiceNotesSupported) return;
    final uid = context.read<AppState>().me?['id'];
    if (uid is! String || uid.isEmpty) return;
    if (kIsWeb) {
      if (mounted) setState(() => ready = true);
      return;
    }
    try {
      final folder = await voiceDraftFolder(uid, id, room: true);
      final stored = await loadVoiceDrafts(folder);
      if (mounted)
        setState(() {
          draftFolder = folder;
          ready = true;
          drafts.addAll(stored);
        });
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && capture.busy)
      unawaited(_finish(cancel: true));
  }

  Future<void> _start() async {
    if (!ready) await _setupVoice();
    if (!ready || capture.busy) return;
    if (widget.canRecord?.call() != true) {
      toast(context, T('room_voice_mute_first'));
      return;
    }
    holding = true;
    try {
      final recorded = await capture.start(
        draftFolder,
        () => unawaited(_finish()),
      );
      if (!mounted) return;
      if (capture.permissionDenied) {
        final m = ScaffoldMessenger.maybeOf(context);
        m?.showSnackBar(
          SnackBar(
            content: Text(T('voice_note_mic_denied')),
            action: SnackBarAction(
              label: T('settings'),
              onPressed: () => unawaited(openAppSettings()),
            ),
          ),
        );
      } else if (capture.permissionGrantedNow && !holding) {
        toast(context, T('voice_note_mic_ready'));
      }
      if (recorded && (!holding || !mounted)) await _finish(cancel: true);
    } catch (_) {
      if (mounted)
        toast(context, T('voice_note_record_failed'), kind: ToastKind.error);
    }
  }

  Future<void> _finish({bool cancel = false}) async {
    holding = false;
    try {
      final draft = await capture.finish(
        cancel: cancel || widget.canRecord?.call() != true,
      );
      if (draft == null || !mounted) return;
      setState(() => drafts.add(draft));
      await _upload(draft);
    } catch (_) {
      if (mounted)
        toast(context, T('voice_note_record_failed'), kind: ToastKind.error);
    }
  }

  Future<void> _upload(VoiceDraft note) async {
    final id = widget.roomId;
    if (id == null || uploading.contains(note.id)) return;
    final s = context.read<AppState>();
    setState(() => uploading.add(note.id));
    Object? lastError;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        await s.api
            .sendRoomVoice(id, note)
            .timeout(const Duration(seconds: 40));
        await removeVoiceDraft(note);
        if (mounted) {
          setState(() => drafts.remove(note));
          widget.onVoiceSent?.call();
        }
        if (mounted) setState(() => uploading.remove(note.id));
        return;
      } catch (e) {
        lastError = e;
        if (attempt == 0)
          await Future<void>.delayed(const Duration(milliseconds: 700));
      }
    }
    if (mounted) {
      toast(
        context,
        '${T('voice_note_send_failed')}: ${s.err(lastError ?? '')}',
        kind: ToastKind.error,
      );
      setState(() => uploading.remove(note.id));
    }
  }

  Widget _audio(Map<String, dynamic> note) {
    final path = '${note['voice_path']}';
    final ms = (note['voice_ms'] as num).toInt();
    final levels = (note['voice_levels'] as List? ?? const [])
        .whereType<num>()
        .map((v) => v.toDouble())
        .toList();
    final s = context.read<AppState>();
    return StreamBuilder<Duration>(
      stream: playback.player.positionStream,
      builder: (_, pos) => StreamBuilder(
        stream: playback.player.playerStateStream,
        builder: (_, state) {
          final active = playback.key == path;
          return VoiceNotePlayer(
            duration: Duration(milliseconds: ms),
            position: active ? (pos.data ?? Duration.zero) : Duration.zero,
            levels: levels,
            playing:
                active &&
                state.data?.playing == true &&
                state.data?.processingState != ProcessingState.completed,
            onToggle: () async {
              try {
                await playback.toggle(
                  path,
                  () => s.api.signedUrl('room-voice', path),
                );
              } catch (_) {
                if (mounted)
                  toast(
                    context,
                    T('voice_note_play_failed'),
                    kind: ToastKind.error,
                  );
              }
            },
          );
        },
      ),
    );
  }

  final _c = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    capture.dispose();
    playback.dispose();
    _c.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final t = _c.text.trim();
    if (t.isEmpty) return;
    widget.onSend(t);
    _c.clear();
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  @override
  Widget build(BuildContext context) {
    return SheetFrame(
      title: T('v_room_chat'),
      maxHeight: 560,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: widget.notes.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Text(
                        T('v_no_msgs'),
                        style: const TextStyle(
                          fontFamily: kAppFont,
                          fontFamilyFallback: kAppFallback,
                          fontSize: 13,
                          letterSpacing: 0,
                          color: _dim,
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scroll,
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                    itemCount: widget.notes.length,
                    itemBuilder: (c, i) {
                      final n = widget.notes[i];
                      final mine =
                          n['me'] == true || '${n['user_id'] ?? ''}' == 'me';
                      return Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  '${n['name'] ?? ''}',
                                  style: const TextStyle(
                                    fontFamily: kAppFont,
                                    fontFamilyFallback: kAppFallback,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0,
                                    color: _gold,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${n['time'] ?? ''}',
                                  style: const TextStyle(
                                    fontFamily: kAppFont,
                                    fontFamilyFallback: kAppFallback,
                                    fontSize: 11,
                                    letterSpacing: 0,
                                    color: _dim,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: mine
                                    ? const Color(0x2E1FB386)
                                    : const Color(0x14FFFFFF),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child:
                                  (widget.previewAudio != null ||
                                          voiceNotesSupported) &&
                                      n['voice_ms'] is num &&
                                      n['voice_path'] != null
                                  ? SizedBox(
                                      width: 200,
                                      child:
                                          widget.previewAudio?.call(n) ??
                                          _audio(n),
                                    )
                                  : Text(
                                      '${n['body'] ?? ''}',
                                      style: const TextStyle(
                                        fontFamily: kAppFont,
                                        fontFamilyFallback: kAppFallback,
                                        fontSize: 13.5,
                                        height: 1.45,
                                        letterSpacing: 0,
                                        color: _ink,
                                      ),
                                    ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          for (final draft in drafts)
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (uploading.contains(draft.id))
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(T('voice_note_sending')),
                  )
                else ...[
                  IconButton(
                    tooltip: T('cancel'),
                    onPressed: () async {
                      await removeVoiceDraft(draft);
                      if (mounted) setState(() => drafts.remove(draft));
                    },
                    icon: const Icon(Icons.close),
                  ),
                  TextButton.icon(
                    onPressed: () => _upload(draft),
                    icon: const Icon(Icons.refresh),
                    label: Text(T('voice_note_retry')),
                  ),
                ],
              ],
            ),
          if (widget.previewRecorder != null) widget.previewRecorder!,
          ListenableBuilder(
            listenable: capture,
            builder: (_, __) => capture.recording
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        VoiceRecordingStrip(
                          elapsed: capture.elapsed,
                          levels: capture.waveform,
                          onCancel: () => unawaited(_finish(cancel: true)),
                          onStop: () => unawaited(_finish()),
                        ),
                        Text(
                          T(
                            capture.cancelArmed
                                ? 'voice_note_release_cancel'
                                : 'voice_note_slide_cancel',
                          ),
                          style: const TextStyle(color: _dim, fontSize: 12),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
              16,
              10,
              16,
              10 + MediaQuery.paddingOf(context).bottom,
            ),
            decoration: const BoxDecoration(
              color: Color(0xFF141922),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _c,
                    maxLength: 500,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    style: const TextStyle(
                      fontFamily: kAppFont,
                      fontFamilyFallback: kAppFallback,
                      fontSize: 13.5,
                      color: _ink,
                    ),
                    decoration: InputDecoration(
                      hintText: T('v_type_room'),
                      counterText: '',
                      isDense: true,
                      hintStyle: const TextStyle(
                        fontFamily: kAppFont,
                        fontFamilyFallback: kAppFallback,
                        fontSize: 13,
                        letterSpacing: 0,
                        color: _dim,
                      ),
                      filled: true,
                      fillColor: const Color(0x14FFFFFF),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _c,
                  builder: (_, input, __) =>
                      (draftFolder != null || widget.previewRecorder != null) &&
                          input.text.trim().isEmpty
                      ? GestureDetector(
                          onLongPressStart: (_) => unawaited(_start()),
                          behavior: HitTestBehavior.opaque,
                          onLongPressMoveUpdate: (v) => capture.armCancel(
                            v.offsetFromOrigin.distance > 55,
                          ),
                          onLongPressEnd: (_) => unawaited(_finish()),
                          onLongPressCancel: () =>
                              unawaited(_finish(cancel: true)),
                          // من غير Tooltip: مستشعره للضغط المطوّل بيكسب الإيماءة والمايك ما بيسجّلش.
                          child: Semantics(
                            label: T('voice_note_hold'),
                            button: true,
                            child: Container(
                              width: 44,
                              height: 44,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: _green,
                              ),
                              child: const Icon(
                                Icons.mic_rounded,
                                color: Color(0xFF04241B),
                              ),
                            ),
                          ),
                        )
                      : GestureDetector(
                          onTap: _send,
                          child: Container(
                            width: 44,
                            height: 44,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: _green,
                            ),
                            child: const Icon(
                              Icons.send_rounded,
                              size: 20,
                              color: Color(0xFF04241B),
                              textDirection: TextDirection.ltr,
                            ),
                          ),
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

/// شيت الريأكشن: ست إيموجي بتتبعت للغرفة.
class VoiceReactionsSheet extends StatelessWidget {
  const VoiceReactionsSheet({super.key, required this.onPick});
  final ValueChanged<String> onPick;
  static const emojis = ['❤️', '😂', '👍', '🔥', '👏', '😮'];
  @override
  Widget build(BuildContext context) {
    return SheetFrame(
      title: T('v_react'),
      maxHeight: 220,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 26),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final e in emojis)
              GestureDetector(
                onTap: () => onPick(e),
                child: Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0x14FFFFFF),
                    border: Border.all(color: const Color(0x1FFFFFFF)),
                  ),
                  child: Text(
                    e,
                    style: const TextStyle(
                      fontSize: 22,
                      fontFamily: 'EmojiPreview',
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

/// شيت الدعوة: كود الغرفة والأعضاء.
class VoiceInviteSheet extends StatelessWidget {
  const VoiceInviteSheet({
    super.key,
    required this.code,
    required this.members,
    required this.onCopy,
    this.onShare,
  });
  final String code;
  final List<Map<String, dynamic>> members;
  final VoidCallback onCopy;
  final VoidCallback? onShare;
  @override
  Widget build(BuildContext context) {
    return SheetFrame(
      title: T('v_add_member'),
      maxHeight: 640,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0x14FFFFFF),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0x1FFFFFFF)),
              ),
              child: Column(
                children: [
                  Text(
                    T('v_room_code'),
                    style: TextStyle(
                      fontFamily: kAppFont,
                      fontFamilyFallback: kAppFallback,
                      fontSize: 12,
                      letterSpacing: 0,
                      color: _dim,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    code.isEmpty ? '----' : code,
                    style: const TextStyle(
                      fontFamily: kHeadFont,
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 6,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    T('v_code_hint'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: kAppFont,
                      fontFamilyFallback: kAppFallback,
                      fontSize: 12,
                      height: 1.5,
                      letterSpacing: 0,
                      color: _dim,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _Btn(
                    label: T('v_copy_code'),
                    icon: Icons.copy_rounded,
                    onTap: onCopy,
                    filled: true,
                  ),
                ),
                if (onShare != null) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: _Btn(
                      label: T('share'),
                      icon: Icons.ios_share_rounded,
                      onTap: onShare!,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 20),
            Text(
              '${T('v_room_people')} · ${arNum(members.length)}',
              style: const TextStyle(
                fontFamily: kHeadFont,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                letterSpacing: 0,
                color: _dim,
              ),
            ),
            const SizedBox(height: 10),
            for (final m in members)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFF1D2B45),
                      ),
                      child: Text(
                        '${m['name'] ?? ''}'.isEmpty
                            ? '؟'
                            : String.fromCharCode('${m['name']}'.runes.first),
                        style: const TextStyle(
                          fontFamily: kAppFont,
                          fontFamilyFallback: kAppFallback,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0,
                          color: Color(0xFF9DBCF5),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${m['name'] ?? ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: kAppFont,
                          fontFamilyFallback: kAppFallback,
                          fontSize: 13.5,
                          letterSpacing: 0,
                          color: _ink,
                        ),
                      ),
                    ),
                    if (m['host'] == true)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x29E9B04A),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          T('v_host'),
                          style: const TextStyle(
                            fontFamily: kAppFont,
                            fontFamilyFallback: kAppFallback,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0,
                            color: _gold,
                          ),
                        ),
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

/// شيت قائمة الغرفة (⋯): معلومات، كود، وخروج.
class VoiceMenuSheet extends StatelessWidget {
  const VoiceMenuSheet({
    super.key,
    required this.name,
    required this.subject,
    required this.members,
    required this.minutes,
    required this.code,
    required this.onCopy,
    required this.onLeave,
    this.onBubble,
  });
  final String name;
  final String subject;
  final int members;
  final int minutes;
  final String code;
  final VoidCallback onCopy;
  final VoidCallback onLeave;
  final VoidCallback? onBubble;
  @override
  Widget build(BuildContext context) {
    return SheetFrame(
      title: T('v_room'),
      maxHeight: 460,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0x14FFFFFF),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0x1FFFFFFF)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: kHeadFont,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                      color: _ink,
                    ),
                  ),
                  if (subject.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      subject,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: kAppFont,
                        fontFamilyFallback: kAppFallback,
                        fontSize: 12.5,
                        letterSpacing: 0,
                        color: _dim,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.people_alt_outlined,
                        size: 16,
                        color: _dim,
                        textDirection: TextDirection.ltr,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${arNum(members)} ${members == 1 ? T('v_person') : T('v_people')}',
                        style: const TextStyle(
                          fontFamily: kAppFont,
                          fontFamilyFallback: kAppFallback,
                          fontSize: 12.5,
                          letterSpacing: 0,
                          color: _dim,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Icon(
                        Icons.timer_outlined,
                        size: 16,
                        color: _dim,
                        textDirection: TextDirection.ltr,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${arNum(minutes)} ${T('v_minutes')}',
                        style: const TextStyle(
                          fontFamily: kAppFont,
                          fontFamilyFallback: kAppFallback,
                          fontSize: 12.5,
                          letterSpacing: 0,
                          color: _dim,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _Row(
              icon: Icons.key_rounded,
              label: T('v_room_code'),
              value: code.isEmpty ? '----' : code,
              onTap: onCopy,
            ),
            const SizedBox(height: 10),
            if (onBubble != null) ...[
              _Row(
                icon: Icons.bubble_chart_outlined,
                label: T('v_bubble'),
                value: T('v_open'),
                onTap: onBubble,
              ),
              const SizedBox(height: 10),
            ],
            _Row(
              icon: Icons.logout_rounded,
              label: T('v_leave'),
              danger: true,
              onTap: onLeave,
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.label,
    this.value,
    this.onTap,
    this.danger = false,
  });
  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback? onTap;
  final bool danger;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: danger ? const Color(0x1FD32F2F) : const Color(0x14FFFFFF),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 19,
              color: danger ? const Color(0xFFFF9A9A) : _ink,
              textDirection: TextDirection.ltr,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: kAppFont,
                  fontFamilyFallback: kAppFallback,
                  fontSize: 13.5,
                  letterSpacing: 0,
                  color: danger ? const Color(0xFFFF9A9A) : _ink,
                ),
              ),
            ),
            if (value != null)
              Text(
                value!,
                style: const TextStyle(
                  fontFamily: kAppFont,
                  fontFamilyFallback: kAppFallback,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 2,
                  color: _dim,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Btn extends StatelessWidget {
  const _Btn({
    required this.label,
    required this.icon,
    required this.onTap,
    this.filled = false,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool filled;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: filled ? _green : const Color(0x14FFFFFF),
          border: filled ? null : Border.all(color: const Color(0x1FFFFFFF)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: filled ? const Color(0xFF04241B) : _ink,
              textDirection: TextDirection.ltr,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontFamily: kAppFont,
                fontFamilyFallback: kAppFallback,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                letterSpacing: 0,
                color: filled ? const Color(0xFF04241B) : _ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
