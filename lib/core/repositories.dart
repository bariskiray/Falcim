import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'locale_provider.dart';
import 'models/falci.dart';
import 'models/fortune.dart';
import 'providers.dart';
import 'tarot_deck.dart';

final falcilarProvider = FutureProvider<List<Falci>>((ref) async {
  final langCode = ref.watch(localeProvider).languageCode;
  final rows = await ref
      .watch(supabaseProvider)
      .from('falcilar')
      .select(
        'id, name, name_en, title, title_en, is_premium, sort, avatar_asset',
      )
      .order('sort');
  return rows.map((r) => Falci.fromJson(r, langCode: langCode)).toList();
});

final fortuneRepositoryProvider = Provider<FortuneRepository>(
  (ref) => FortuneRepository(ref),
);

class FortuneRepository {
  FortuneRepository(this._ref);
  final Ref _ref;

  SupabaseClient get _client => _ref.read(supabaseProvider);
  String get _uid => _client.auth.currentUser!.id;

  /// Fotoğrafları yükler, fal kaydını açar ve üretimi tetikler.
  /// Fonksiyon çağrısı beklenmez; ekran satırı Realtime ile izler.
  Future<String> createFortune({
    required String falciId,
    required List<XFile> photos,
    required bool premium,
  }) async {
    final paths = <String>[];
    for (final (i, photo) in photos.indexed) {
      final ext = photo.path.split('.').last.toLowerCase();
      final safeExt = ['jpg', 'jpeg', 'png', 'webp', 'heic'].contains(ext)
          ? ext
          : 'jpg';
      final path = '$_uid/${DateTime.now().millisecondsSinceEpoch}_$i.$safeExt';
      await _client.storage
          .from('fincan-photos')
          .uploadBinary(
            path,
            await photo.readAsBytes(),
            fileOptions: FileOptions(
              contentType: safeExt == 'png' ? 'image/png' : 'image/jpeg',
            ),
          );
      paths.add(path);
    }

    final row = await _client
        .from('fortunes')
        .insert({
          'user_id': _uid,
          'falci_id': falciId,
          'photo_paths': paths,
          'is_premium': premium,
          // Fal içeriğinin ve sesinin dili oluşturulurken sabitlenir.
          'locale': _ref.read(localeProvider).languageCode,
        })
        .select('id')
        .single();
    final fortuneId = row['id'] as String;

    // Üretimi arka planda tetikle — sonuç Realtime üzerinden gelir
    unawaited(
      _client.functions
          .invoke('read-fortune', body: {'fortune_id': fortuneId})
          .catchError((Object e) {
            debugPrint('read-fortune invoke hatası: $e');
            return FunctionResponse(status: 500, data: null);
          }),
    );

    return fortuneId;
  }

  /// Tarot açılımı kaydı açar ve yorumu tetikler. Kartlar istemcide çekilir
  /// (rastgelelik ritüeli); backend yalnız yorumlar. Sonuç Realtime ile gelir.
  Future<String> createTarotReading({
    required String falciId,
    required TarotSpread spread,
    required List<DrawnCard> cards,
    String? intention,
    required bool premium,
  }) async {
    final trimmed = intention?.trim();
    final row = await _client
        .from('fortunes')
        .insert({
          'user_id': _uid,
          'falci_id': falciId,
          'kind': 'tarot',
          'spread': spread.id,
          'cards': cards.map((c) => c.toJson()).toList(),
          'intention': (trimmed != null && trimmed.isNotEmpty) ? trimmed : null,
          'is_premium': premium,
          // Fal içeriğinin ve sesinin dili oluşturulurken sabitlenir.
          'locale': _ref.read(localeProvider).languageCode,
        })
        .select('id')
        .single();
    final fortuneId = row['id'] as String;

    unawaited(
      _client.functions
          .invoke('read-tarot', body: {'fortune_id': fortuneId})
          .catchError((Object e) {
            debugPrint('read-tarot invoke hatası: $e');
            return FunctionResponse(status: 500, data: null);
          }),
    );

    return fortuneId;
  }

  /// Fal satırını canlı izler (durum geçişleri: pending → ... → ready).
  Stream<Fortune?> watchFortune(String id) {
    return _client
        .from('fortunes')
        .stream(primaryKey: ['id'])
        .eq('id', id)
        .map((rows) => rows.isEmpty ? null : Fortune.fromJson(rows.first));
  }

  Future<List<Fortune>> myFortunes({int limit = 30}) async {
    final rows = await _client
        .from('fortunes')
        .select()
        .eq('user_id', _uid)
        .order('created_at', ascending: false)
        .limit(limit);
    return rows.map(Fortune.fromJson).toList();
  }

  Future<String> signedAudioUrl(String path) async {
    return _client.storage.from('fal-audio').createSignedUrl(path, 3600);
  }

  Future<List<FortuneMessage>> messages(String fortuneId) async {
    final rows = await _client
        .from('fortune_messages')
        .select()
        .eq('fortune_id', fortuneId)
        .order('created_at');
    return rows.map(FortuneMessage.fromJson).toList();
  }

  /// Soru ses kaydını yükler ve falcının sesli cevabını alır.
  Future<AskAnswer> askQuestion({
    required String fortuneId,
    required Uint8List audioBytes,
  }) async {
    final path =
        '$_uid/$fortuneId/q_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _client.storage
        .from('fal-audio')
        .uploadBinary(
          path,
          audioBytes,
          fileOptions: const FileOptions(contentType: 'audio/mp4'),
        );

    final res = await _client.functions.invoke(
      'ask-question',
      body: {'fortune_id': fortuneId, 'audio_path': path},
    );
    final data = res.data as Map<String, dynamic>;
    if (data['error'] != null) {
      throw AskQuestionException(data['error'] as String);
    }
    // Cevap sesini istemci kendi oturumuyla imzalar (fal sesiyle tutarlı)
    final answerPath = data['answer_audio_path'] as String?;
    return AskAnswer(
      questionText: data['question_text'] as String,
      answerText: data['answer_text'] as String,
      answerAudioUrl: answerPath != null
          ? await signedAudioUrl(answerPath)
          : null,
      questionsUsed: (data['questions_used'] as num).toInt(),
      freeQuestions: (data['free_questions'] as num).toInt(),
    );
  }
}

class AskAnswer {
  const AskAnswer({
    required this.questionText,
    required this.answerText,
    required this.answerAudioUrl,
    required this.questionsUsed,
    required this.freeQuestions,
  });

  final String questionText;
  final String answerText;
  final String? answerAudioUrl;
  final int questionsUsed;
  final int freeQuestions;
}

class AskQuestionException implements Exception {
  AskQuestionException(this.code);
  final String code;
}

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref),
);

class ProfileRepository {
  ProfileRepository(this._ref);
  final Ref _ref;

  Future<void> saveOnboarding({
    required String displayName,
    DateTime? birthDate,
    String? relationshipStatus,
    required List<String> focusTopics,
  }) async {
    final client = _ref.read(supabaseProvider);
    await client
        .from('profiles')
        .update({
          'display_name': displayName,
          'birth_date': birthDate?.toIso8601String().split('T').first,
          'relationship_status': relationshipStatus,
          'focus_topics': focusTopics,
        })
        .eq('id', client.auth.currentUser!.id);
  }
}
