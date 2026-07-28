import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n.dart';
import '../../core/locale_provider.dart';
import '../../core/providers.dart';
import '../../core/repositories.dart';
import '../../core/theme.dart';
import '../../shared/widgets.dart';
import '../auth/auth_service.dart';
import '../paywall/purchase_service.dart';

/// Bağlı sağlayıcıların okunur adı. Apple "gizle" seçeneğiyle e-posta
/// paylaşmadan bağlanabildiği için e-posta boş kalabilir — o durumda hesabın
/// neyle korunduğunu yine de göstermek gerekir.
String? _providerLabel(AppLocalizations l10n, Set<String> providers) {
  final names = [
    if (providers.contains('apple')) l10n.acctProviderApple,
    if (providers.contains('google')) l10n.acctProviderGoogle,
    if (providers.contains('email')) l10n.acctProviderEmail,
  ];
  return names.isEmpty ? null : names.join(' · ');
}

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _deleting = false;

  Future<void> _editName() async {
    final l10n = context.l10n;
    final profile = ref.read(profileProvider).value;
    final controller = TextEditingController(text: profile?.displayName ?? '');
    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.profEditName),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          keyboardType: TextInputType.name,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.name],
          onSubmitted: (v) => Navigator.pop(context, v.trim()),
        ),
        actionsOverflowButtonSpacing: 8,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(l10n.commonSave),
          ),
        ],
      ),
    );
    if (newName != null && newName.length >= 2) {
      final profile = ref.read(profileProvider).value;
      await ref
          .read(profileRepositoryProvider)
          .saveOnboarding(
            displayName: newName,
            birthDate: profile?.birthDate,
            relationshipStatus: profile?.relationshipStatus,
            focusTopics: profile?.focusTopics ?? [],
          );
    }
  }

  Future<void> _deleteAccount() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.profDeleteTitle),
        content: Text(l10n.profDeleteBody),
        actionsOverflowButtonSpacing: 8,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: dangerDialogButtonStyle(),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.profDeleteConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deleting = true);
    try {
      final client = ref.read(supabaseProvider);
      await client.functions.invoke('delete-account');
      // RevenueCat ve sağlayıcı oturumları da bırakılmalı: aksi hâlde aynı
      // cihazdaki bir sonraki kullanıcı silinen hesabın kimliğini devralır.
      await ref.read(purchaseServiceProvider).logOut();
      await ref.read(authServiceProvider).forgetProviderSessions();
      await client.auth.signOut();
      if (mounted) context.go('/');
    } catch (_) {
      if (mounted) {
        setState(() => _deleting = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.profDeleteError)));
      }
    }
  }

  /// Yalnızca KORUNMUŞ hesap için sunulur. Anonim oturumdan çıkmak geri dönüşü
  /// olmayan veri kaybıdır — o yüzden anonimken bu düğme hiç görünmez.
  Future<void> _signOut() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.acctSignOutTitle),
        content: Text(l10n.acctSignOutBody),
        actionsOverflowButtonSpacing: 8,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.acctSignOut),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final client = ref.read(supabaseProvider);
    await ref.read(purchaseServiceProvider).logOut();
    await ref.read(authServiceProvider).forgetProviderSessions();
    await client.auth.signOut();
    // Splash'e gitmek anında YENİ bir anonim hesap açardı: çıkış yapan
    // kullanıcı kendini yabancı bir onboarding'de bulurdu. Doğru karşılama
    // giriş ekranıdır; oradan geri dönerse splash yine devreye girer.
    if (mounted) context.go('/account?mode=signin');
  }

  void _showLegalText(String title, String body) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actionsOverflowButtonSpacing: 8,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.commonClose),
          ),
        ],
      ),
    );
  }

  Future<void> _chooseLanguage() async {
    final l10n = context.l10n;
    final current = ref.read(localeProvider);
    final selected = await showDialog<Locale>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.profChooseLanguage),
        children: [
          for (final loc in supportedAppLocales)
            ListTile(
              title: Text(
                loc.languageCode == 'tr' ? l10n.langTurkish : l10n.langEnglish,
              ),
              trailing: current.languageCode == loc.languageCode
                  ? const Icon(Icons.check, color: FalcimColors.gold)
                  : null,
              onTap: () => Navigator.pop(context, loc),
            ),
        ],
      ),
    );
    if (selected != null) {
      await ref.read(localeProvider.notifier).setLocale(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).value;
    final l10n = context.l10n;
    final isAnonymous = ref.watch(isAnonymousProvider);
    final identity = ref.watch(linkedIdentityProvider);
    final langName = ref.watch(localeProvider).languageCode == 'tr'
        ? l10n.langTurkish
        : l10n.langEnglish;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.profTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 32,
                  backgroundColor: FalcimColors.surfaceHigh,
                  child: ExcludeSemantics(
                    child: Text('🧿', style: TextStyle(fontSize: 28)),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile?.displayName ?? '—',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Text(
                        l10n.profCredits(profile?.credits ?? 0),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: FalcimColors.gold,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _editName,
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: l10n.profEditName,
                ),
              ],
            ),
            const SizedBox(height: 28),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.history,
                      color: FalcimColors.gold,
                    ),
                    title: Text(l10n.profHistory),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/history'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(
                      Icons.add_card_outlined,
                      color: FalcimColors.gold,
                    ),
                    title: Text(l10n.creditsGet),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/paywall'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Hesap durumu: anonim oturum yalnızca bu cihazda yaşar, o yüzden
            // korunmamış hesap burada kalıcı ve görünür bir davet olarak durur.
            //
            // Vurgu KIRMIZIYLA değil altın çerçeveyle veriliyor: kırmızı bu
            // ekranda "Hesabımı Sil"in yıkıcı eylem rengi. Aynı rengi bir
            // ÖNERİ için de kullanmak iki anlamı birbirine karıştırırdı.
            Card(
              shape: isAnonymous
                  ? RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: FalcimColors.gold.withValues(alpha: 0.45),
                      ),
                    )
                  : null,
              child: ListTile(
                leading: Icon(
                  isAnonymous ? Icons.lock_open_outlined : Icons.verified_user,
                  color: FalcimColors.gold,
                ),
                title: Text(
                  isAnonymous
                      ? l10n.acctCardProtectTitle
                      : l10n.acctCardProtectedTitle,
                ),
                subtitle: Text(
                  isAnonymous
                      ? l10n.acctCardProtectSub
                      : (identity.email ??
                            _providerLabel(l10n, identity.providers) ??
                            l10n.acctCardProtectedSub),
                ),
                // Korunmuş hesap da tıklanabilir: kullanıcı ikinci bir yöntem
                // ekleyebilmeli (birini kaybederse hesabı kilitlenmesin) ve
                // e-posta adresini değiştirebilmeli.
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(
                  isAnonymous ? '/account' : '/account?mode=manage',
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(Icons.language, color: FalcimColors.gold),
                title: Text(l10n.profLanguage),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      langName,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: FalcimColors.textDim,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right),
                  ],
                ),
                onTap: _chooseLanguage,
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.shield_outlined,
                      color: FalcimColors.textDim,
                    ),
                    title: Text(l10n.profPrivacy),
                    onTap: () =>
                        _showLegalText(l10n.profPrivacy, l10n.profPrivacyBody),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(
                      Icons.info_outline,
                      color: FalcimColors.textDim,
                    ),
                    title: Text(l10n.profEntertainment),
                    onTap: () => _showLegalText(
                      l10n.profEntertainment,
                      l10n.profEntertainmentBody,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            if (!isAnonymous) ...[
              OutlinedButton(
                onPressed: _deleting ? null : _signOut,
                child: Text(l10n.acctSignOut),
              ),
              const SizedBox(height: 12),
            ],
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: FalcimColors.danger,
                side: const BorderSide(color: FalcimColors.danger),
              ),
              onPressed: _deleting ? null : _deleteAccount,
              child: _deleting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.profDeleteAccount),
            ),
            const EntertainmentDisclaimer(),
          ],
        ),
      ),
    );
  }
}
