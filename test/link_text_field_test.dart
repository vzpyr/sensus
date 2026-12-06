import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensus/controllers/rich_markdown_editing_controller.dart';
import 'package:sensus/widgets/editor/link_text_field.dart';

void main() {
  testWidgets('link text field opens the link menu on tap', (tester) async {
    final controller = TextEditingController(text: 'https://example.com');
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LinkTextField(controller: controller, onChanged: (_) {}),
        ),
      ),
    );
    await tester.pump();

    await tester.tapAt(
      tester.getTopLeft(find.byType(EditableText)) + const Offset(1, 1),
    );
    await tester.pumpAndSettle();

    expect(find.text('Open link'), findsOneWidget);
  });

  testWidgets('link menu closes when the text changes', (tester) async {
    final controller = TextEditingController(text: 'https://example.com');
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LinkTextField(controller: controller, onChanged: (_) {}),
        ),
      ),
    );
    await tester.pump();

    await tester.tapAt(
      tester.getTopLeft(find.byType(EditableText)) + const Offset(1, 1),
    );
    await tester.pumpAndSettle();
    expect(find.text('Open link'), findsOneWidget);

    await tester.enterText(
      find.byType(EditableText),
      'https://example.com changed',
    );
    await tester.pumpAndSettle();

    expect(find.text('Open link'), findsNothing);
    expect(controller.text, 'https://example.com changed');
  });

  testWidgets('link text field does not open the menu for plain text', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'plain text');
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LinkTextField(controller: controller, onChanged: (_) {}),
        ),
      ),
    );
    await tester.pump();

    await tester.tapAt(
      tester.getTopLeft(find.byType(EditableText)) + const Offset(1, 1),
    );
    await tester.pumpAndSettle();

    expect(find.text('Open link'), findsNothing);
  });

  testWidgets('rich text controller colors and underlines links', (
    tester,
  ) async {
    final controller = RichMarkdownEditingController(
      markdown: 'see https://example.com now',
    );
    addTearDown(controller.dispose);

    late TextSpan span;
    late Color primary;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            final theme = Theme.of(context);
            primary = theme.colorScheme.primary;
            span = controller.buildTextSpan(
              context: context,
              style: theme.textTheme.bodyLarge,
              withComposing: false,
            );
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    final linkSpans = <TextSpan>[];
    span.visitChildren((child) {
      if (child is TextSpan &&
          child.text != null &&
          child.text!.contains('https://example.com')) {
        linkSpans.add(child);
      }
      return true;
    });

    expect(linkSpans, isNotEmpty);
    expect(linkSpans.first.style?.color, primary);
    expect(linkSpans.first.style?.decoration, TextDecoration.underline);
  });
}
