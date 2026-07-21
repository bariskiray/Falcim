import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/profile.dart';

final supabaseProvider =
    Provider<SupabaseClient>((ref) => Supabase.instance.client);

/// Oturum değişikliklerini yayınlar (anonim giriş dahil).
final authStateProvider = StreamProvider<AuthState>(
  (ref) => ref.watch(supabaseProvider).auth.onAuthStateChange,
);

final currentUserProvider = Provider<User?>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(supabaseProvider).auth.currentUser;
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
