import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensus/controllers/code_editing_controller.dart';
import 'package:sensus/controllers/note_search_controller.dart';
import 'package:sensus/models/note.dart';
import 'package:sensus/models/note_block.dart';
import 'package:sensus/models/note_code_block.dart';
import 'package:sensus/theme/sensus_theme.dart';
import 'package:sensus/utils/code_languages.dart';
import 'package:sensus/utils/note_exporter.dart';
import 'package:sensus/widgets/cards/note_card.dart';
import 'package:sensus/widgets/editor/note_code_block_view.dart';
import 'package:sensus/widgets/sheets/note_add_bottom_sheet.dart';

void main() {
  test('NoteCodeBlock and NoteBlock serialize and deserialize', () {
    const codeBlock = NoteCodeBlock(
      id: 'cb-1',
      code: 'void main() {\n  print("hi");\n}',
      language: 'dart',
    );
    final block = NoteBlock.code(id: 'b-1', codeBlock: codeBlock);
    final restored = NoteBlock.fromJson(block.toJson());

    expect(restored.type, NoteBlockType.code);
    expect(restored.codeBlock, codeBlock);
  });

  test('Note searchableText and NoteSearchController index code blocks', () {
    final block = NoteBlock.code(
      id: 'b-code',
      codeBlock: const NoteCodeBlock(
        id: 'cb-1',
        code: 'final secretValue = 42;',
        language: 'dart',
      ),
    );
    final note = Note(id: 'n-1', title: 'Snippet', blocks: [block]);
    expect(note.searchableText.contains('secretvalue'), isTrue);

    final search = NoteSearchController();
    search.setSearchQuery(
      'secretValue',
      title: note.title,
      blocks: note.blocks,
    );
    expect(search.matchCount, 1);
    expect(search.matches.first.targetType, NoteSearchTargetType.code);
    expect(search.matches.first.blockId, 'b-code');
    expect(search.matches.first.subId, 'cb-1');
  });

  testWidgets(
    'CodeEditingController preserves exact text with syntax and search highlights',
    (tester) async {
      const sample = 'int x = 42;\nreturn x;';
      final controller = CodeEditingController(text: sample, language: 'dart');
      controller.updateSearchHighlight(
        query: 'return',
        activeRange: const TextRange(start: 12, end: 18),
        isTargetActive: true,
      );

      late TextSpan builtSpan;
      await tester.pumpWidget(
        MaterialApp(
          theme: SensusTheme.createTheme(SensusTheme.lightMonochrome),
          home: Builder(
            builder: (context) {
              builtSpan = controller.buildTextSpan(
                context: context,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(fontFamily: SensusTheme.codeFontFamily),
                withComposing: false,
              );
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(builtSpan.toPlainText(), sample);
      controller.dispose();
    },
  );

  testWidgets(
    'NoteCodeBlockView renders line numbers, language picker, scroll cap, and copy',
    (tester) async {
      String? copiedText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copiedText = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      var current = NoteCodeBlock(
        id: 'cb-1',
        code: List.generate(40, (i) => 'line_$i();').join('\n'),
        language: 'plaintext',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: SensusTheme.createTheme(SensusTheme.lightMonochrome),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return NoteCodeBlockView(
                  codeBlock: current,
                  showDeleteAction: false,
                  onDeleted: () {},
                  onChanged: (updated) {
                    setState(() {
                      current = updated;
                    });
                  },
                );
              },
            ),
          ),
        ),
      );

      expect(find.text('Plain text'), findsOneWidget);
      final expectedNumbers = List.generate(40, (i) => '${i + 1}').join('\n');
      expect(find.text(expectedNumbers), findsOneWidget);

      final codeField = tester.widget<TextField>(find.byType(TextField));
      expect(codeField.style?.fontFamily, SensusTheme.codeFontFamily);

      final boundedBox = tester.getSize(
        find.byWidgetPredicate(
          (w) =>
              w is ConstrainedBox &&
              w.constraints.maxHeight == 320.0 &&
              w.constraints.minHeight == 0.0,
        ),
      );
      expect(boundedBox.height, lessThanOrEqualTo(320.0));

      await tester.tap(find.text('Plain text'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dart').last);
      await tester.pumpAndSettle();
      expect(current.language, 'dart');
      expect(find.text('Dart'), findsOneWidget);

      await tester.tap(find.byTooltip('Copy code'));
      await tester.pumpAndSettle();
      expect(copiedText, current.code);
      expect(find.text('Code copied'), findsOneWidget);
    },
  );

  testWidgets('NoteAddBottomSheet includes Code block option', (tester) async {
    NoteAddOption? picked;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NoteAddBottomSheet(onOptionSelected: (opt) => picked = opt),
        ),
      ),
    );

    expect(find.text('Code block'), findsOneWidget);
    await tester.tap(find.text('Code block'));
    await tester.pumpAndSettle();
    expect(picked, NoteAddOption.code);
  });

  testWidgets(
    'NoteCard shows compact badge for code block instead of full code',
    (tester) async {
      final note = Note(
        id: 'n-card',
        title: 'My Note',
        blocks: [
          NoteBlock.code(
            id: 'b-1',
            codeBlock: const NoteCodeBlock(
              id: 'cb-1',
              code: 'fn secret_preview_body() {}',
              language: 'rust',
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: NoteCard(note: note)),
        ),
      );

      expect(find.text('Rust'), findsOneWidget);
      expect(find.textContaining('secret_preview_body'), findsNothing);
    },
  );

  test('NoteExporter exports code blocks as fenced markdown', () async {
    final payload = await NoteExporter.exportNote(
      title: 'Export Test',
      blocks: [
        NoteBlock.code(
          id: 'b-1',
          codeBlock: const NoteCodeBlock(
            id: 'cb-1',
            code: 'print("hello")\n```nested```',
            language: 'python',
          ),
        ),
        NoteBlock.code(
          id: 'b-2',
          codeBlock: const NoteCodeBlock(
            id: 'cb-2',
            code: 'plain',
            language: CodeLanguages.defaultId,
          ),
        ),
      ],
    );

    expect(
      payload.markdown,
      contains('````python\nprint("hello")\n```nested```\n````'),
    );
    expect(payload.markdown, contains('```\nplain\n```'));
  });
}
