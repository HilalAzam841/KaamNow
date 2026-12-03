import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../core/voice.dart';
import '../../l10n/l10n.dart';
import 'common.dart';

const maxVoiceSeconds = 120;

String voiceLength(int seconds) => '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

/// On the new job screen: the customer records a short voice note describing the problem.
/// [onChanged] gets the recording, or null when it is removed.
class VoiceNoteRecorder extends StatefulWidget {
  const VoiceNoteRecorder({super.key, required this.onChanged});
  final ValueChanged<VoiceClip?> onChanged;

  @override
  State<VoiceNoteRecorder> createState() => _VoiceNoteRecorderState();
}

class _VoiceNoteRecorderState extends State<VoiceNoteRecorder> {
  // Created on first use, so the screen opens without touching the microphone or audio plugins.
  VoiceRecorder? _rec;
  VoicePlayer? _play;
  VoiceRecorder get _recorder => _rec ??= makeVoiceRecorder();
  VoicePlayer get _player => _play ??= _newPlayer();
  StreamSubscription<void>? _done;
  Timer? _timer;
  VoiceClip? _clip;
  bool _recording = false;
  bool _playing = false;
  int _elapsed = 0;

  VoicePlayer _newPlayer() {
    final p = makeVoicePlayer();
    _done = p.onComplete.listen((_) {
      if (mounted) setState(() => _playing = false);
    });
    return p;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _done?.cancel();
    if (_recording) _rec?.cancel();
    _rec?.dispose();
    _play?.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    bool ok;
    try {
      ok = await _recorder.start();
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    if (!ok) return showInfo(context, context.t.microphoneNeeded);
    setState(() {
      _recording = true;
      _elapsed = 0;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _elapsed++);
      if (_elapsed >= maxVoiceSeconds) _stop();
    });
  }

  Future<void> _stop() async {
    _timer?.cancel();
    VoiceClip? clip;
    try {
      clip = await _recorder.stop(_elapsed);
    } catch (_) {
      clip = null;
    }
    if (!mounted) return;
    setState(() {
      _recording = false;
      _clip = clip;
    });
    if (clip == null) showInfo(context, context.t.recordingFailed);
    widget.onChanged(clip);
  }

  Future<void> _togglePlay() async {
    if (_playing) {
      await _player.stop();
      if (mounted) setState(() => _playing = false);
      return;
    }
    setState(() => _playing = true);
    try {
      await _player.play(_clip!.bytes, _clip!.filename.endsWith('webm') ? 'audio/webm' : 'audio/mp4');
    } catch (_) {
      if (mounted) setState(() => _playing = false);
    }
  }

  Future<void> _remove() async {
    if (_playing) await _play?.stop();
    setState(() {
      _clip = null;
      _playing = false;
    });
    widget.onChanged(null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_recording) {
      return Card(
        key: const Key('voice-recording'),
        color: theme.colorScheme.errorContainer,
        child: ListTile(
          leading: Icon(Icons.fiber_manual_record, color: theme.colorScheme.error),
          title: Text(context.t.recordingVoice(voiceLength(_elapsed))),
          subtitle: Text(context.t.voiceMaxLength),
          trailing: FilledButton.icon(
            key: const Key('voice-stop'),
            onPressed: _stop,
            icon: const Icon(Icons.stop),
            label: Text(context.t.stop),
          ),
        ),
      );
    }
    if (_clip != null) {
      return Card(
        key: const Key('voice-recorded'),
        child: ListTile(
          leading: IconButton(
            key: const Key('voice-play'),
            tooltip: _playing ? context.t.stop : context.t.play,
            icon: Icon(_playing ? Icons.stop_circle : Icons.play_circle),
            onPressed: _togglePlay,
          ),
          title: Text(context.t.voiceNoteLength(voiceLength(_clip!.seconds))),
          subtitle: Text(context.t.voiceOnlyBookedWorker),
          trailing: IconButton(
            key: const Key('voice-remove'),
            tooltip: context.t.remove,
            icon: const Icon(Icons.delete_outline),
            onPressed: _remove,
          ),
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      OutlinedButton.icon(
        key: const Key('voice-record'),
        onPressed: _start,
        icon: const Icon(Icons.mic),
        label: Text(context.t.recordVoiceNote),
      ),
      const SizedBox(height: 4),
      Text(context.t.voiceOnlyBookedWorker, style: theme.textTheme.bodySmall),
    ]);
  }
}

/// Plays a saved voice note. The file is private, so [load] downloads it with the viewer's login.
class VoiceNotePlayer extends StatefulWidget {
  const VoiceNotePlayer(
      {super.key, required this.seconds, required this.contentType, required this.load, this.title, this.compact = false});
  final int seconds;
  final String contentType;
  final Future<Uint8List> Function() load;
  final String? title;

  /// A small play button and length, for a chat bubble.
  final bool compact;

  @override
  State<VoiceNotePlayer> createState() => _VoiceNotePlayerState();
}

class _VoiceNotePlayerState extends State<VoiceNotePlayer> {
  VoicePlayer? _play;
  StreamSubscription<void>? _done;
  Future<Uint8List>? _bytes;
  bool _playing = false;
  bool _loading = false;

  VoicePlayer get _player => _play ??= () {
    final p = makeVoicePlayer();
    _done = p.onComplete.listen((_) {
      if (mounted) setState(() => _playing = false);
    });
    return p;
  }();

  @override
  void dispose() {
    _done?.cancel();
    _play?.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_playing) {
      await _player.stop();
      if (mounted) setState(() => _playing = false);
      return;
    }
    setState(() => _loading = true);
    try {
      final bytes = await (_bytes ??= widget.load());
      if (!mounted) return;
      setState(() {
        _loading = false;
        _playing = true;
      });
      await _player.play(bytes, widget.contentType);
    } catch (_) {
      _bytes = null;
      if (!mounted) return;
      setState(() {
        _loading = false;
        _playing = false;
      });
      showInfo(context, context.t.voiceNoteFailed);
    }
  }

  Widget _compact(BuildContext context) {
    final theme = Theme.of(context);
    return Row(key: const Key('chat-voice-player'), mainAxisSize: MainAxisSize.min, children: [
      _loading
          ? const SizedBox(width: 40, height: 40, child: Padding(padding: EdgeInsets.all(10), child: CircularProgressIndicator(strokeWidth: 2)))
          : IconButton(
              key: const Key('chat-voice-toggle'),
              tooltip: _playing ? context.t.stop : context.t.play,
              icon: Icon(_playing ? Icons.stop_circle : Icons.play_circle_fill, size: 34, color: theme.colorScheme.primary),
              onPressed: _toggle,
            ),
      const SizedBox(width: 4),
      Icon(Icons.graphic_eq, color: theme.colorScheme.primary),
      const SizedBox(width: 8),
      Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(widget.title ?? context.t.voiceMessage, style: theme.textTheme.labelLarge),
        Text(voiceLength(widget.seconds), style: theme.textTheme.labelSmall),
      ]),
      const SizedBox(width: 8),
    ]);
  }

  @override
  Widget build(BuildContext context) => widget.compact ? _compact(context) : Card(
    key: const Key('voice-note-player'),
    child: ListTile(
      leading: _loading
          ? const SizedBox(width: 40, height: 40, child: Padding(padding: EdgeInsets.all(10), child: CircularProgressIndicator(strokeWidth: 2)))
          : IconButton(
              key: const Key('voice-note-toggle'),
              tooltip: _playing ? context.t.stop : context.t.play,
              icon: Icon(_playing ? Icons.stop_circle : Icons.play_circle, size: 32),
              onPressed: _toggle,
            ),
      title: Text(widget.title ?? context.t.customersVoiceNote),
      subtitle: Text(voiceLength(widget.seconds)),
    ),
  );
}
