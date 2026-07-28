class Profile {
  const Profile({
    required this.id,
    required this.credits,
    this.displayName,
    this.birthDate,
    this.gender,
    this.relationshipStatus,
    this.focusTopics = const [],
    this.lastFreeFalAt,
    this.bonusFreeFal = 0,
  });

  final String id;
  final int credits;
  final String? displayName;
  final DateTime? birthDate;
  final String? gender;
  final String? relationshipStatus;
  final List<String> focusTopics;
  final DateTime? lastFreeFalAt;

  /// Ödüllü reklam izleyerek kazanılmış, günlük hakkın ÜSTÜNE biriken ekstra
  /// STANDART (yazılı) fal hakkı. Kredi değildir — sesli fal açmaz.
  final int bonusFreeFal;

  /// Onboarding tamamlandı mı? İsim girildiyse tamamlanmış sayılır.
  bool get onboarded => displayName != null && displayName!.isNotEmpty;

  /// Ücretsiz STANDART (yazılı) fal hakkı var mı?
  ///
  /// Sunucudaki `use_daily_free` ile aynı sırayı yansıtır: önce günlük hak,
  /// tükendiyse reklamla kazanılmış bonus. Gün karşılaştırması YEREL saat
  /// dilimine göredir (sunucu Europe/Istanbul kullanır) — bu yaklaşıklık
  /// bilinçlidir; nihai karar her hâlükârda sunucuda verilir.
  bool get hasFreeStandardFal {
    final last = lastFreeFalAt?.toLocal();
    if (last == null) return true;
    final now = DateTime.now();
    final usedToday =
        last.year == now.year && last.month == now.month && last.day == now.day;
    return !usedToday || bonusFreeFal > 0;
  }

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
    id: json['id'] as String,
    credits: (json['credits'] as num?)?.toInt() ?? 0,
    displayName: json['display_name'] as String?,
    birthDate: json['birth_date'] != null
        ? DateTime.tryParse(json['birth_date'] as String)
        : null,
    gender: json['gender'] as String?,
    relationshipStatus: json['relationship_status'] as String?,
    focusTopics: (json['focus_topics'] as List?)?.cast<String>() ?? const [],
    lastFreeFalAt: json['last_free_fal_at'] != null
        ? DateTime.tryParse(json['last_free_fal_at'] as String)
        : null,
    bonusFreeFal: (json['bonus_free_fal'] as num?)?.toInt() ?? 0,
  );
}
