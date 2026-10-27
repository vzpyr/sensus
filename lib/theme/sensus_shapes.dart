import 'package:flutter/material.dart';

abstract final class SensusShapes {
  static const Radius _card = Radius.circular(12);
  static const Radius _dialog = Radius.circular(28);

  static const ShapeBorder card = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(_card),
  );

  static const BorderRadius cardRadius = BorderRadius.all(_card);

  static const ShapeBorder dialog = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(_dialog),
  );

  static const ShapeBorder sheet = RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
  );

  static const BorderRadius imageRadius = BorderRadius.all(_card);

  static const BorderRadius topOnly = BorderRadius.vertical(top: _card);
}

const double kFloatingSurfaceElevation = 3;
const double kFloatingActionButtonElevation = 3;
