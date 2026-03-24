class RoadmapStep {
  final String title;
  final String description;
  final List<String> freeResources;
  final List<String> paidResources;

  RoadmapStep({
    required this.title,
    required this.description,
    required this.freeResources,
    required this.paidResources,
  });

  factory RoadmapStep.fromJson(Map<String, dynamic> json) {
    return RoadmapStep(
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      freeResources: List<String>.from(json['free_resources'] ?? []),
      paidResources: List<String>.from(json['paid_resources'] ?? []),
    );
  }
}