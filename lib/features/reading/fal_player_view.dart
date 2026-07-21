import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/models/falci.dart';
import '../../core/models/fortune.dart';
import '../../core/repositories.dart';
import '../../core/theme.dart';
import '../../shared/widgets.dart';
import 'question_sheet.dart';

/// Hazır falın sesli oynatıcısı: senkron altyazı, bölümler, semboller.
class FalPlayerView extends ConsumerStatefulWidget {
  const FalPlayerView({super.key, required this.fortune, this.falci});

  final Fortune fortune;
  final Falci? falci;

  @override
  ConsumerState<FalPlayerView> createState() => _FalPlayerViewState();
}

class _FalPlayerViewState extends ConsumerState<FalPlayerView>
    with SingleTickerProviderStateMixin {
  final _player = AudioPlayer();
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<bool>? _playingSub;
  late final AnimationController _pulse;
  bool _loading = true;
  bool _loadFailed = false;
  bool _speaking = false;
  int _activeSentence = -1;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  Fortune get fortune => widget.fortune;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    // Falcı konuşurken (ses çalarken) sahne "canlansın", durunca dinginleşsin.
    _playingSub = _player.playingStream.listen((playing) {
      if (playing) {
        if (!_pulse.isAnimating) _pulse.repeat();
      } else {
        _pulse.stop();
      }
      if (mounted && playing != _speaking) setState(() => _speaking = playing);
    });
    _loadAudio();
  }

  Future<void> _loadAudio() async {
    if (fortune.audioPath == null) {
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
      return;
    }
    try {
      final url = await ref
          .read(fortuneRepositoryProvider)
          .signedAudioUrl(fortune.audioPath!);
      final duration = await _player.setUrl(url);
      _posSub = _player.positionStream.listen(_onPosition);
      setState(() {
        _loading = false;
        _duration = duration ?? Duration.zero;
      });
      unawaited(_player.play()); // fal hazır — falcı konuşmaya başlasın
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadFailed = true;
        });
      }
    }
  }

  void _onPosition(Duration pos) {
    final secs = pos.inMilliseconds / 1000.0;
    var idx = -1;
    for (var i = 0; i < fortune.sentences.length; i++) {
      if (secs >= fortune.sentences[i].start) {
        idx = i;
      } else {
        break;
      }
    }
    if (idx != _activeSentence || pos != _position) {
      setState(() {
        _activeSentence = idx;
        _position = pos;
      });
    }
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _playingSub?.cancel();
    _pulse.dispose();
    _player.dispose();
    super.dispose();
  }

  String _fmt(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final falci = widget.falci;
    final voiced = !_loadFailed && fortune.audioPath != null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        if (voiced && falci != null)
          _SpeakingStage(
            falci: falci,
            pulse: _pulse,
            speaking: _speaking,
            wasFree: fortune.wasFree,
          )
        else if (falci != null)
          _HeaderRow(falci: falci, wasFree: fortune.wasFree),
        const SizedBox(height: 20),

        // ---- Altyazı sahnesi ----
        if (_loading)
          const SizedBox(
              height: 160, child: Center(child: CircularProgressIndicator()))
        else if (voiced) ...[
          Container(
            constraints: const BoxConstraints(minHeight: 160),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: FalcimColors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: FalcimColors.surfaceHigh),
            ),
            alignment: Alignment.center,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              child: Text(
                _activeSentence >= 0 &&
                        _activeSentence < fortune.sentences.length
                    ? fortune.sentences[_activeSentence].text
                    : '"${falci?.name ?? 'Falcın'}" konuşmaya başlıyor...',
                key: ValueKey(_activeSentence),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      height: 1.45,
                      color: FalcimColors.text,
                    ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ---- Oynatıcı kontrolleri ----
          StreamBuilder<PlayerState>(
            stream: _player.playerStateStream,
            builder: (context, snap) {
              final playing = snap.data?.playing ?? false;
              final completed =
                  snap.data?.processingState == ProcessingState.completed;
              return Column(
                children: [
                  Row(
                    children: [
                      Text(_fmt(_position),
                          style: Theme.of(context).textTheme.bodySmall),
                      Expanded(
                        child: Slider(
                          value: _position.inMilliseconds
                              .clamp(0, _duration.inMilliseconds)
                              .toDouble(),
                          max: _duration.inMilliseconds.toDouble().clamp(1, double.infinity),
                          activeColor: FalcimColors.gold,
                          inactiveColor: FalcimColors.surfaceHigh,
                          onChanged: (v) => _player
                              .seek(Duration(milliseconds: v.round())),
                        ),
                      ),
                      Text(_fmt(_duration),
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                  GestureDetector(
                    onTap: () {
                      if (completed) {
                        _player.seek(Duration.zero);
                        _player.play();
                      } else {
                        playing ? _player.pause() : _player.play();
                      }
                    },
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: FalcimColors.gold,
                      ),
                      child: Icon(
                        completed
                            ? Icons.replay
                            : playing
                                ? Icons.pause
                                : Icons.play_arrow,
                        size: 40,
                        color: const Color(0xFF241A05),
                      ),
                    ),
                  ).animate(target: playing ? 1 : 0).scale(
                        begin: const Offset(1, 1),
                        end: const Offset(1.05, 1.05),
                        duration: 600.ms,
                      ),
                ],
              );
            },
          ),
        ] else ...[
          // Standart fal (metin) ya da premium'da ses üretilemediyse: metinle sun
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (fortune.isPremium)
                    Text('🔇 Falcının sesi bugün kısık — falını okuyarak dinle:',
                        style: Theme.of(context).textTheme.bodySmall),
                  if (fortune.isPremium) const SizedBox(height: 12),
                  Text(fortune.ttsMetni ?? '',
                      style: Theme.of(context)
                          .textTheme
                          .bodyLarge
                          ?.copyWith(height: 1.6)),
                ],
              ),
            ),
          ),
          if (!fortune.isPremium) ...[
            const SizedBox(height: 16),
            _PremiumUpsell(falciId: fortune.falciId),
          ],
        ],

        const SizedBox(height: 20),

        // ---- Soru sor ----
        OutlinedButton.icon(
          onPressed: () {
            _player.pause();
            QuestionSheet.show(context, fortune);
          },
          icon: const Icon(Icons.mic, size: 20),
          label: const Text('Falcına Soru Sor'),
        ),

        const SizedBox(height: 28),

        // ---- Bölümler ----
        if (fortune.bolumler != null) ...[
          Text('Falının Özeti',
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          _SectionCard(emoji: '🌙', title: 'Genel Görünüm', text: fortune.bolumler!.genel),
          _SectionCard(emoji: '❤️', title: 'Aşk', text: fortune.bolumler!.ask),
          _SectionCard(emoji: '💼', title: 'Kariyer & Para', text: fortune.bolumler!.kariyerPara),
          _SectionCard(emoji: '✨', title: 'Yakın Gelecek', text: fortune.bolumler!.yakinGelecek),
        ],

        // ---- Semboller ----
        if (fortune.symbols.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text('Fincanında Görünenler',
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: fortune.symbols
                .map((s) => Tooltip(
                      message: '${s.konum} — ${s.anlam}',
                      triggerMode: TooltipTriggerMode.tap,
                      child: Chip(
                        label: Text(s.sembol),
                        backgroundColor: FalcimColors.surfaceHigh,
                        side: const BorderSide(color: FalcimColors.goldDim),
                      ),
                    ))
                .toList(),
          ),
        ],

        const SizedBox(height: 24),
        const EntertainmentDisclaimer(),
      ],
    );
  }
}

/// Sesli falda falcının "konuştuğu" büyük avatar sahnesi:
/// ses çalarken avatardan yayılan sonar halkaları + hafif nefes ölçeği.
class _SpeakingStage extends StatelessWidget {
  const _SpeakingStage({
    required this.falci,
    required this.pulse,
    required this.speaking,
    required this.wasFree,
  });

  final Falci falci;
  final AnimationController pulse;
  final bool speaking;
  final bool wasFree;

  @override
  Widget build(BuildContext context) {
    const stage = 208.0;
    const avatar = 128.0;
    final aura = falci.id == 'zuhal'
        ? const Color(0xFF9B7BD6)
        : const Color(0xFFE0A85B);
    return Column(
      children: [
        SizedBox(
          width: stage,
          height: stage,
          child: AnimatedBuilder(
            animation: pulse,
            builder: (context, child) {
              final t = pulse.value;
              final breathe =
                  speaking ? 1 + 0.025 * math.sin(t * 2 * math.pi) : 1.0;
              return CustomPaint(
                painter: _SoundRingsPainter(
                  progress: t,
                  active: speaking,
                  color: aura,
                  avatarRadius: avatar / 2,
                ),
                child: Center(
                  child: Transform.scale(scale: breathe, child: child),
                ),
              );
            },
            child: FalciAvatar(falci: falci, size: avatar),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(falci.name,
                  style: Theme.of(context).textTheme.headlineSmall,
                  overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(width: 8),
            _SpeakingBadge(speaking: speaking),
          ],
        ),
        const SizedBox(height: 2),
        Text(falci.title,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: FalcimColors.textDim)),
        if (wasFree) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: FalcimColors.surfaceHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text('Günün falı 🎁',
                style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ],
    );
  }
}

/// "Sesli / konuşuyor" rozeti.
class _SpeakingBadge extends StatelessWidget {
  const _SpeakingBadge({required this.speaking});

  final bool speaking;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: FalcimColors.gold.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: FalcimColors.goldDim),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(speaking ? Icons.graphic_eq : Icons.volume_up,
              size: 12, color: FalcimColors.gold),
          const SizedBox(width: 4),
          Text(speaking ? 'konuşuyor' : 'sesli',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: FalcimColors.gold)),
        ],
      ),
    );
  }
}

/// Metin falında (ses yok) küçük başlık satırı.
class _HeaderRow extends StatelessWidget {
  const _HeaderRow({required this.falci, required this.wasFree});

  final Falci falci;
  final bool wasFree;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        FalciAvatar(falci: falci, size: 52, glow: false),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(falci.name, style: Theme.of(context).textTheme.titleLarge),
            Text(falci.title, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        const Spacer(),
        if (wasFree)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: FalcimColors.surfaceHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text('Günün falı 🎁',
                style: Theme.of(context).textTheme.bodySmall),
          ),
      ],
    );
  }
}

/// Avatardan dışa yayılan, ses çalarken canlanan sonar halkaları.
class _SoundRingsPainter extends CustomPainter {
  _SoundRingsPainter({
    required this.progress,
    required this.active,
    required this.color,
    required this.avatarRadius,
  });

  final double progress; // 0..1 döngü
  final bool active;
  final Color color;
  final double avatarRadius;

  @override
  void paint(Canvas canvas, Size size) {
    if (!active) return;
    final center = size.center(Offset.zero);
    final maxR = size.width / 2;
    const rings = 3;
    for (var i = 0; i < rings; i++) {
      final t = (progress + i / rings) % 1.0;
      final r = avatarRadius + (maxR - avatarRadius) * t;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = color.withValues(alpha: (1 - t) * 0.45);
      canvas.drawCircle(center, r, paint);
    }
  }

  @override
  bool shouldRepaint(_SoundRingsPainter old) =>
      old.progress != progress ||
      old.active != active ||
      old.color != color;
}

/// Standart fal sonunda premium'a yönlendiren kart.
class _PremiumUpsell extends StatelessWidget {
  const _PremiumUpsell({required this.falciId});

  final String falciId;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2A2140), Color(0xFF1A1D31)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: FalcimColors.goldDim),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('🔮', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 8),
              Text('Premium fal', style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Falcın bu falı sesiyle anlatsın, üç soru sorabilesin — dilersen '
            'krediyle daha da uzat. Sesli deneyim Premium falda.',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: FalcimColors.textDim),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () =>
                context.pushReplacement('/capture?falci=$falciId'),
            child: const Text('Premium Fal Baktır · 1 kredi'),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.emoji, required this.title, required this.text});

  final String emoji;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(emoji, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                Text(title, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 8),
            Text(text,
                style:
                    Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.55)),
          ],
        ),
      ),
    );
  }
}
