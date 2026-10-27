import 'package:flutter/material.dart';

abstract interface class Identifiable {
  String get id;
}

abstract interface class Labeled {
  String get label;
}

abstract interface class Iconified {
  IconData get icon;
}

abstract interface class BlockOption implements Labeled, Iconified {}

abstract interface class Deletable {
  VoidCallback get onDeleted;
}

abstract interface class Persistable {
  Map<String, dynamic> toJson();
}

abstract interface class Previewable {
  String get preview;
}
