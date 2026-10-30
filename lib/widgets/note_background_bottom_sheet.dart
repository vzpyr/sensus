import 'dart:convert';

import 'package:flutter/material.dart';


import 'package:image_picker/image_picker.dart';

import '../models/note_color_presets.dart';
import '../utils/image_utils.dart';
import 'note_image_attachment.dart';
import '../theme/sensus_tokens.dart';

class NoteBackgroundBottomSheet extends StatefulWidget {
  final int? selectedColorValue;
  final String? imageUrl;
  final ValueChanged<int?> onColorSelected;
  final ValueChanged<String> onImageSelected;
  final VoidCallback onImageRemoved;
  final ImagePicker? imagePicker;

  const NoteBackgroundBottomSheet({
    super.key,
    required this.selectedColorValue,
    required this.imageUrl,
    required this.onColorSelected,
    required this.onImageSelected,
    required this.onImageRemoved,
    this.imagePicker,
  });

  static Future<void> show({
    required BuildContext context,
    required int? currentColorValue,
    required String? currentImageUrl,
    required ValueChanged<int?> onColorSelected,
    required ValueChanged<String> onImageSelected,
    required VoidCallback onImageRemoved,
    ImagePicker? imagePicker,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => NoteBackgroundBottomSheet(
        selectedColorValue: currentColorValue,
        imageUrl: currentImageUrl,
        onColorSelected: onColorSelected,
        onImageSelected: onImageSelected,
        onImageRemoved: onImageRemoved,
        imagePicker: imagePicker,
      ),
    );
  }

  @override
  State<NoteBackgroundBottomSheet> createState() =>
      _NoteBackgroundBottomSheetState();
}

class _NoteBackgroundBottomSheetState extends State<NoteBackgroundBottomSheet> {
  late int? _selectedColorValue;
  late String? _imageUrl;

  @override
  void initState() {
    super.initState();
    _selectedColorValue = widget.selectedColorValue;
    _imageUrl = widget.imageUrl;
  }

  Future<void> _pickImageFromDevice(BuildContext context) async {
    try {
      final picker = widget.imagePicker ?? ImagePicker();
      final file = await picker.pickImage(source: ImageSource.gallery);
      if (file == null) return;
      final bytes = await prepareImageBytes(await file.readAsBytes());
      final dataUri =
          'data:${imageMimeTypeFor(file)};base64,${base64Encode(bytes)}';
      setState(() {
        _imageUrl = dataUri;
      });
      widget.onImageSelected(dataUri);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not add image: $error')));
      }
    }
  }

  Widget _buildColorSwatch({
    required BuildContext context,
    required NoteColorPreset preset,
    required bool isSelected,
  }) {
    final theme = Theme.of(context);
    final resolvedColor = preset.id == 0
        ? theme.colorScheme.surfaceContainerHighest
        : NoteColorPresets.resolveColor(preset.id, theme.brightness)!;

    return Tooltip(
      message: preset.name,
      child: InkWell(
        onTap: () {
          final newColor = preset.id == 0 ? null : preset.id;
          setState(() {
            _selectedColorValue = newColor;
          });
          widget.onColorSelected(newColor);
        },
        customBorder: const CircleBorder(),
        child: Container(
          width: SensusMetrics.swatchSize,
          height: SensusMetrics.swatchSize,
          decoration: BoxDecoration(
            color: resolvedColor,
            shape: BoxShape.circle,
            border: Border.all(
              color: isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant,
              width: isSelected ? SensusStroke.thick : SensusStroke.thin,
            ),
          ),
          child: isSelected
              ? Icon(
                  Icons.check_rounded,
                  size: SensusIconSizes.standard,
                  color: preset.id == 0
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurface,
                )
              : (preset.id == 0
                    ? Icon(
                        Icons.format_color_reset_outlined,
                        size: SensusIconSizes.standard,
                        color: theme.colorScheme.outline,
                      )
                    : null),
        ),
      ),
    );
  }

  Widget _buildImagePlaceholder(BuildContext context) {
    final theme = Theme.of(context);
    final hasImage = _imageUrl != null && _imageUrl!.trim().isNotEmpty;

    if (hasImage) {
      return Card.outlined(
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: SensusMetrics.imagePreviewHeight,
          child: Stack(
            fit: StackFit.expand,
            children: [
              NoteImageAttachment(
                imageUrl: _imageUrl!,
                fit: BoxFit.cover,
                cacheWidth: SensusMetrics.formImageCacheWidth,
              ),
              Positioned(
                top: SensusSpacing.sm,
                right: SensusSpacing.sm,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton.filledTonal(
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: SensusIconSizes.compact,
                      ),
                      tooltip: 'Change image',
                      onPressed: () => _pickImageFromDevice(context),
                    ),
                    const SizedBox(width: SensusSpacing.sm),
                    IconButton.filledTonal(
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: SensusIconSizes.compact,
                      ),
                      tooltip: 'Remove image',
                      onPressed: () {
                        setState(() {
                          _imageUrl = null;
                        });
                        widget.onImageRemoved();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        Expanded(
          child: Card.outlined(
            color: theme.colorScheme.surfaceContainerHighest,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: const ValueKey('pick_image_device'),
              onTap: () => _pickImageFromDevice(context),
              child: Container(
                height: SensusMetrics.imagePickerHeight,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: SensusSpacing.md),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.photo_library_outlined,
                      size: SensusIconSizes.display,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: SensusSpacing.sm),
                    Text(
                      'Choose image',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentSelectedId = _selectedColorValue ?? 0;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(SensusSpacing.xl, SensusSpacing.sm, SensusSpacing.xl, SensusSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Color & Background', style: theme.textTheme.titleMedium),
            const SizedBox(height: SensusSpacing.lg),
            Text(
              'Color',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
            const SizedBox(height: SensusSpacing.md),
            SizedBox(
              height: SensusMetrics.swatchSize,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.zero,
                itemCount: NoteColorPresets.presets.length,
                separatorBuilder: (_, _) => const SizedBox(width: SensusSpacing.sm),
                itemBuilder: (context, index) {
                  final preset = NoteColorPresets.presets[index];
                  return _buildColorSwatch(
                    context: context,
                    preset: preset,
                    isSelected: preset.id == currentSelectedId,
                  );
                },
              ),
            ),
            const SizedBox(height: SensusSpacing.xxl),
            Text(
              'Image',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
            const SizedBox(height: SensusSpacing.md),
            _buildImagePlaceholder(context),
          ],
        ),
      ),
    );
  }
}
