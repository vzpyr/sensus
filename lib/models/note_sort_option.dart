import 'note.dart';

enum SortDirection { ascending, descending }

enum NoteSortOption {
  lastUpdated(label: 'Last updated'),
  lastCreated(label: 'Last created'),
  alphabetical(label: 'A-Z');

  final String label;

  const NoteSortOption({required this.label});

  /// Natural default direction for this option.
  SortDirection get defaultDirection => this == NoteSortOption.alphabetical
      ? SortDirection.ascending
      : SortDirection.descending;

  List<Note> sort(
    Iterable<Note> notes, {
    SortDirection direction = SortDirection.descending,
  }) {
    final list = notes.toList();
    switch (this) {
      case NoteSortOption.lastUpdated:
        list.sort(
          (a, b) => direction == SortDirection.descending
              ? b.updatedAt.compareTo(a.updatedAt)
              : a.updatedAt.compareTo(b.updatedAt),
        );
        break;
      case NoteSortOption.lastCreated:
        list.sort(
          (a, b) => direction == SortDirection.descending
              ? b.createdAt.compareTo(a.createdAt)
              : a.createdAt.compareTo(b.createdAt),
        );
        break;
      case NoteSortOption.alphabetical:
        list.sort(
          (a, b) => direction == SortDirection.descending
              ? b.title.toLowerCase().compareTo(a.title.toLowerCase())
              : a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
        break;
    }
    return list;
  }
}
