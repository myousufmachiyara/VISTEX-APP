import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

class VoiceNotePlayer extends StatefulWidget {
  final Source source;
  final VoidCallback? onDelete;
  const VoiceNotePlayer({super.key, required this.source, this.onDelete});
  @override
  State<VoiceNotePlayer> createState() => _VoiceNotePlayerState();
}

class _VoiceNotePlayerState extends State<VoiceNotePlayer> {
  final AudioPlayer _player = AudioPlayer();
  final List<StreamSubscription> _subs = [];
  PlayerState _state = PlayerState.stopped;
  Duration _pos = Duration.zero;
  Duration _dur = Duration.zero;

  @override
  void initState() {
    super.initState();
    _subs.add(_player.onPlayerStateChanged.listen((s) => setState(() => _state = s)));
    _subs.add(_player.onDurationChanged.listen((d) => setState(() => _dur = d)));
    _subs.add(_player.onPositionChanged.listen((p) => setState(() => _pos = p)));
    _subs.add(_player.onPlayerComplete.listen((_) => setState(() { _pos = Duration.zero; _state = PlayerState.stopped; })));
  }

  @override
  void dispose() {
    for (final s in _subs) { s.cancel(); }
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_state == PlayerState.playing) {
      await _player.pause();
    } else if (_state == PlayerState.paused) {
      await _player.resume();
    } else {
      await _player.play(widget.source);
    }
  }

  String _fmt(Duration d) =>
      '${d.inMinutes.remainder(60).toString().padLeft(2, '0')}:${d.inSeconds.remainder(60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final maxMs = _dur.inMilliseconds > 0 ? _dur.inMilliseconds : 1;
    final value = _pos.inMilliseconds.clamp(0, maxMs).toDouble();
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(color: const Color(0xFFDCF8C6), borderRadius: BorderRadius.circular(24)),
      child: Row(
        children: [
          IconButton(
            icon: Icon(_state == PlayerState.playing ? Icons.pause_circle_filled : Icons.play_circle_fill, color: Colors.teal.shade700, size: 34),
            onPressed: _toggle,
          ),
          Expanded(
            child: Slider(
              value: value,
              max: maxMs.toDouble(),
              activeColor: Colors.teal.shade700,
              onChanged: (v) => _player.seek(Duration(milliseconds: v.toInt())),
            ),
          ),
          Text(_fmt(_state == PlayerState.stopped && _dur > Duration.zero ? _dur : _pos), style: const TextStyle(fontSize: 12)),
          if (widget.onDelete != null)
            IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: widget.onDelete),
          if (widget.onDelete == null) const SizedBox(width: 10),
        ],
      ),
    );
  }
}