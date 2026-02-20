class FeedItem {
  final String title;
  final String link;
  final String description;
  final String? fullContent;
  final String? imageUrl;
  final String? videoUrl;
  final DateTime pubDate;
  final String sourceName;
  final String? sourceIconUrl;

  FeedItem({
    required this.title,
    required this.link,
    required this.description,
    this.fullContent,
    this.imageUrl,
    this.videoUrl,
    required this.pubDate,
    required this.sourceName,
    this.sourceIconUrl,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FeedItem &&
          runtimeType == other.runtimeType &&
          link == other.link &&
          title == other.title;

  @override
  int get hashCode => Object.hash(link, title);
}
