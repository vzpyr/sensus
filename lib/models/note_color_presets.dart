import 'package:flutter/material.dart';

class NoteColorPreset {
  final int id;
  final String name;
  final Color? light;
  final Color? dark;

  const NoteColorPreset({
    required this.id,
    required this.name,
    this.light,
    this.dark,
  });
}

class NoteColorPresets {
  static const List<NoteColorPreset> presets = [
    NoteColorPreset(id: 0, name: 'Default'),
    NoteColorPreset(
      id: 1,
      name: 'Coral',
      light: Color(0xFFFAAFA8),
      dark: Color(0xFF77172E),
    ),
    NoteColorPreset(
      id: 2,
      name: 'Peach',
      light: Color(0xFFF0A98A),
      dark: Color(0xFF692B17),
    ),
    NoteColorPreset(
      id: 3,
      name: 'Sand',
      light: Color(0xFFFFF8B8),
      dark: Color(0xFF5C3602),
    ),
    NoteColorPreset(
      id: 4,
      name: 'Mint',
      light: Color(0xFFE2F6D3),
      dark: Color(0xFF264D3B),
    ),
    NoteColorPreset(
      id: 5,
      name: 'Sage',
      light: Color(0xFFB4DDD3),
      dark: Color(0xFF0A4F4B),
    ),
    NoteColorPreset(
      id: 6,
      name: 'Fog',
      light: Color(0xFFD4E4ED),
      dark: Color(0xFF1C5060),
    ),
    NoteColorPreset(
      id: 7,
      name: 'Storm',
      light: Color(0xFFAECCDC),
      dark: Color(0xFF284255),
    ),
    NoteColorPreset(
      id: 8,
      name: 'Dusk',
      light: Color(0xFFD3BFDB),
      dark: Color(0xFF472E5B),
    ),
    NoteColorPreset(
      id: 9,
      name: 'Blossom',
      light: Color(0xFFF6E2DD),
      dark: Color(0xFF6C394F),
    ),
    NoteColorPreset(
      id: 10,
      name: 'Clay',
      light: Color(0xFFE9E3D4),
      dark: Color(0xFF4B443A),
    ),
    NoteColorPreset(
      id: 11,
      name: 'Chalk',
      light: Color(0xFFEFEFF1),
      dark: Color(0xFF232427),
    ),
  ];

  static Color? resolveColor(int? colorIndex, Brightness brightness) {
    if (colorIndex == null || colorIndex <= 0) return null;
    final preset = presets.firstWhere(
      (p) => p.id == colorIndex,
      orElse: () => presets[0],
    );
    return brightness == Brightness.dark ? preset.dark : preset.light;
  }
}
