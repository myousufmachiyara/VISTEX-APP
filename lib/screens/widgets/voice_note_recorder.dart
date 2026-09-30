import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'voice_note_player.dart';

class VoiceNoteRecorder extends StatefulWidget {
  final TextEditingController textController;
  final ValueChanged<String?> onVoiceChanged;
  final String hint;
  const VoiceNoteRecorder({super.key, required this.textController, required this.onVoiceChanged, this.hint = 'Type the objection…'});
  @override
  State<VoiceNoteRecorder> createState() => _VoiceNoteRecorderState();
}

class _VoiceNoteRecorderState extends State<VoiceNoteRecorder> {
  final AudioRecorder _recorder = AudioRecorder();
  Timer? _ticker;
  bool _recording = false;
  bool _willCancel = false;
  int _seconds = 0;
  String? _voicePath;

  @override
  void dispose() {
    _ticker?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  void _snack(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _start() async {
    if (!await _recorder.hasPermission()) {
      _snack('Microphone permission is required to record.');
      return;
    }
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/objection_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 64000, sampleRate: 22050), path: path);
    setState(() { _recording = true; _willCancel = false; _seconds = 0; });
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _seconds++));
  }

  Future<void> _finish() async {
    if (!_recording) return;
    _ticker?.cancel();
    final path = await _recorder.stop();
    final cancelled = _willCancel;
    final tooShort = _seconds < 1;
    setState(() => _recording = false);
    if (path == null) return;
    if (cancelled || tooShort) {
      try { File(path).deleteSync(); } catch (_) {}
      if (!cancelled) _snack('Hold the mic button to record.');
      return;
    }
    setState(() => _voicePath = path);
    widget.onVoiceChanged(path);
  }

  void _remove() {
    final p = _voicePath;
    if (p != null) { try { File(p).deleteSync(); } catch (_) {} }
    setState(() => _voicePath = null);
    widget.onVoiceChanged(null);
  }

  String get _timer => '${(_seconds ~/ 60).toString().padLeft(2, '0')}:${(_seconds % 60).toString().padLeft(2, '0')}';

  Widget _recordingIndicator() => Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28), border: Border.all(color: Colors.red.shade200)),
        child: Row(children: [
          const Icon(Icons.fiber_manual_record, color: Colors.red, size: 16),
          const SizedBox(width: 8),
          Text(_timer, style: const TextStyle(fontWeight: FontWeight.w600)),
          const Spacer(),
          Text(_willCancel ? 'Release to cancel' : '◀ Slide to cancel',
              style: TextStyle(color: _willCancel ? Colors.red : Colors.grey.shade600, fontSize: 12)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: _recording
                  ? _recordingIndicator()
                  : TextField(controller: widget.textController, minLines: 1, maxLines: 4, decoration: InputDecoration(hintText: widget.hint)),
            ),
            const SizedBox(width: 8),
            // The mic stays in the tree during recording so the long-press gesture isn't cancelled.
            GestureDetector(
              onLongPressStart: (_) => _start(),
              onLongPressMoveUpdate: (d) {
                final cancel = d.offsetFromOrigin.dx < -90;
                if (_recording && cancel != _willCancel) setState(() => _willCancel = cancel);
              },
              onLongPressEnd: (_) => _finish(),
              onTap: () => _snack('Hold the mic button to record.'),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: _recording ? 64 : 52,
                height: _recording ? 64 : 52,
                decoration: BoxDecoration(color: _recording ? Colors.red : Colors.teal, shape: BoxShape.circle),
                child: const Icon(Icons.mic, color: Colors.white),
              ),
            ),
          ],
        ),
        if (_voicePath != null && !_recording) VoiceNotePlayer(source: DeviceFileSource(_voicePath!), onDelete: _remove),
      ],
    );
  }
}