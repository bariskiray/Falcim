import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/l10n.dart';
import '../../core/repositories.dart';
import '../../core/theme.dart';
import '../../shared/widgets.dart';
import '../auth/auth_service.dart';
import 'birth_date_sheet.dart';

// Değerler DB'ye/backend'e sabit kod olarak gider; etiketleri dile göre üretilir.
const _relationshipCodes = ['bekar', 'iliskide', 'evli', 'karisik'];
const _topicCodes = [
  'ask',
  'kariyer',
  'para',
  'saglikli_yasam',
  'yolculuk',
  'aile',
];

String _relationshipLabel(AppLocalizations l10n, String code) => switch (code) {
  'bekar' => l10n.onbRelSingle,
  'iliskide' => l10n.onbRelRelationship,
  'evli' => l10n.onbRelMarried,
  _ => l10n.onbRelComplicated,
};

String _topicLabel(AppLocalizations l10n, String code) => switch (code) {
  'ask' => l10n.topicLove,
  'kariyer' => l10n.topicCareer,
  'para' => l10n.topicMoney,
  'saglikli_yasam' => l10n.topicWellbeing,
  'yolculuk' => l10n.topicTravel,
  _ => l10n.topicFamily,
};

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

  /// Hesap ekranına götürür ve dönüşte adı ön doldurur.
  ///
  /// Kullanıcı Apple ile bağlandıysa ve o kimliğin hesabı yoksa hesap bu
  /// cihazda kaydedilir ve buraya geri döner. Apple adı YALNIZCA o ilk
  /// yetkilendirmede verilir; burada kullanılmazsa bir daha elde edilemez.
  Future<void> _openSignIn() async {
    await context.push('/account');
    if (!mounted) return;
    final suggested = ref.read(authServiceProvider).suggestedFullName;
    if (suggested == null || _nameController.text.trim().isNotEmpty) return;
    setState(() => _nameController.text = suggested);
  }

  /// Bir adım geri. Hem üstteki ok hem Android sistem geri tuşu buraya gelir.
  Future<void> _back() async {
    if (_page == 0 || _saving) return;
    FocusScope.of(context).unfocus();
    await _pageController.previousPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _next() async {
    final l10n = context.l10n;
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
      await ref
          .read(profileRepositoryProvider)
          .saveOnboarding(
            displayName: _nameController.text.trim(),
            birthDate: _birthDate,
            relationshipStatus: _relationship,
            focusTopics: _topics.toList(),
          );
      if (mounted) context.go('/home');
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.onbSaveError)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Onboarding yığındaki TEK rotadır (splash `go` ile gelir): Android geri
    // tuşu adım geriletmek yerine uygulamadan çıkarırdı, girilenler de
    // uçardı. iOS'ta kenar hareketini öldürme riski yok — geri alınacak rota
    // zaten olmadığı için o hareket hiç doğmuyor.
    return PopScope(
      canPop: _page == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              // Geri okunun kendi satırı var: çubuklar her adımda aynı
              // genişlikte ve sayfa içeriğiyle hizalı kalıyor, ok belirip
              // kaybolurken hiçbir şey kaymıyor.
              Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: 56,
                  height: 44,
                  child: _page > 0
                      ? IconButton(
                          icon: const Icon(Icons.arrow_back),
                          color: FalcimColors.gold,
                          tooltip: context.l10n.commonBack,
                          onPressed: _saving ? null : _back,
                        )
                      : null,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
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
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: FilledButton(
                  onPressed: _canContinue ? _next : null,
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          _page < 2
                              ? context.l10n.onbContinue
                              : context.l10n.onbCupReady,
                        ),
                ),
              ),
              // Yeni cihaza geçen kullanıcının hesabına dönebileceği TEK yer
              // burasıdır — onboarding'i tamamlamadan profil ekranına ulaşamaz.
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextButton(
                  onPressed: _saving ? null : _openSignIn,
                  child: Text(context.l10n.acctHaveAccount),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNamePage() {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    return _OnboardingPage(
      emoji: '☕',
      image: 'assets/images/onb_welcome.webp',
      title: l10n.onbWelcomeTitle,
      subtitle: l10n.onbWelcomeSubtitle,
      child: Column(
        children: [
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            keyboardType: TextInputType.name,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.name],
            decoration: InputDecoration(hintText: l10n.onbNameHint),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) {
              if (_canContinue) _next();
            },
          ),
          const SizedBox(height: 16),
          _PickerTile(
            label: _birthDate == null
                ? l10n.onbBirthdayOptional
                : DateFormat('d MMMM y', localeCode).format(_birthDate!),
            icon: Icons.cake_outlined,
            selected: _birthDate != null,
            onTap: () async {
              final result = await BirthDateSheet.show(
                context,
                initial: _birthDate,
              );
              if (result == null || !mounted) return;
              setState(() => _birthDate = result.date);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsPage() {
    final l10n = context.l10n;
    return _OnboardingPage(
      emoji: '💫',
      image: 'assets/images/onb_cosmos.webp',
      title: l10n.onbAboutTitle,
      subtitle: l10n.onbAboutSubtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.onbRelationshipLabel,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _relationshipCodes.map((code) {
              final selected = _relationship == code;
              return ChoiceChip(
                label: Text(_relationshipLabel(l10n, code)),
                selected: selected,
                onSelected: (_) =>
                    setState(() => _relationship = selected ? null : code),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          Text(
            l10n.onbTopicsLabel,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _topicCodes.map((code) {
              final selected = _topics.contains(code);
              return FilterChip(
                label: Text(_topicLabel(l10n, code)),
                selected: selected,
                onSelected: (_) => setState(() {
                  selected ? _topics.remove(code) : _topics.add(code);
                }),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildConsentPage() {
    final l10n = context.l10n;
    return _OnboardingPage(
      emoji: '🔮',
      image: 'assets/images/onb_crystal.webp',
      title: l10n.onbConsentTitle,
      subtitle: l10n.onbConsentSubtitle,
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
                    text: l10n.onbConsentInfo1,
                  ),
                  const SizedBox(height: 12),
                  _InfoRow(
                    icon: Icons.photo_camera_outlined,
                    text: l10n.onbConsentInfo2,
                  ),
                  const SizedBox(height: 12),
                  _InfoRow(
                    icon: Icons.card_giftcard,
                    text: l10n.onbConsentInfo3,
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
              l10n.onbConsentCheckbox,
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
    this.image,
  });

  final String emoji;
  final String title;
  final String subtitle;
  final Widget child;

  /// Emoji yerine gösterilecek AI üretimi hero görseli (opsiyonel, dekoratif).
  final String? image;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Üstteki geri oku satırı zaten nefes payı bırakıyor.
          const SizedBox(height: 4),
          if (image != null)
            HeroBanner(asset: image!, height: 156)
          else
            ExcludeSemantics(
              child: Text(emoji, style: const TextStyle(fontSize: 48)),
            ),
          const SizedBox(height: 18),
          Text(title, style: Theme.of(context).textTheme.displaySmall),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: FalcimColors.textDim),
          ),
          const SizedBox(height: 28),
          child,
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.label,
    required this.icon,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  /// Bir değer seçilmiş mi — seçilmemişken metin ipucu gibi soluk durur.
  final bool selected;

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
          // Seçiliyken de değilken de çerçeve var: yalnız rengi değişir,
          // yoksa yükseklik 1pt oynar.
          border: Border.all(
            color: selected
                ? FalcimColors.goldDim.withValues(alpha: 0.6)
                : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: FalcimColors.gold),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: selected ? FalcimColors.text : FalcimColors.textDim,
                ),
              ),
            ),
            const Icon(
              Icons.expand_more,
              size: 20,
              color: FalcimColors.textDim,
            ),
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
