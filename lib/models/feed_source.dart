class FeedSource {
  final int? id;
  final String name;
  final String url;
  final bool isEnabled;
  final String? language;
  final List<String> categories;
  final bool isFavorite;
  final String? iconUrl;

  FeedSource({
    this.id,
    required this.name,
    required this.url,
    this.isEnabled = true,
    this.language,
    this.categories = const ['a062'],
    this.isFavorite = false,
    this.iconUrl,
  });

  String get domain {
    try {
      final uri = Uri.parse(url);
      String host = uri.host.toLowerCase();
      if (host.startsWith('www.')) {
        host = host.substring(4);
      }
      return host;
    } catch (_) {
      return 'altro';
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'url': url,
      'isEnabled': isEnabled ? 1 : 0,
      'language': language,
      'category': categories.join(','), // Stored as comma-separated string
      'isFavorite': isFavorite ? 1 : 0,
      'iconUrl': iconUrl,
    };
  }

  factory FeedSource.fromMap(Map<String, dynamic> map) {
    final catString = map['category'] as String?;
    return FeedSource(
      id: map['id'],
      name: map['name'],
      url: map['url'],
      isEnabled: map['isEnabled'] == 1,
      language: map['language'],
      categories: (catString == null || catString.isEmpty)
           ? ['a062']
           : catString.split(','),
      isFavorite: map['isFavorite'] == 1,
      iconUrl: map['iconUrl'],
    );
  }

  FeedSource copyWith({
    int? id,
    String? name,
    String? url,
    bool? isEnabled,
    String? language,
    List<String>? categories,
    bool? isFavorite,
    String? iconUrl,
  }) {
    return FeedSource(
      id: id ?? this.id,
      name: name ?? this.name,
      url: url ?? this.url,
      isEnabled: isEnabled ?? this.isEnabled,
      language: language ?? this.language,
      categories: categories ?? this.categories,
      isFavorite: isFavorite ?? this.isFavorite,
      iconUrl: iconUrl ?? this.iconUrl,
    );
  }
}
