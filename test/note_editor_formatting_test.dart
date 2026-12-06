import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensus/controllers/note_editor_controller.dart';
import 'package:sensus/models/note.dart';
import 'package:sensus/models/note_block.dart';
import 'package:sensus/repositories/notes_repository.dart';

class FakeRepository extends Fake implements NotesRepository {
  final List<Note> notes = [];

  @override
  List<Note> getAllNotes() => List.unmodifiable(notes);

  @override
  List<Note> getNotesByFolder(NoteFolder folder) =>
      notes.where((note) => note.folder == folder).toList();

  @override
  Future<void> saveNote(Note note) async {
    notes
      ..removeWhere((existing) => existing.id == note.id)
      ..add(note);
  }

  @override
  Future<void> deleteNote(String id) async {
    notes.removeWhere((note) => note.id == id);
  }
}

Note makeNote() => Note(
  id: 'note',
  title: '',
  blocks: [NoteBlock.text(id: 'block', text: '')],
);

void main() {
  test(
    'typed markers stay literal after the editor saves and reloads',
    () async {
      final repository = FakeRepository();
      final editor = NoteEditorController(
        repository: repository,
        initialNote: makeNote(),
      );
      addTearDown(editor.dispose);
      final controller = editor.getTextController(editor.blocks.first);
      controller.text = '**hello**';
      editor.saveCurrentNote();

      final saved = repository.getAllNotes().single;
      expect(saved.blocks.first.text, r'\*\*hello\*\*');

      final reopened = NoteEditorController(
        repository: repository,
        initialNote: saved,
      );
      addTearDown(reopened.dispose);
      final reopenedController = reopened.getTextController(
        reopened.blocks.first,
      );
      reopenedController.selection = const TextSelection.collapsed(offset: 2);

      expect(reopenedController.text, '**hello**');
      expect(reopenedController.formatState.isBold, false);
    },
  );

  test(
    'toolbar formatting still survives the editor save and reload',
    () async {
      final repository = FakeRepository();
      final editor = NoteEditorController(
        repository: repository,
        initialNote: makeNote(),
      );
      addTearDown(editor.dispose);
      final controller = editor.getTextController(editor.blocks.first);
      controller.text = 'hello';
      controller.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 5,
      );
      controller.toggleBold();
      editor.saveCurrentNote();

      final saved = repository.getAllNotes().single;
      expect(saved.blocks.first.text, '**hello**');

      final reopened = NoteEditorController(
        repository: repository,
        initialNote: saved,
      );
      addTearDown(reopened.dispose);
      final reopenedController = reopened.getTextController(
        reopened.blocks.first,
      );
      reopenedController.selection = const TextSelection.collapsed(offset: 2);

      expect(reopenedController.text, 'hello');
      expect(reopenedController.formatState.isBold, true);
    },
  );
}
