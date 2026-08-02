class CareerRecommendation {
  const CareerRecommendation({
    required this.name,
    required this.fitPercent,
    required this.reason,
    required this.focusSubjects,
    required this.admissionCombinations,
    required this.careers,
    required this.challenge,
  });

  final String name;
  final int fitPercent;
  final String reason;
  final List<String> focusSubjects;
  final List<String> admissionCombinations;
  final List<String> careers;
  final String challenge;

  factory CareerRecommendation.fromJson(Map<String, dynamic> json) {
    final fit = (json['fitPercent'] as num?)?.round() ?? 0;
    return CareerRecommendation(
      name: json['name'] as String? ?? '',
      fitPercent: fit.clamp(0, 100).toInt(),
      reason: json['reason'] as String? ?? '',
      focusSubjects: _stringList(json['focusSubjects']),
      admissionCombinations: _stringList(json['admissionCombinations']),
      careers: _stringList(json['careers']),
      challenge: json['challenge'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'fitPercent': fitPercent,
    'reason': reason,
    'focusSubjects': focusSubjects,
    'admissionCombinations': admissionCombinations,
    'careers': careers,
    'challenge': challenge,
  };

  static List<String> _stringList(dynamic value) => value is List
      ? value
            .whereType<String>()
            .where((item) => item.trim().isNotEmpty)
            .toList()
      : const [];
}
