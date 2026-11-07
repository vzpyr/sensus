import 'dart:async';

import '../models/models.dart';
import '../services/link_preview_service.dart';

class EditorLinkPreviewCoordinator {
  final LinkPreviewService service;
  final Map<String, Timer> _timers = {};

  EditorLinkPreviewCoordinator({required this.service});

  void checkPreview({
    required String blockId,
    required String text,
    required NoteBlock currentBlock,
    required void Function(LinkPreview? preview) onApply,
    bool immediate = false,
  }) {
    if (!LinkPreviewService.previewsEnabled.value) return;
    final url = service.extractFirstUrl(text);

    if (url == null) {
      _timers.remove(blockId)?.cancel();
      if (currentBlock.linkPreview != null) {
        onApply(null);
      }
      return;
    }

    if (currentBlock.linkPreview != null &&
        currentBlock.linkPreview!.url == url) {
      return;
    }

    _timers.remove(blockId)?.cancel();

    if (immediate) {
      _fetchAndApply(blockId, url, onApply);
    } else {
      _timers[blockId] = Timer(
        const Duration(milliseconds: 600),
        () => _fetchAndApply(blockId, url, onApply),
      );
    }
  }

  Future<void> _fetchAndApply(
    String blockId,
    String url,
    void Function(LinkPreview? preview) onApply,
  ) async {
    final preview = await service.fetchMetadata(url);
    onApply(preview);
  }

  void cancel(String blockId) {
    _timers.remove(blockId)?.cancel();
  }

  void dispose() {
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
  }
}
