class FeedSource {
  final int? id;
  final String name;
  final String url;
  final bool isEnabled;
  final String? language;
  final String? category;
  final bool isFavorite;

  FeedSource({
    this.id,
    required this.name,
    required this.url,
    this.isEnabled = true,
    this.language,
    this.category,
    this.isFavorite = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'url': url,
      'isEnabled': isEnabled ? 1 : 0,
      'language': language,
      'category': category,
      'isFavorite': isFavorite ? 1 : 0,
    };
  }

  factory FeedSource.fromMap(Map<String, dynamic> map) {
    return FeedSource(
      id: map['id'],
      name: map['name'],
      url: map['url'],
      isEnabled: map['isEnabled'] == 1,
      language: map['language'],
      category: map['category'],
      isFavorite: map['isFavorite'] == 1,
    );
  }

  FeedSource copyWith({
    int? id,
    String? name,
    String? url,
    bool? isEnabled,
    String? language,
    String? category,
    bool? isFavorite,
  }) {
    return FeedSource(
      id: id ?? this.id,
      name: name ?? this.name,
      url: url ?? this.url,
      isEnabled: isEnabled ?? this.isEnabled,
      language: language ?? this.language,
      category: category ?? this.category,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}
