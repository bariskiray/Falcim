import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../core/repositories.dart';
import '../../core/theme.dart';
import '../../shared/widgets.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _deleting = false;

  Future<void> _editName() async {
    final profile = ref.read(profileProvider).value;
    final controller = TextEditingController(text: profile?.displayName ?? '');
    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Adını değiştir'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    if (newName != null && newName.length >= 2) {
      final profile = ref.read(profileProvider).value;
      await ref.read(profileRepositoryProvider).saveOnboarding(
            displayName: newName,
            birthDate: profile?.birthDate,
            relationshipStatus: profile?.relationshipStatus,
            focusTopics: profile?.focusTopics ?? [],
          );
    }
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hesabını silmek istiyor musun?'),
        content: const Text(
          'Tüm falların, fotoğrafların ve kredilerin KALICI olarak silinir. '
          'Bu işlem geri alınamaz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: FalcimColors.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Evet, sil'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deleting = true);
    try {
      final client = ref.read(supabaseProvider);
      await client.functions.invoke('delete-account');
      await client.auth.signOut();
      if (mounted) context.go('/');
    } catch (_) {
      if (mounted) {
        setState(() => _deleting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Silinemedi, tekrar dene.')),
        );
      }
    }
  }

  void _showLegalText(String title, String body) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 32,
                  backgroundColor: FalcimColors.surfaceHigh,
                  child: Text('🧿', style: TextStyle(fontSize: 28)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(profile?.displayName ?? '—',
                          style: Theme.of(context).textTheme.headlineSmall),
                      Text('Kredi: ${profile?.credits ?? 0}',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: FalcimColors.gold)),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _editName,
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            ),
            const SizedBox(height: 28),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.history,
                        color: FalcimColors.gold),
                    title: const Text('Geçmiş Falların'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/history'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.add_card_outlined,
                        color: FalcimColors.gold),
                    title: const Text('Kredi Al'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/paywall'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.shield_outlined,
                        color: FalcimColors.textDim),
                    title: const Text('Gizlilik ve KVKK'),
                    onTap: () => _showLegalText(
                      'Gizlilik ve KVKK',
                      'Fincan fotoğrafların yalnızca falını üretmek için işlenir '
                      've 30 gün içinde sistemlerimizden silinir. Profil bilgilerin '
                      '(isim, doğum tarihi, ilişki durumu) falını kişiselleştirmek '
                      'için kullanılır; üçüncü taraflarla pazarlama amacıyla '
                      'paylaşılmaz. Fal üretimi için fotoğraf ve profil bağlamı '
                      'yapay zekâ servis sağlayıcılarımıza iletilir. Hesabını '
                      'sildiğinde tüm verilerin kalıcı olarak silinir.\n\n'
                      'Yayın öncesi tam metin eklenecektir.',
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.info_outline,
                        color: FalcimColors.textDim),
                    title: const Text('Eğlence Amaçlıdır'),
                    onTap: () => _showLegalText(
                      'Eğlence Amaçlıdır',
                      'Falcım\'daki tüm fallar yapay zekâ tarafından eğlence '
                      'amacıyla üretilir. İçerikler sağlık, hukuk, finans ya da '
                      'başka herhangi bir konuda profesyonel tavsiye değildir '
                      've gerçek yaşam kararlarına dayanak oluşturmaz.',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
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
                  : const Text('Hesabımı Sil'),
            ),
            const EntertainmentDisclaimer(),
          ],
        ),
      ),
    );
  }
}
