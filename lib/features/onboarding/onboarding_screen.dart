import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/repositories.dart';
import '../../core/theme.dart';

const _relationshipOptions = [
  ('bekar', 'Bekârım'),
  ('iliskide', 'İlişkim var'),
  ('evli', 'Evliyim'),
  ('karisik', 'Karışık 💫'),
];

const _topicOptions = [
  ('ask', '❤️ Aşk'),
  ('kariyer', '💼 Kariyer'),
  ('para', '🪙 Para & Kısmet'),
  ('saglikli_yasam', '🌿 İyi Yaşam'),
  ('yolculuk', '✈️ Yolculuk'),
  ('aile', '🏠 Aile'),
];

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  final _nameController = TextEditingController();
  int _page = 0;
  DateTime? _birthDate;
  String? _relationship;
  final Set<String> _topics = {};
  bool _consentAccepted = false;
  bool _saving = false;

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  bool get _canContinue => switch (_page) {
        0 => _nameController.text.trim().length >= 2,
        1 => true, // ilişki/konular opsiyonel
        _ => _consentAccepted && !_saving,
      };

  Future<void> _next() async {
    if (_page < 2) {
      FocusScope.of(context).unfocus();
      await _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(profileRepositoryProvider).saveOnboarding(
            displayName: _nameController.text.trim(),
            birthDate: _birthDate,
            relationshipStatus: _relationship,
            focusTopics: _topics.toList(),
          );
      if (mounted) context.go('/home');
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kaydedilemedi, tekrar dene.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: List.generate(
                  3,
                  (i) => Expanded(
                    child: Container(
                      height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: i <= _page
                            ? FalcimColors.gold
                            : FalcimColors.surfaceHigh,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (p) => setState(() => _page = p),
                children: [
                  _buildNamePage(),
                  _buildDetailsPage(),
                  _buildConsentPage(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: FilledButton(
                onPressed: _canContinue ? _next : null,
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_page < 2 ? 'Devam Et' : 'Fincanım Hazır ☕'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNamePage() {
    return _OnboardingPage(
      emoji: '☕',
      title: 'Hoş geldin!',
      subtitle: 'Falcın sana adınla hitap etsin. Sana ne diyelim?',
      child: Column(
        children: [
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(hintText: 'Adın'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          _PickerTile(
            label: _birthDate == null
                ? 'Doğum tarihin (isteğe bağlı)'
                : DateFormat('d MMMM y', 'tr').format(_birthDate!),
            icon: Icons.cake_outlined,
            onTap: () async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                context: context,
                initialDate: DateTime(now.year - 25),
                firstDate: DateTime(now.year - 90),
                lastDate: DateTime(now.year - 13, now.month, now.day),
                locale: const Locale('tr'),
              );
              if (picked != null) setState(() => _birthDate = picked);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsPage() {
    return _OnboardingPage(
      emoji: '💫',
      title: 'Seni tanıyalım',
      subtitle: 'Falcın yorumunu sana göre yapsın. (İstersen boş bırak)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Gönül durumun', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _relationshipOptions.map((o) {
              final selected = _relationship == o.$1;
              return ChoiceChip(
                label: Text(o.$2),
                selected: selected,
                onSelected: (_) =>
                    setState(() => _relationship = selected ? null : o.$1),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          Text('Fincanında en çok neyi merak ediyorsun?',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _topicOptions.map((o) {
              final selected = _topics.contains(o.$1);
              return FilterChip(
                label: Text(o.$2),
                selected: selected,
                onSelected: (_) => setState(() {
                  selected ? _topics.remove(o.$1) : _topics.add(o.$1);
                }),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildConsentPage() {
    return _OnboardingPage(
      emoji: '🔮',
      title: 'Son bir şey',
      subtitle: 'Fincanını açmadan önce bilmen gerekenler:',
      child: Column(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _InfoRow(
                    icon: Icons.auto_awesome,
                    text:
                        'Falcım eğlence amaçlıdır. Fallar yapay zekâ tarafından '
                        'üretilir; sağlık, hukuk ya da yatırım tavsiyesi değildir.',
                  ),
                  SizedBox(height: 12),
                  _InfoRow(
                    icon: Icons.photo_camera_outlined,
                    text:
                        'Fincan fotoğrafların yalnızca falını üretmek için '
                        'kullanılır ve 30 gün içinde silinir.',
                  ),
                  SizedBox(height: 12),
                  _InfoRow(
                    icon: Icons.card_giftcard,
                    text: 'Hediye 1 kredin hazır — ilk falın bizden!',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          CheckboxListTile(
            value: _consentAccepted,
            onChanged: (v) => setState(() => _consentAccepted = v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Okudum, anladım. Fallar eğlence amaçlıdır ve kişisel verilerimin '
              'bu kapsamda işlenmesini kabul ediyorum.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String emoji;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          Text(emoji, style: const TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          Text(title, style: Theme.of(context).textTheme.displaySmall),
          const SizedBox(height: 8),
          Text(subtitle,
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(color: FalcimColors.textDim)),
          const SizedBox(height: 28),
          child,
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({required this.label, required this.icon, required this.onTap});

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: FalcimColors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: FalcimColors.gold),
            const SizedBox(width: 12),
            Text(label, style: Theme.of(context).textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: FalcimColors.gold),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    );
  }
}
