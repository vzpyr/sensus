import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensus/controllers/rich_markdown_editing_controller.dart';
import 'package:sensus/models/format_state.dart';
import 'package:sensus/utils/markdown_formatter.dart';
import 'package:sensus/utils/rich_markdown_codec.dart';

List<Set<InlineFormat>> formats(int length, [Set<InlineFormat>? value]) =>
    List.generate(length, (_) => {...?value});

void main() {
  test('raw markers round trip as literal text', () {
    const text = '**hello**';
    final encoded = RichMarkdownCodec.encode(
      cleanText: text,
      charFormats: formats(text.length),
      lineHeadings: const [HeadingLevel.normal],
    );

    expect(encoded, r'\*\*hello\*\*');

    final decoded = RichMarkdownCodec.decode(encoded);
    expect(decoded.cleanText, text);
    expect(decoded.charFormats.every((format) => format.isEmpty), true);
  });

  test('toolbar formatting still round trips', () {
    const text = 'hello';
    final encoded = RichMarkdownCodec.encode(
      cleanText: text,
      charFormats: formats(text.length, {InlineFormat.bold}),
      lineHeadings: const [HeadingLevel.normal],
    );

    expect(encoded, '**hello**');

    final decoded = RichMarkdownCodec.decode(encoded);
    expect(decoded.cleanText, text);
    expect(
      decoded.charFormats.every((format) => format.contains(InlineFormat.bold)),
      true,
    );
  });

  test('typed bullet markers remain list markers', () {
    const text = '* item';
    final encoded = RichMarkdownCodec.encode(
      cleanText: text,
      charFormats: formats(text.length),
      lineHeadings: const [HeadingLevel.normal],
    );

    expect(encoded, text);

    final decoded = RichMarkdownCodec.decode(encoded);
    expect(decoded.cleanText, text);
    expect(decoded.charFormats.every((format) => format.isEmpty), true);
  });

  test('raw heading markers stay literal', () {
    const text = '# hello';
    final encoded = RichMarkdownCodec.encode(
      cleanText: text,
      charFormats: formats(text.length),
      lineHeadings: const [HeadingLevel.normal],
    );

    expect(encoded, r'\# hello');

    final decoded = RichMarkdownCodec.decode(encoded);
    expect(decoded.cleanText, text);
    expect(decoded.lineHeadings, [HeadingLevel.normal]);
  });

  test('toolbar headings still round trip', () {
    const text = 'hello';
    final encoded = RichMarkdownCodec.encode(
      cleanText: text,
      charFormats: formats(text.length),
      lineHeadings: const [HeadingLevel.h1],
    );

    expect(encoded, '# hello');

    final decoded = RichMarkdownCodec.decode(encoded);
    expect(decoded.cleanText, text);
    expect(decoded.lineHeadings, [HeadingLevel.h1]);
  });

  test('editor controller keeps typed markers literal', () {
    final controller = RichMarkdownEditingController(
      markdown: r'\*\*hello\*\*',
    );
    addTearDown(controller.dispose);

    expect(controller.text, '**hello**');
    expect(controller.toMarkdown(), r'\*\*hello\*\*');
    expect(controller.formatState.isBold, false);
  });

  test('typed markers survive a save and reload', () {
    final controller = RichMarkdownEditingController();
    addTearDown(controller.dispose);
    controller.text = '**hello**';

    final saved = controller.toMarkdown();
    final reloaded = RichMarkdownEditingController(markdown: saved);
    addTearDown(reloaded.dispose);

    expect(saved, r'\*\*hello\*\*');
    expect(reloaded.text, '**hello**');
    expect(reloaded.formatState.isBold, false);
  });

  test('toolbar formatting survives a save and reload', () {
    final controller = RichMarkdownEditingController();
    addTearDown(controller.dispose);
    controller.text = 'hello';
    controller.selection = const TextSelection(baseOffset: 0, extentOffset: 5);
    controller.toggleBold();

    final saved = controller.toMarkdown();
    final reloaded = RichMarkdownEditingController(markdown: saved);
    addTearDown(reloaded.dispose);
    reloaded.selection = const TextSelection.collapsed(offset: 2);

    expect(saved, '**hello**');
    expect(reloaded.text, 'hello');
    expect(reloaded.formatState.isBold, true);
  });

  test('editor controller still restores toolbar formatting', () {
    final controller = RichMarkdownEditingController(markdown: '**hello**');
    addTearDown(controller.dispose);

    expect(controller.text, 'hello');
    controller.selection = const TextSelection.collapsed(offset: 2);
    expect(controller.formatState.isBold, true);
  });

  testWidgets('preview renders escaped markers literally', (tester) async {
    late TextSpan span;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            span = MarkdownFormatter.buildPreviewSpans(
              r'\*\*hello\*\*',
              Theme.of(context),
              null,
            );
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(span.toPlainText(), '**hello**');
    var hasBold = false;
    span.visitChildren((child) {
      if (child is TextSpan && child.style?.fontWeight == FontWeight.bold) {
        hasBold = true;
      }
      return true;
    });
    expect(hasBold, false);
  });
}
