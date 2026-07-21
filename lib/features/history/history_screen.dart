import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/models/fortune.dart';
import '../../core/repositories.dart';
import '../../core/theme.dart';

final _historyProvider = FutureProvider.autoDispose<List<Fortune>>(
  (ref) => ref.watch(fortuneRepositoryProvider).myFortunes(limit: 50),
);

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(_historyProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Geçmiş Falların')),
      body: SafeArea(
        child: history.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Text('Fallar yüklenemedi',
                style: Theme.of(context).textTheme.bodyLarge),
          ),
          data: (fortunes) => fortunes.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('☕', style: TextStyle(fontSize: 56)),
                      const SizedBox(height: 16),
                      Text('Henüz falın yok',
                          style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 8),
                      Text('İlk fincanını gönder, falcın seni bekliyor.',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: FalcimColors.textDim)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => ref.refresh(_historyProvider.future),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: fortunes.length,
                    itemBuilder: (context, i) {
                      final f = fortunes[i];
                      final (label, color) = switch (f.status) {
                        FortuneStatus.ready => (
                            '${f.symbols.take(3).map((s) => s.sembol).join(' · ')}',
                            FalcimColors.textDim
                          ),
                        FortuneStatus.pending ||
                        FortuneStatus.processing =>
                          ('Hazırlanıyor...', FalcimColors.gold),
                        FortuneStatus.rejected => (
                            'Fincan okunamadı',
                            FalcimColors.textDim
                          ),
                        FortuneStatus.failed => ('Hata', FalcimColors.danger),
                      };
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          onTap: () => context.push('/reading/${f.id}'),
                          leading: Text(
                            f.status == FortuneStatus.ready ? '🔮' : '☕',
                            style: const TextStyle(fontSize: 26),
                          ),
                          title: Text(
                            DateFormat('d MMMM y, HH:mm', 'tr')
                                .format(f.createdAt.toLocal()),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          subtitle: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: color),
                          ),
                          trailing: const Icon(Icons.chevron_right,
                              color: FalcimColors.textDim),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ),
    );
  }
}
