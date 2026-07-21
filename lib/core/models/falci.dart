class Falci {
  const Falci({
    required this.id,
    required this.name,
    required this.title,
    required this.isPremium,
    required this.sort,
  });

  final String id;
  final String name;
  final String title;
  final bool isPremium;
  final int sort;

  factory Falci.fromJson(Map<String, dynamic> json) => Falci(
        id: json['id'] as String,
        name: json['name'] as String,
        title: json['title'] as String,
        isPremium: json['is_premium'] as bool? ?? false,
        sort: (json['sort'] as num?)?.toInt() ?? 0,
      );

  /// Avatar görselleri gelene dek widget bazlı temsil için.
  String get emoji => switch (id) {
        'esma' => '👵',
        'zuhal' => '🔮',
        _ => '☕',
      };
}
