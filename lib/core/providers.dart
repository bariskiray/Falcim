import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/profile.dart';

final supabaseProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);

/// Oturum değişikliklerini yayınlar (anonim giriş dahil).
final authStateProvider = StreamProvider<AuthState>(
  (ref) => ref.watch(supabaseProvider).auth.onAuthStateChange,
);

final currentUserProvider = Provider<User?>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(supabaseProvider).auth.currentUser;
});

/// Hesap henüz kalıcı bir kimliğe bağlanmamış mı?
///
/// Anonim oturum yalnızca BU cihazda yaşar: uygulama silinirse ya da telefon
/// değişirse krediler ve fal geçmişi ulaşılamaz hâle gelir. Arayüz bu bayrağa
/// bakarak "Hesabını koru" davetini gösterir.
final isAnonymousProvider = Provider<bool>(
  (ref) => ref.watch(currentUserProvider)?.isAnonymous ?? true,
);

/// Hesaba bağlı kimlik özeti (e-posta ve sağlayıcılar) — profil ekranında.
final linkedIdentityProvider =
    Provider<({String? email, Set<String> providers})>((ref) {
      final user = ref.watch(currentUserProvider);
      final email = user?.email;
      return (
        email: (email != null && email.isNotEmpty) ? email : null,
        providers: user?.identities?.map((i) => i.provider).toSet() ?? const {},
      );
    });

/// Kullanıcının profili. Realtime akışı sayesinde kredi bakiyesi ve
/// onboarding durumu anlık güncellenir.
final profileProvider = StreamProvider<Profile?>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(null);
  final client = ref.watch(supabaseProvider);
  return client
      .from('profiles')
      .stream(primaryKey: ['id'])
      .eq('id', user.id)
      .map((rows) => rows.isEmpty ? null : Profile.fromJson(rows.first));
});
