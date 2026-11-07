import 'package:flutter/widgets.dart';

import '../repositories/notes_repository.dart';

class VaultScope extends InheritedWidget {
  final NotesRepository repository;

  const VaultScope({super.key, required this.repository, required super.child});

  static NotesRepository? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<VaultScope>()?.repository;
  }

  static NotesRepository of(BuildContext context) {
    final repo = maybeOf(context);
    assert(repo != null, 'No VaultScope found in context');
    return repo!;
  }

  @override
  bool updateShouldNotify(VaultScope oldWidget) =>
      repository != oldWidget.repository;
}
