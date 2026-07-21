enum FortuneStatus { pending, processing, ready, rejected, failed }

class FalSymbol {
  const FalSymbol({required this.sembol, required this.konum, required this.anlam});
  final String sembol;
  final String konum;
  final String anlam;

  factory FalSymbol.fromJson(Map<String, dynamic> json) => FalSymbol(
        sembol: json['sembol'] as String? ?? '',
        konum: json['konum'] as String? ?? '',
        anlam: json['anlam'] as String? ?? '',
      );
}

class FalBolumler {
  const FalBolumler({
    required this.genel,
    required this.ask,
    required this.kariyerPara,
    required this.yakinGelecek,
  });
  final String genel;
  final String ask;
  final String kariyerPara;
  final String yakinGelecek;

  factory FalBolumler.fromJson(Map<String, dynamic> json) => FalBolumler(
        genel: json['genel'] as String? ?? '',
        ask: json['ask'] as String? ?? '',
        kariyerPara: json['kariyer_para'] as String? ?? '',
        yakinGelecek: json['yakin_gelecek'] as String? ?? '',
      );
}

/// Altyazı senkronu için cümle zamanlaması (saniye).
class SentenceTiming {
  const SentenceTiming({required this.start, required this.end, required this.text});
  final double start;
  final double end;
  final String text;

  factory SentenceTiming.fromJson(Map<String, dynamic> json) => SentenceTiming(
        start: (json['start'] as num?)?.toDouble() ?? 0,
        end: (json['end'] as num?)?.toDouble() ?? 0,
        text: json['text'] as String? ?? '',
      );
}

class Fortune {
  const Fortune({
    required this.id,
    required this.falciId,
    required this.status,
    required this.questionsUsed,
    required this.wasFree,
    required this.isPremium,
    required this.createdAt,
    this.symbols = const [],
    this.bolumler,
    this.ttsMetni,
    this.audioPath,
    this.audioDurationSec,
    this.sentences = const [],
    this.errorReason,
  });

  final String id;
  final String falciId;
  final FortuneStatus status;
  final int questionsUsed;
  final bool wasFree;
  final bool isPremium;
  final DateTime createdAt;
  final List<FalSymbol> symbols;
  final FalBolumler? bolumler;
  final String? ttsMetni;
  final String? audioPath;
  final int? audioDurationSec;
  final List<SentenceTiming> sentences;
  final String? errorReason;

  factory Fortune.fromJson(Map<String, dynamic> json) {
    final falJson = json['fal_json'] as Map<String, dynamic>?;
    return Fortune(
      id: json['id'] as String,
      falciId: json['falci_id'] as String,
      status: FortuneStatus.values.firstWhere(
        (s) => s.name == json['status'],
        orElse: () => FortuneStatus.failed,
      ),
      questionsUsed: (json['questions_used'] as num?)?.toInt() ?? 0,
      wasFree: json['was_free'] as bool? ?? false,
      isPremium: json['is_premium'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
      symbols: (falJson?['semboller'] as List?)
              ?.map((e) => FalSymbol.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      bolumler: falJson?['bolumler'] != null
          ? FalBolumler.fromJson(falJson!['bolumler'] as Map<String, dynamic>)
          : null,
      ttsMetni: falJson?['tts_metni'] as String?,
      audioPath: json['audio_path'] as String?,
      audioDurationSec: (json['audio_duration_sec'] as num?)?.toInt(),
      sentences: (json['char_timestamps'] as List?)
              ?.map((e) => SentenceTiming.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      errorReason: json['error_reason'] as String?,
    );
  }
}

class FortuneMessage {
  const FortuneMessage({
    required this.id,
    required this.role,
    required this.text,
    this.audioPath,
    required this.createdAt,
  });

  final String id;
  final String role; // 'user' | 'falci'
  final String text;
  final String? audioPath;
  final DateTime createdAt;

  bool get isFalci => role == 'falci';

  factory FortuneMessage.fromJson(Map<String, dynamic> json) => FortuneMessage(
        id: json['id'] as String,
        role: json['role'] as String,
        text: json['text'] as String? ?? '',
        audioPath: json['audio_path'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}
