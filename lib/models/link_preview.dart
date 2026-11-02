class LinkPreview {
  final String url;
  final String title;
  final String? description;
  final String? imageUrl;
  final String? faviconUrl;
  final bool isDismissed;

  const LinkPreview({
    required this.url,
    required this.title,
    this.description,
    this.imageUrl,
    this.faviconUrl,
    this.isDismissed = false,
  });

  LinkPreview copyWith({
    String? url,
    String? title,
    String? description,
    String? imageUrl,
    String? faviconUrl,
    bool? isDismissed,
  }) {
    return LinkPreview(
      url: url ?? this.url,
      title: title ?? this.title,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      faviconUrl: faviconUrl ?? this.faviconUrl,
      isDismissed: isDismissed ?? this.isDismissed,
    );
  }

  Map<String, dynamic> toJson() => {
    'url': url,
    'title': title,
    'description': description,
    'imageUrl': imageUrl,
    'faviconUrl': faviconUrl,
    'isDismissed': isDismissed,
  };

  factory LinkPreview.fromJson(Map<String, dynamic> json) {
    return LinkPreview(
      url: json['url'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
      imageUrl: json['imageUrl'] as String?,
      faviconUrl: json['faviconUrl'] as String?,
      isDismissed: json['isDismissed'] as bool? ?? false,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LinkPreview &&
          url == other.url &&
          title == other.title &&
          description == other.description &&
          imageUrl == other.imageUrl &&
          faviconUrl == other.faviconUrl &&
          isDismissed == other.isDismissed;

  @override
  int get hashCode =>
      Object.hash(url, title, description, imageUrl, faviconUrl, isDismissed);
}
