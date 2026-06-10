class SavedUrl {
  final String id;
  final String url;
  final String? title;
  final String? description;
  final String? thumbnail;
  final String? sourcePlatform;
  final String? favicon;
  final String createdAt;

  const SavedUrl({
    required this.id,
    required this.url,
    this.title,
    this.description,
    this.thumbnail,
    this.sourcePlatform,
    this.favicon,
    required this.createdAt,
  });

  // Handles both flat (GET /urls) and nested metadata (POST /urls) response formats
  factory SavedUrl.fromJson(Map<String, dynamic> json) {
    final meta = json['metadata'] as Map<String, dynamic>?;
    return SavedUrl(
      id: json['id'] as String,
      url: json['url'] as String,
      title: meta?['title'] as String? ?? json['title'] as String?,
      description: meta?['description'] as String? ?? json['description'] as String?,
      thumbnail: meta?['thumbnail'] as String? ?? json['thumbnail'] as String?,
      sourcePlatform: meta?['source_platform'] as String? ?? json['source_platform'] as String?,
      favicon: meta?['favicon'] as String? ?? json['favicon'] as String?,
      createdAt: json['created_at'] as String,
    );
  }
}
