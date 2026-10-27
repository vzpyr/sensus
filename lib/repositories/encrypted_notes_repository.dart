import 'dart:async';
import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../database/app_database.dart';
import '../models/note.dart';
import '../models/note_block.dart';
import '../services/encryption_service.dart';
import 'notes_repository.dart';

class EncryptedNotesRepository extends ChangeNotifier
    implements NotesRepository {
  final AppDatabase database;
  final EncryptionService encryptionService;
  final SecretKey secretKey;
  final List<Note> _notes = [];

  EncryptedNotesRepository({
    required this.database,
    required this.encryptionService,
    required this.secretKey,
    List<Note>? initialNotes,
  }) {
    if (initialNotes != null) {
      _notes.addAll(initialNotes);
      _notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    }
  }

  static Future<EncryptedNotesRepository> load({
    required AppDatabase database,
    required EncryptionService encryptionService,
    required SecretKey secretKey,
  }) async {
    final encryptedEntries = await database.getAllNotes();
    final decryptedNotes = <Note>[];

    for (final entry in encryptedEntries) {
      try {
        final box = SecretBox(
          entry.ciphertext,
          nonce: entry.nonce,
          mac: Mac(entry.mac),
        );
        final jsonStr = await encryptionService.decrypt(
          secretBox: box,
          key: secretKey,
        );
        final map = jsonDecode(jsonStr) as Map<String, dynamic>;
        final folder = NoteFolder.values.firstWhere(
          (f) => f.name == entry.folder,
          orElse: () => NoteFolder.notes,
        );
        final labelsRaw = map['labels'] as List<dynamic>?;
        final labels = labelsRaw != null
            ? labelsRaw.map((e) => e.toString()).toList()
            : const <String>[];
        final blocksRaw = map['blocks'] as List<dynamic>? ?? [];
        final blocks = blocksRaw
            .map((b) => NoteBlock.fromJson(b as Map<String, dynamic>))
            .toList();
        decryptedNotes.add(
          Note(
            id: entry.id,
            title: map['title'] as String? ?? '',
            blocks: blocks,
            createdAt: entry.createdAt,
            updatedAt: entry.updatedAt,
            folder: folder,
            isPinned: map['isPinned'] as bool? ?? false,
            labels: labels,
            colorValue: map['colorValue'] as int?,
            imageUrl: map['imageUrl'] as String?,
          ),
        );
      } catch (error) {
        debugPrint('Skipping unreadable note ${entry.id}: $error');
      }
    }

    return EncryptedNotesRepository(
      database: database,
      encryptionService: encryptionService,
      secretKey: secretKey,
      initialNotes: decryptedNotes,
    );
  }

  @override
  List<Note> getAllNotes() {
    return List.unmodifiable(_notes);
  }

  @override
  List<Note> getNotesByFolder(NoteFolder folder) {
    return _notes.where((note) => note.folder == folder).toList();
  }

  @override
  void saveNote(Note note) {
    final index = _notes.indexWhere((element) => element.id == note.id);
    if (index >= 0) {
      _notes[index] = note;
    } else {
      _notes.insert(0, note);
    }
    _notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    notifyListeners();

    unawaited(_persistNote(note));
  }

  Future<void> _persistNote(Note note) async {
    final payload = jsonEncode({
      'title': note.title,
      'isPinned': note.isPinned,
      'labels': note.labels,
      'colorValue': note.colorValue,
      'imageUrl': note.imageUrl,
      'blocks': note.blocks.map((b) => b.toJson()).toList(),
    });
    final box = await encryptionService.encrypt(
      plaintext: payload,
      key: secretKey,
    );
    await database.saveNoteEntry(
      EncryptedNotesCompanion(
        id: Value(note.id),
        folder: Value(note.folder.name),
        createdAt: Value(note.createdAt),
        updatedAt: Value(note.updatedAt),
        version: const Value(1),
        nonce: Value(Uint8List.fromList(box.nonce)),
        ciphertext: Value(Uint8List.fromList(box.cipherText)),
        mac: Value(Uint8List.fromList(box.mac.bytes)),
      ),
    );
  }

  @override
  void updateNotesFolder(Iterable<String> ids, NoteFolder folder) {
    final idSet = ids.toSet();
    final now = DateTime.now().toUtc();
    bool changed = false;
    for (int i = 0; i < _notes.length; i++) {
      if (idSet.contains(_notes[i].id)) {
        _notes[i] = _notes[i].copyWith(folder: folder, updatedAt: now);
        changed = true;
      }
    }
    if (changed) {
      _notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      notifyListeners();
      database.updateNotesFolder(idSet.toList(), folder.name, now);
    }
  }

  @override
  void updateNotesPinned(Iterable<String> ids, bool isPinned) {
    final idSet = ids.toSet();
    final now = DateTime.now().toUtc();
    final updatedNotes = <Note>[];
    for (int i = 0; i < _notes.length; i++) {
      if (idSet.contains(_notes[i].id) && _notes[i].isPinned != isPinned) {
        _notes[i] = _notes[i].copyWith(isPinned: isPinned, updatedAt: now);
        updatedNotes.add(_notes[i]);
      }
    }
    if (updatedNotes.isNotEmpty) {
      _notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      notifyListeners();
      unawaited(Future.wait(updatedNotes.map(_persistNote)));
    }
  }

  @override
  void deleteNote(String id) {
    _notes.removeWhere((element) => element.id == id);
    notifyListeners();
    database.deleteNoteEntry(id);
  }

  @override
  void deleteNotes(Iterable<String> ids) {
    final idSet = ids.toSet();
    _notes.removeWhere((element) => idSet.contains(element.id));
    notifyListeners();
    database.deleteNotesEntries(idSet.toList());
  }

  Future<void> clearAll() async {
    _notes.clear();
    notifyListeners();
    await database.clearAllData();
  }
}
