import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/note_color_presets.dart';
import '../utils/image_utils.dart';
import 'note_image_attachment.dart';
import '../theme/sensus_tokens.dart';

class NoteBackgroundBottomSheet extends StatefulWidget {
  final int? selectedColorValue;
  final String? imageBlobId;
  final ValueChanged<int?> onColorSelected;
  final ValueChanged<String> onImageSelected;
  final VoidCallback onImageRemoved;
  final Future<String> Function(Uint8List bytes, {String? mimeType}) storeBlob;
  final ImagePicker? imagePicker;

  const NoteBackgroundBottomSheet({
    super.key,
    required this.selectedColorValue,
    required this.imageBlobId,
    required this.onColorSelected,
    required this.onImageSelected,
    required this.onImageRemoved,
    required this.storeBlob,
    this.imagePicker,
  });

  static Future<void> show({
    required BuildContext context,
    required int? currentColorValue,
    required String? currentImageBlobId,
    required ValueChanged<int?> onColorSelected,
    required ValueChanged<String> onImageSelected,
    required VoidCallback onImageRemoved,
    required Future<String> Function(Uint8List bytes, {String? mimeType})
    storeBlob,
    ImagePicker? imagePicker,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => NoteBackgroundBottomSheet(
        selectedColorValue: currentColorValue,
        imageBlobId: currentImageBlobId,
        onColorSelected: onColorSelected,
        onImageSelected: onImageSelected,
        onImageRemoved: onImageRemoved,
        storeBlob: storeBlob,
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
  late String? _imageBlobId;

  @override
  void initState() {
    super.initState();
    _selectedColorValue = widget.selectedColorValue;
    _imageBlobId = widget.imageBlobId;
  }

  Future<void> _pickImageFromDevice(BuildContext context) async {
    try {
      final picker = widget.imagePicker ?? ImagePicker();
      final file = await picker.pickImage(source: ImageSource.gallery);
      if (file == null) return;
      final bytes = await prepareImageBytes(await file.readAsBytes());
      final mimeType = imageMimeTypeFor(file);
      final blobId = await widget.storeBlob(bytes, mimeType: mimeType);
      setState(() {
        _imageBlobId = blobId;
      });
      widget.onImageSelected(blobId);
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

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: SensusSpacing.xs),
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedColorValue = preset.id == 0 ? null : preset.id;
          });
          widget.onColorSelected(_selectedColorValue);
        },
        customBorder: const CircleBorder(),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: resolvedColor,
            shape: BoxShape.circle,
            border: Border.all(
              color: isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant,
              width: isSelected ? 2.5 : 1,
            ),
          ),
          child: isSelected
              ? Icon(
                  Icons.check,
                  size: 20,
                  color: preset.id == 0
                      ? theme.colorScheme.onSurfaceVariant
                      : (preset.id == 1 || preset.id == 5)
                      ? Colors.black87
                      : Colors.white,
                )
              : (preset.id == 0
                    ? Icon(
                        Icons.format_color_reset_outlined,
                        size: 20,
                        color: theme.colorScheme.onSurfaceVariant,
                      )
                    : null),
        ),
      ),
    );
  }

  Widget _buildImagePlaceholder(BuildContext context) {
    final theme = Theme.of(context);
    final hasImage = _imageBlobId != null && _imageBlobId!.trim().isNotEmpty;

    if (hasImage) {
      return Card.outlined(
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            SizedBox(
              width: double.infinity,
              child: NoteImageAttachment(
                blobId: _imageBlobId!,
                fit: BoxFit.fitWidth,
                cacheWidth: formImageCacheWidth,
              ),
            ),
            Positioned(
              top: SensusSpacing.sm,
              right: SensusSpacing.sm,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton.filledTonal(
                    icon: const Icon(Icons.edit_outlined),
                    tooltip: 'Change image',
                    onPressed: () => _pickImageFromDevice(context),
                  ),
                  const SizedBox(width: SensusSpacing.sm),
                  IconButton.filledTonal(
                    icon: const Icon(Icons.delete_outline_rounded),
                    tooltip: 'Remove image',
                    onPressed: () {
                      setState(() {
                        _imageBlobId = null;
                      });
                      widget.onImageRemoved();
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Card.outlined(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _pickImageFromDevice(context),
        child: Container(
          height: 120,
          width: double.infinity,
          color: theme.colorScheme.surfaceContainerHighest,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.add_photo_alternate_outlined,
                size: 32,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: SensusSpacing.sm),
              Text(
                'Add background image',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          SensusSpacing.lg,
          0,
          SensusSpacing.lg,
          SensusSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Color and background', style: theme.textTheme.titleMedium),
            const SizedBox(height: SensusSpacing.md),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final preset in NoteColorPresets.presets)
                    _buildColorSwatch(
                      context: context,
                      preset: preset,
                      isSelected: preset.id == 0
                          ? _selectedColorValue == null
                          : _selectedColorValue == preset.id,
                    ),
                ],
              ),
            ),
            const SizedBox(height: SensusSpacing.lg),
            _buildImagePlaceholder(context),
          ],
        ),
      ),
    );
  }
}
