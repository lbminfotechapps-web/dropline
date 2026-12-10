class EventArea {
  const EventArea({
    required this.id,
    required this.name,
    this.parentId,
    this.hierarchyKey,
    this.areaDetailId,
  });

  final String id;
  final String name;
  final String? parentId;
  final String? hierarchyKey;
  final String? areaDetailId;

  String get key => hierarchyKey ?? id;
}
