class LinkPreview {
  final String url;
  final String title;
  final String? description;
  final String? imageUrl;
  final bool isDismissed;

  const LinkPreview({
    required this.url,
    required this.title,
    this.description,
    this.imageUrl,
    this.isDismissed = false,
  });

  LinkPreview copyWith({
    String? url,
    String? title,
    String? description,
    String? imageUrl,
    bool? isDismissed,
  }) {
    return LinkPreview(
      url: url ?? this.url,
      title: title ?? this.title,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      isDismissed: isDismissed ?? this.isDismissed,
    );
  }

  Map<String, dynamic> toJson() => {
    'url': url,
    'title': title,
    'description': description,
    'imageUrl': imageUrl,
    'isDismissed': isDismissed,
  };

  factory LinkPreview.fromJson(Map<String, dynamic> json) {
    return LinkPreview(
      url: json['url'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
      imageUrl: json['imageUrl'] as String?,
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
          isDismissed == other.isDismissed;

  @override
  int get hashCode =>
      Object.hash(url, title, description, imageUrl, isDismissed);
}
