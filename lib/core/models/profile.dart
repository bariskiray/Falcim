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
  });

  final String id;
  final int credits;
  final String? displayName;
  final DateTime? birthDate;
  final String? gender;
  final String? relationshipStatus;
  final List<String> focusTopics;
  final DateTime? lastFreeFalAt;

  /// Onboarding tamamlandı mı? İsim girildiyse tamamlanmış sayılır.
  bool get onboarded => displayName != null && displayName!.isNotEmpty;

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
      );
}
