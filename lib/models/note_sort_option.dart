import 'note.dart';

enum NoteSortOption {
  lastUpdated(label: 'Last updated'),
  lastCreated(label: 'Last created'),
  alphabetical(label: 'A-Z');

  final String label;

  const NoteSortOption({required this.label});

  List<Note> sort(Iterable<Note> notes) {
    final list = notes.toList();
    switch (this) {
      case NoteSortOption.lastUpdated:
        list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
        break;
      case NoteSortOption.lastCreated:
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case NoteSortOption.alphabetical:
        list.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
    }
    return list;
  }
}
