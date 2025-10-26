class AnimeImage {
  final int id;
  final String originalUrl;
  final String transformedUrl;
  final String style;
  final DateTime createdAt;

  AnimeImage({
    required this.id,
    required this.originalUrl,
    required this.transformedUrl,
    required this.style,
    required this.createdAt,
  });

  factory AnimeImage.fromJson(Map<String, dynamic> json) {
    return AnimeImage(
      id: json['id'],
      originalUrl: json['original_url'],
      transformedUrl: json['transformed_url'],
      style: json['style'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}
