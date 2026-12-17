import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'theme.dart';

/// Voice input using the phone's speech recognizer.
/// Picks Urdu, Pakistani English or English if the phone has it installed.
class VoiceHelper {
  static final SpeechToText _stt = SpeechToText();
  static bool _ready = false;
  static String? _locale;
  static void Function()? _onDone;

  static Future<bool> init() async {
    if (_ready) return true;
    try {
      _ready = await _stt.initialize(
        onStatus: (s) {
          if (s == 'done' || s == 'notListening') _onDone?.call();
        },
        onError: (_) => _onDone?.call(),
      );
      if (_ready) {
        final locales = await _stt.locales();
        for (final pref in ['ur_PK', 'en_PK', 'en_IN', 'en_US']) {
          final hit = locales.where((l) => l.localeId.replaceAll('-', '_') == pref).toList();
          if (hit.isNotEmpty) {
            _locale = hit.first.localeId;
            break;
          }
        }
      }
    } catch (_) {
      _ready = false;
    }
    return _ready;
  }

  static Future<void> listen({
    required void Function(String text, bool isFinal) onText,
    required void Function() onDone,
  }) async {
    _onDone = onDone;
    await _stt.listen(
      onResult: (r) => onText(r.recognizedWords, r.finalResult),
      localeId: _locale,
      listenFor: const Duration(seconds: 20),
      pauseFor: const Duration(seconds: 3),
      partialResults: true,
    );
  }

  static Future<void> stop() async {
    await _stt.stop();
  }
}

class MicButton extends StatefulWidget {
  final void Function(String text, bool isFinal) onText;
  final double size;
  const MicButton({super.key, required this.onText, this.size = 36});

  @override
  State<MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<MicButton> {
  bool active = false;

  Future<void> toggle() async {
    if (active) {
      await VoiceHelper.stop();
      if (mounted) setState(() => active = false);
      return;
    }
    final ok = await VoiceHelper.init();
    if (!ok) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Voice available nahi. Mic permission aur phone ki speech service check karein.'),
        ));
      }
      return;
    }
    if (mounted) setState(() => active = true);
    await VoiceHelper.listen(
      onText: (t, fin) {
        if (!mounted) return;
        widget.onText(t, fin);
        if (fin) setState(() => active = false);
      },
      onDone: () {
        if (mounted) setState(() => active = false);
      },
    );
  }

  @override
  void dispose() {
    if (active) VoiceHelper.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: toggle,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active ? Colors.red : kPrimary.withOpacity(0.12),
        ),
        child: Icon(
          active ? Icons.stop_rounded : Icons.mic_rounded,
          size: 20,
          color: active ? Colors.white : kPrimary,
        ),
      ),
    );
  }
}
