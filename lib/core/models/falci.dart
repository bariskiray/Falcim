class Falci {
  const Falci({
    required this.id,
    required this.name,
    required this.title,
    required this.isPremium,
    required this.sort,
    this.avatarAsset,
  });

  final String id;
  final String name;
  final String title;
  final bool isPremium;
  final int sort;

  /// Gerçek portre görseli (varsa). Bundle'da yoksa çizimli madalyona düşülür.
  final String? avatarAsset;

  /// [langCode] 'en' ise İngilizce ad/başlık kolonları (varsa) tercih edilir;
  /// yoksa Türkçe varsayılana düşülür.
  factory Falci.fromJson(Map<String, dynamic> json, {String langCode = 'tr'}) {
    String pick(String baseKey, String enKey) {
      if (langCode == 'en') {
        final v = json[enKey] as String?;
        if (v != null && v.trim().isNotEmpty) return v;
      }
      return json[baseKey] as String;
    }

    return Falci(
      id: json['id'] as String,
      name: pick('name', 'name_en'),
      title: pick('title', 'title_en'),
      isPremium: json['is_premium'] as bool? ?? false,
      sort: (json['sort'] as num?)?.toInt() ?? 0,
      avatarAsset: (json['avatar_asset'] as String?)?.trim().isEmpty ?? true
          ? null
          : json['avatar_asset'] as String,
    );
  }

  /// Portre gelene dek çizimli madalyonun odak simgesi.
  String get emoji => switch (id) {
    'esma' => '👵',
    'zuhal' => '🌙',
    _ => '☕',
  };
}
