class NoteChecklistItem {
  final String id;
  final String text;
  final bool isChecked;

  const NoteChecklistItem({
    required this.id,
    required this.text,
    this.isChecked = false,
  });

  NoteChecklistItem copyWith({String? id, String? text, bool? isChecked}) {
    return NoteChecklistItem(
      id: id ?? this.id,
      text: text ?? this.text,
      isChecked: isChecked ?? this.isChecked,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'isChecked': isChecked,
  };

  factory NoteChecklistItem.fromJson(Map<String, dynamic> json) {
    return NoteChecklistItem(
      id: json['id'] as String? ?? '',
      text: json['text'] as String? ?? '',
      isChecked: json['isChecked'] as bool? ?? false,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NoteChecklistItem &&
          id == other.id &&
          text == other.text &&
          isChecked == other.isChecked;

  @override
  int get hashCode => Object.hash(id, text, isChecked);
}
