class FeedSearchResult {
  final String title;
  final String url;
  final String? description;
  final String? iconUrl;

  FeedSearchResult({
    required this.title,
    required this.url,
    this.description,
    this.iconUrl,
  });

  factory FeedSearchResult.fromJson(Map<String, dynamic> json) {
    return FeedSearchResult(
      title: json['title'] ?? 'No Title',
      url: json['feedId']?.replaceFirst('feed/', '') ?? '',
      description: json['description'],
      iconUrl: json['visualUrl'] ?? json['iconUrl'],
    );
  }
}
