enum ConsultationStage {
  interests('interests', 'Sở thích', 1),
  strengths('strengths', 'Môn thế mạnh', 2),
  personality('personality', 'Tính cách', 3),
  environment('environment', 'Môi trường mong muốn', 4),
  conditions('conditions', 'Điều kiện & định hướng', 5),
  result('result', 'Kết quả tư vấn', 6);

  const ConsultationStage(this.wireName, this.label, this.step);

  final String wireName;
  final String label;
  final int step;

  static ConsultationStage fromWireName(String value) => values.firstWhere(
    (stage) => stage.wireName == value,
    orElse: () => ConsultationStage.interests,
  );
}
