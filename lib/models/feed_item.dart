class FeedItem {
  final String title;
  final String link;
  final String description;
  final String? fullContent;
  final String? imageUrl;
  final DateTime pubDate;
  final String sourceName;

  FeedItem({
    required this.title,
    required this.link,
    required this.description,
    this.fullContent,
    this.imageUrl,
    required this.pubDate,
    required this.sourceName,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FeedItem &&
          runtimeType == other.runtimeType &&
          link == other.link;

  @override
  int get hashCode => link.hashCode;
}
