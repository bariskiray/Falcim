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

  factory Falci.fromJson(Map<String, dynamic> json) => Falci(
        id: json['id'] as String,
        name: json['name'] as String,
        title: json['title'] as String,
        isPremium: json['is_premium'] as bool? ?? false,
        sort: (json['sort'] as num?)?.toInt() ?? 0,
        avatarAsset: (json['avatar_asset'] as String?)?.trim().isEmpty ?? true
            ? null
            : json['avatar_asset'] as String,
      );

  /// Portre gelene dek çizimli madalyonun odak simgesi.
  String get emoji => switch (id) {
        'esma' => '👵',
        'zuhal' => '🌙',
        _ => '☕',
      };
}
