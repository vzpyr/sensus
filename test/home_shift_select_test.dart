import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensus/models/note.dart';
import 'package:sensus/models/note_block.dart';
import 'package:sensus/repositories/notes_repository.dart';
import 'package:sensus/screens/home_screen.dart';
import 'package:sensus/widgets/cards/note_card.dart';
import 'package:sensus/widgets/home/note_masonry_grid.dart';

class FakeRepository extends Fake implements NotesRepository {
  FakeRepository(this.notes);

  final List<Note> notes;

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}

  @override
  List<Note> getAllNotes() => notes;

  @override
  List<Note> getNotesByFolder(NoteFolder folder) =>
      notes.where((note) => note.folder == folder).toList();
}

Note makeNote(String id, {bool isPinned = false}) => Note(
  id: id,
  title: id,
  isPinned: isPinned,
  blocks: [NoteBlock.text(id: 'block_$id', text: id)],
);

Finder card(String id) => find.byWidgetPredicate(
  (widget) => widget is NoteCard && widget.note.id == id,
);

Future<void> pumpHome(WidgetTester tester, List<Note> notes) async {
  await tester.binding.setSurfaceSize(const Size(800, 1000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(home: HomeScreen(repository: FakeRepository(notes))),
  );
  await tester.pumpAndSettle();
}

Future<void> shiftTap(WidgetTester tester, Finder finder) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  await tester.tap(finder);
  await tester.pumpAndSettle();
  await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
}

void main() {
  test('orders pinned notes first while keeping relative order', () {
    final notes = [
      makeNote('a'),
      makeNote('b', isPinned: true),
      makeNote('c'),
      makeNote('d', isPinned: true),
    ];

    expect(orderedNotesForGrid(notes).map((note) => note.id), [
      'b',
      'd',
      'a',
      'c',
    ]);
  });

  testWidgets('shift click selects a sequential range from the anchor', (
    tester,
  ) async {
    final notes = [for (var i = 0; i < 5; i++) makeNote('note$i')];
    await pumpHome(tester, notes);

    await tester.longPress(card('note0'));
    await tester.pumpAndSettle();
    expect(find.text('1/5'), findsOneWidget);

    await shiftTap(tester, card('note2'));
    expect(find.text('3/5'), findsOneWidget);

    await shiftTap(tester, card('note4'));
    expect(find.text('5/5'), findsOneWidget);

    await shiftTap(tester, card('note1'));
    expect(find.text('2/5'), findsOneWidget);
  });

  testWidgets('shift click starts selection without opening the note', (
    tester,
  ) async {
    final notes = [for (var i = 0; i < 3; i++) makeNote('note$i')];
    await pumpHome(tester, notes);

    await shiftTap(tester, card('note1'));

    expect(find.text('1/3'), findsOneWidget);
    expect(find.byType(NoteCard), findsNWidgets(3));
  });
}
