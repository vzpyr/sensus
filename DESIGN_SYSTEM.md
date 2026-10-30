# Sensus Design System — Authoritative Spec

> This document is the SINGLE source of truth for UI in this codebase.
> A zero-context AI must follow it literally. Do not improvise. Do not add new
> patterns. If a needed value is missing, add it to the appropriate token class
> (Section 4) — never inline a number.

---

## 1. Tiers (what stays native, what is overridden, what is custom)

### Tier 0 — Native Material 3 (default)
Use stock M3 components themed by `ThemeData` (`useMaterial3: true`, `ColorScheme`).
Preferred first. Do not reimplement what M3 provides.

Allowed components (1:1 mirror of public widget classes in `package:flutter/src/material/*.dart`, filtered to public non-example classes; any standard M3 component from the package is allowed when needed):
`AboutDialog`, `AboutListTile`, `ActionChip`, `AdaptiveTextSelectionToolbar`, `AlertDialog`, `AnimatedTheme`, `AppBar`, `BackButtonIcon`, `Badge`, `BottomAppBar`, `BottomNavigationBar`, `BottomNavigationBarTheme`, `BottomSheet`, `ButtonBar`, `ButtonBarTheme`, `ButtonStyleButton`, `CalendarDatePicker`, `Card`, `CardTheme`, `CarouselView`, `Checkbox`, `CheckboxListTile`, `CheckboxMenuButton`, `CheckboxTheme`, `Chip`, `ChoiceChip`, `CircleAvatar`, `CloseButtonIcon`, `DataTable`, `DataTableTheme`, `DatePickerDialog`, `DateRangePickerDialog`, `DefaultTabController`, `DesktopTextSelectionToolbar`, `DesktopTextSelectionToolbarButton`, `Dialog`, `Divider`, `Drawer`, `DrawerButtonIcon`, `DrawerController`, `DrawerHeader`, `DropdownButtonHideUnderline`, `EndDrawerButtonIcon`, `ExpandIcon`, `ExpansionPanelList`, `ExpansionTile`, `FilterChip`, `FlexibleSpaceBar`, `FlexibleSpaceBarSettings`, `FloatingActionButton`, `GridTile`, `GridTileBar`, `IconButton`, `Ink`, `InkResponse`, `InputChip`, `InputDatePickerFormField`, `InputDecorator`, `LicensePage`, `ListTile`, `Magnifier`, `Material`, `MaterialApp`, `MaterialBanner`, `MaterialButton`, `MenuAcceleratorCallbackBinding`, `MenuAcceleratorLabel`, `MenuAnchor`, `MenuBar`, `MenuItemButton`, `MergeableMaterial`, `NavigationBar`, `NavigationDestination`, `NavigationDrawer`, `NavigationDrawerDestination`, `NavigationIndicator`, `NavigationRail`, `PaginatedDataTable`, `RadioTheme`, `RangeSlider`, `RawChip`, `RawMaterialButton`, `RefreshIndicator`, `ReorderableListView`, `Scaffold`, `ScaffoldMessenger`, `Scrollbar`, `SearchAnchor`, `SearchBar`, `SearchBarTheme`, `SelectableText`, `SelectionArea`, `SimpleDialog`, `SimpleDialogOption`, `Slider`, `SliverAppBar`, `SnackBar`, `SnackBarAction`, `SpellCheckSuggestionsToolbar`, `Stepper`, `SubmenuButton`, `Switch`, `SwitchListTile`, `SwitchTheme`, `Tab`, `TabBar`, `TabBarView`, `TabPageSelector`, `TabPageSelectorIndicator`, `TextField`, `TextMagnifier`, `TextSelectionToolbar`, `TextSelectionToolbarTextButton`, `Theme`, `TimePickerDialog`, `ToggleButtons`, `Tooltip`, `TooltipVisibility`, `UserAccountsDrawerHeader`, `VerticalDivider`, `YearPicker`.

### Tier 1 — Theme overrides (global, once, in `sensus_theme.dart` only)
- `CardThemeData.shape` → `SensusShapes.card`
- `DialogThemeData.shape` → `SensusShapes.dialog`
- `BottomSheetThemeData.shape` → `SensusShapes.sheet`
- `IconThemeData` → `SensusIconSizes.standard`, color `colorScheme.onSurface`

**Rule:** overrides live ONLY in `lib/theme/sensus_theme.dart`. Never override per-widget.

### Tier 2 — Design tokens (NO raw design numbers in UI code)
All design values come from `lib/theme/sensus_tokens.dart` (barrel). See Section 4.

**Rule:** No numeric literals in widget/screen code except structural integers
(indices, `maxLines`, `take(n)`, byte offsets, math). Every spacing, size,
duration, opacity, stroke, elevation, radius, icon size, layout width, or metric
must be a token.

### Tier 3 — Custom composite widgets
Only when M3 primitives cannot express the interaction/layout.
Existing: `NoteCard`, `NoteMasonryGrid`, `ExpandableFab`, `FloatingNoteToolbar`,
`PillSearchBar`, `EditorFormatBar`, `NoteDrawingCanvas`, `FloatingPill`,
`FloatingToolbar`, `EditorContentWidth`, `EmptyNotesView`.

These compose Tier 0/1/2 only. No raw numbers. No new visual primitives.

---

## 2. Hard rules (do not violate)

1. **Native M3 first.** Before creating a custom widget, check if an M3
   component does it. If yes, use it.
2. **Overrides only in `sensus_theme.dart`.**
3. **Every design value is a token.** No raw numbers in UI code.
4. **Custom widgets compose tokens + M3.** Never invent magic numbers.
5. **New token needed?** Add it to the correct class in `lib/theme/`. Do not inline.
6. **No redundant overrides.** Do not set `clipBehavior`, `padding`, `border`,
   `shape`, `elevation`, `color` on a widget if the theme/token already provides it.
7. **Consistent component patterns** (Section 5) must be followed exactly.

---

## 3. Forbidden (do not do these)

- Do NOT use raw numbers for spacing/sizing/duration/opacity/stroke/elevation/radius.
- Do NOT use `Colors.xxx` except `Colors.transparent` (system UI) and content
  colors in data models (`note_color_presets.dart`).
- Do NOT override `shape`, `elevation`, `color`, `clipBehavior` per-widget
  (use theme/tokens).
- Do NOT create a custom widget that duplicates an M3 component's role.
- Do NOT add new files without a clear tier justification.
- Do NOT leave `TODO`/`FIXME`/`HACK`.

---

## 4. Token reference (all values)

Import via `import '../theme/sensus_tokens.dart';` (barrel). All classes below.

### SensusSpacing (8pt grid + half-steps)
`none`=0, `hairline`=1, `xxs`=2, `xs`=4, `sm`=8, `md`=12, `lg`=16,
`xl`=20, `xxl`=24, `xxxl`=32, `huge`=48, `massive`=64, `fabBottom`=88,
`searchFieldGap`=8.

### SensusMotion (durations)
`instant`=0ms, `fast`=180ms, `standard`=200ms, `medium`=220ms,
`moderate`=250ms, `emphasized`=260ms, `slow`=300ms, `slower`=320ms.

### SensusOpacity (alpha)
`transparent`=0, `hairline`=0.08, `faint`=0.10, `subtle`=0.15,
`light`=0.25, `mediumLight`=0.35, `medium`=0.40, `scrim`=0.45,
`half`=0.50, `strong`=0.55, `high`=0.60, `higher`=0.65, `veryHigh`=0.70,
`nearOpaque`=0.85, `almostOpaque`=0.90, `opaque`=1.0.

### SensusStroke (border widths)
`none`=0, `thin`=1.0, `regular`=1.5, `medium`=2.0, `thick`=2.5, `heavy`=3.0.

### SensusElevation
`none`=0, `low`=3, `dragProxy`=8.

### SensusIconSizes
`inline`=14, `compact`=18, `standard`=20, `display`=28, `emptyState`=64.

### SensusShapes
`card` (RoundedRectangle 12), `dialog` (28), `sheet` (top 28),
`cardRadius`, `imageRadius`, `pillRadius` (28), `topOnly`.

### SensusLayout
`editorMaxWidth`=560, `contentMaxWidth`=720, `formMaxWidth`=400,
`bannerMaxWidth`=110, `tableColumnWidth`=130, `drawingPreviewHeight`=110,
`floatingToolbarRightOffset`=84, `bottomSheetHeightFactor`=0.45,
`viewportHeightFactor`=0.70, `minTextBlockHeight`=300,
`toolbarSlideOffset`=1.2.

### SensusMetrics
`floatingBarHeight`=kMinInteractiveDimension, `searchFieldWidth`=140,
`swatchSize`=kMinInteractiveDimension, `swatchBorderSelected`=2.5,
`swatchBorder`=1.5, `canvasSwatchSize`=32, `imagePreviewHeight`=140,
`imagePickerHeight`=100, `recordingIndicatorSize`=12, `brandMarkSize`=28,
`selectionBadgeSize`=22, `dragProxyElevation`=8, `dragProxyScale`=1.02,
`noteLineHeight`=1.5, `previewLineHeight`=1.4, `imageAttachmentHeight`=120,
`searchBarHeight`=56, `imageCacheWidth`=600, `attachmentCacheWidth`=800,
`formImageCacheWidth`=400, `editorImageCacheWidth`=1080,
`storageImageMaxDimension`=1280, `kilobyte`=1024, `secondsPerMinute`=60.

### SensusTheme
`fontFamily`='Google Sans', `lightMonochrome`, `darkMonochrome`,
`createTheme(colorScheme)`.

---

## 5. Component patterns (follow exactly)

### Text inputs (single-line)
Filled pill: `surfaceContainerHigh` + `StadiumBorder` + 8px outer padding +
borderless dense field. Structure:
```
FloatingToolbar-style OR:
Material(color: surfaceContainerHigh, shape: StadiumBorder(), child:
  Padding(horizontal: sm, vertical: sm, child: Row(
    [leading Icon (Padding sm), SizedBox sm, Expanded(TextField border:none contentPadding:zero isDense),
     SizedBox sm, trailing action (Padding sm)])))
```
No per-field `OutlineInputBorder`/`contentPadding` overrides beyond zero.

### Floating toolbars
Use `FloatingToolbar` shell (dimensions, animation, pill decoration). Content is a
`Row` of `IconButton`s with `SensusIconSizes.compact` for close/delete.

### Close / X / delete icons
- Location: RIGHT.
- Size: `SensusIconSizes.compact` (18).
- Number/status immediately to the LEFT of X.
- Font: `labelMedium` + `tabularFigures` + `onSurfaceVariant`.

### Icons
- Standalone icons: use `SensusIconSizes` explicitly.
- Close/delete: compact everywhere.

### Spacing
- All from `SensusSpacing`. No raw numbers.

### Motion
- All durations from `SensusMotion`.

### Opacity
- All alpha from `SensusOpacity`.

### Strokes
- All widths from `SensusStroke`.

### Elevation
- All from `SensusElevation`.

---

## 6. Files an AI may modify

- Widget/screen code in `lib/widgets/`, `lib/screens/`: YES, but must follow tokens + patterns.
- Token classes in `lib/theme/sensus_*.dart`: YES, to add new tokens.
- `lib/theme/sensus_theme.dart`: YES, for Tier 1 overrides only.
- `lib/models/`, `lib/utils/`, `lib/controllers/`: YES for logic, not UI styling.

## 7. Files an AI must NOT modify without explicit instruction

- `pubspec.yaml` (dependencies).
- `android/`, `web/`, `build/`.
- Generated files (`*.g.dart`).

## 8. Verification (run after any change)

```
dart analyze          # must report "No issues found!"
flutter build web     # must succeed
```

No exceptions.
