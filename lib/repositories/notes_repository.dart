import 'package:flutter/foundation.dart';

import '../models/note.dart';

abstract class NotesRepository implements Listenable {
  List<Note> getAllNotes();
  List<Note> getNotesByFolder(NoteFolder folder);
  void saveNote(Note note);
  void updateNotesFolder(Iterable<String> ids, NoteFolder folder);
  void updateNotesPinned(Iterable<String> ids, bool isPinned);
  void deleteNote(String id);
  void deleteNotes(Iterable<String> ids);
}
