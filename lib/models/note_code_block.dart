class NoteCodeBlock {
  static const String defaultLanguage = 'plaintext';

  final String id;
  final String code;
  final String language;

  const NoteCodeBlock({
    required this.id,
    this.code = '',
    this.language = defaultLanguage,
  });

  NoteCodeBlock copyWith({String? id, String? code, String? language}) {
    return NoteCodeBlock(
      id: id ?? this.id,
      code: code ?? this.code,
      language: language ?? this.language,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'language': language,
  };

  factory NoteCodeBlock.fromJson(Map<String, dynamic> json) {
    final rawLang = (json['language'] as String? ?? '').trim();
    return NoteCodeBlock(
      id: json['id'] as String? ?? '',
      code: json['code'] as String? ?? '',
      language: rawLang.isEmpty ? defaultLanguage : rawLang,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NoteCodeBlock &&
          id == other.id &&
          code == other.code &&
          language == other.language;

  @override
  int get hashCode => Object.hash(id, code, language);
}
