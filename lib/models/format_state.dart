enum HeadingLevel { normal, h1, h2 }

enum EditorBarMode { collapsed, formatting, search }

enum InlineFormat {
  bold(open: '**', close: '**'),
  italic(open: '*', close: '*'),
  underline(open: '<u>', close: '</u>'),
  strikethrough(open: '~~', close: '~~');

  final String open;
  final String close;

  const InlineFormat({required this.open, required this.close});
}

class NoteFormatState {
  final bool isBold;
  final bool isItalic;
  final bool isUnderline;
  final bool isStrikethrough;
  final HeadingLevel headingLevel;

  const NoteFormatState({
    this.isBold = false,
    this.isItalic = false,
    this.isUnderline = false,
    this.isStrikethrough = false,
    this.headingLevel = HeadingLevel.normal,
  });

  NoteFormatState copyWith({
    bool? isBold,
    bool? isItalic,
    bool? isUnderline,
    bool? isStrikethrough,
    HeadingLevel? headingLevel,
  }) {
    return NoteFormatState(
      isBold: isBold ?? this.isBold,
      isItalic: isItalic ?? this.isItalic,
      isUnderline: isUnderline ?? this.isUnderline,
      isStrikethrough: isStrikethrough ?? this.isStrikethrough,
      headingLevel: headingLevel ?? this.headingLevel,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NoteFormatState &&
          runtimeType == other.runtimeType &&
          isBold == other.isBold &&
          isItalic == other.isItalic &&
          isUnderline == other.isUnderline &&
          isStrikethrough == other.isStrikethrough &&
          headingLevel == other.headingLevel;

  @override
  int get hashCode =>
      Object.hash(isBold, isItalic, isUnderline, isStrikethrough, headingLevel);
}
