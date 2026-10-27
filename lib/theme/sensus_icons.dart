import 'package:flutter/material.dart';

abstract final class SensusIconSizes {
  static const double inline = 14;
  static const double compact = 18;
  static const double standard = 20;
  static const double display = 28;
  static const double emptyState = 64;

  static IconThemeData theme(ColorScheme colorScheme) =>
      IconThemeData(size: standard, color: colorScheme.onSurface);
}
