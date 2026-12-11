class AiTutorResponse {
  final String content;
  final String providerName;
  final bool usedFallback;

  const AiTutorResponse({
    required this.content,
    required this.providerName,
    this.usedFallback = false,
  });
}
