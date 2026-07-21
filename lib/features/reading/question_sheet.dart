import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../core/models/fortune.dart';
import '../../core/repositories.dart';
import '../../core/theme.dart';

/// Bas-konuş sesli soru-cevap alt sayfası.
class QuestionSheet extends ConsumerStatefulWidget {
  const QuestionSheet({super.key, required this.fortune});

  final Fortune fortune;

  static Future<void> show(BuildContext context, Fortune fortune) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: FalcimColors.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => QuestionSheet(fortune: fortune),
    );
  }

  @override
  ConsumerState<QuestionSheet> createState() => _QuestionSheetState();
}

enum _AskState { idle, recording, thinking, error }

class _QuestionSheetState extends ConsumerState<QuestionSheet> {
  final _recorder = AudioRecorder();
  final _answerPlayer = AudioPlayer();
  final _scrollController = ScrollController();

  _AskState _state = _AskState.idle;
  String? _errorText;
  List<FortuneMessage> _messages = [];
  int _questionsUsed = 0;
  bool _loadingHistory = true;

  int get _freeQuestions => widget.fortune.isPremium ? 3 : 1;
  bool get _premium => widget.fortune.isPremium;

  @override
  void initState() {
    super.initState();
    _questionsUsed = widget.fortune.questionsUsed;
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final msgs =
          await ref.read(fortuneRepositoryProvider).messages(widget.fortune.id);
      if (mounted) {
        setState(() {
          _messages = msgs;
          _loadingHistory = false;
        });
        _scrollToEnd();
      }
    } catch (_) {
      if (mounted) setState(() => _loadingHistory = false);
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _toggleRecording() async {
    if (_state == _AskState.recording) {
      await _finishRecording();
      return;
    }
    if (!await _recorder.hasPermission()) {
      setState(() {
        _state = _AskState.error;
        _errorText = 'Mikrofon izni gerekli. Ayarlardan izin verebilirsin.';
      });
      return;
    }
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/soru_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc, sampleRate: 44100),
      path: path,
    );
    setState(() {
      _state = _AskState.recording;
      _errorText = null;
    });
    // 30 sn üst sınır — soru kısa olmalı
    Timer(const Duration(seconds: 30), () {
      if (_state == _AskState.recording) _finishRecording();
    });
  }

  Future<void> _finishRecording() async {
    final path = await _recorder.stop();
    if (path == null) {
      setState(() => _state = _AskState.idle);
      return;
    }
    setState(() => _state = _AskState.thinking);
    try {
      final bytes = await File(path).readAsBytes();
      final answer = await ref.read(fortuneRepositoryProvider).askQuestion(
            fortuneId: widget.fortune.id,
            audioBytes: bytes,
          );
      if (!mounted) return;
      setState(() {
        _questionsUsed = answer.questionsUsed;
        _messages = [
          ..._messages,
          FortuneMessage(
            id: 'local_q_${DateTime.now().microsecondsSinceEpoch}',
            role: 'user',
            text: answer.questionText,
            createdAt: DateTime.now(),
          ),
          FortuneMessage(
            id: 'local_a_${DateTime.now().microsecondsSinceEpoch}',
            role: 'falci',
            text: answer.answerText,
            createdAt: DateTime.now(),
          ),
        ];
        _state = _AskState.idle;
      });
      _scrollToEnd();
      if (answer.answerAudioUrl != null) {
        await _answerPlayer.setUrl(answer.answerAudioUrl!);
        unawaited(_answerPlayer.play());
      }
    } on AskQuestionException catch (e) {
      if (!mounted) return;
      setState(() {
        _state = _AskState.error;
        _errorText = switch (e.code) {
          'premium_required' =>
            'Standart falda 1 soru hakkın var. Sesli ve 3 soru için Premium fal baktır.',
          'no_credit' => 'Ek soru için kredin yok. Kredi paketlerine göz at.',
          _ => 'Sorun çözümlenemedi, tekrar dener misin?',
        };
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _state = _AskState.error;
        _errorText = 'Bir sorun oldu, tekrar dener misin?';
      });
    }
  }

  @override
  void dispose() {
    _recorder.dispose();
    _answerPlayer.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remainingFree = (_freeQuestions - _questionsUsed).clamp(0, 99);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.72,
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: FalcimColors.surfaceHigh,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text('Falcına Sor',
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 4),
                  Text(
                    remainingFree > 0
                        ? 'Bu fal için $remainingFree soru hakkın var'
                        : _premium
                            ? 'Ek her soru bir kredi'
                            : 'Ek soru Premium falda',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loadingHistory
                  ? const Center(child: CircularProgressIndicator())
                  : _messages.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Text(
                              'Mikrofona dokun, sorunu sesli sor:\n'
                              '"Aşk hayatım ne olacak?"\n"O iş olacak mı?"',
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyLarge
                                  ?.copyWith(color: FalcimColors.textDim),
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _messages.length,
                          itemBuilder: (context, i) =>
                              _MessageBubble(_messages[i]),
                        ),
            ),
            if (_errorText != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(_errorText!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: FalcimColors.danger)),
              ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  if (_state == _AskState.thinking) ...[
                    Text('Falcın düşünüyor...',
                        style: Theme.of(context).textTheme.bodyMedium),
                    const SizedBox(height: 12),
                    const SizedBox(
                      width: 120,
                      child: LinearProgressIndicator(minHeight: 3),
                    ),
                  ] else
                    GestureDetector(
                      onTap: _toggleRecording,
                      child: Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _state == _AskState.recording
                              ? FalcimColors.danger
                              : FalcimColors.gold,
                        ),
                        child: Icon(
                          _state == _AskState.recording
                              ? Icons.stop
                              : Icons.mic,
                          size: 36,
                          color: const Color(0xFF241A05),
                        ),
                      )
                          .animate(
                            target: _state == _AskState.recording ? 1 : 0,
                            onPlay: (c) => c.repeat(reverse: true),
                          )
                          .scale(
                            begin: const Offset(1, 1),
                            end: const Offset(1.12, 1.12),
                            duration: 500.ms,
                          ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    switch (_state) {
                      _AskState.recording => 'Dinliyorum... bitince dokun',
                      _AskState.thinking => '',
                      _ => 'Dokun ve sor',
                    },
                    style: Theme.of(context).textTheme.bodySmall,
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

class _MessageBubble extends StatelessWidget {
  const _MessageBubble(this.message);

  final FortuneMessage message;

  @override
  Widget build(BuildContext context) {
    final isFalci = message.isFalci;
    return Align(
      alignment: isFalci ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.78),
        decoration: BoxDecoration(
          color: isFalci ? FalcimColors.surface : FalcimColors.surfaceHigh,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isFalci ? 4 : 16),
            bottomRight: Radius.circular(isFalci ? 16 : 4),
          ),
          border: isFalci
              ? Border.all(color: FalcimColors.goldDim.withValues(alpha: 0.4))
              : null,
        ),
        child: Text(message.text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.4)),
      ),
    );
  }
}
