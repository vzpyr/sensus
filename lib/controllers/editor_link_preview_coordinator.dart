import 'dart:async';

import '../models/models.dart';
import '../services/link_preview_service.dart';

class EditorLinkPreviewCoordinator {
  final LinkPreviewService service;
  final Map<String, Timer> _timers = {};
  final Map<String, int> _generations = {};
  final Map<String, Future<LinkPreview?>> _inFlight = {};

  EditorLinkPreviewCoordinator({required this.service});

  void checkPreview({
    required String blockId,
    required String text,
    required NoteBlock currentBlock,
    required void Function(List<LinkPreview> previews) onApply,
    bool immediate = false,
  }) {
    if (!LinkPreviewService.previewsEnabled.value) return;

    final generation = (_generations[blockId] ?? 0) + 1;
    _generations[blockId] = generation;
    _cancelTimer(blockId);

    final urls = service.extractUrls(text);
    final current = currentBlock.linkPreviews;

    if (urls.isEmpty) {
      if (current.isNotEmpty) onApply(const []);
      return;
    }

    final existingByUrl = <String, LinkPreview>{
      for (final preview in current) preview.url: preview,
    };
    final missing = [
      for (final url in urls)
        if (!existingByUrl.containsKey(url)) url,
    ];

    if (missing.isEmpty) {
      final next = [for (final url in urls) existingByUrl[url]!];
      if (!_samePreviews(next, current)) onApply(next);
      return;
    }

    void run() {
      _fetchAndApply(
        blockId: blockId,
        urls: urls,
        existingByUrl: existingByUrl,
        current: current,
        generation: generation,
        onApply: onApply,
      );
    }

    if (immediate) {
      run();
    } else {
      _timers[blockId] = Timer(const Duration(milliseconds: 600), run);
    }
  }

  Future<void> _fetchAndApply({
    required String blockId,
    required List<String> urls,
    required Map<String, LinkPreview> existingByUrl,
    required List<LinkPreview> current,
    required int generation,
    required void Function(List<LinkPreview> previews) onApply,
  }) async {
    final fetched = <String, LinkPreview?>{};
    await Future.wait([
      for (final url in urls)
        if (!existingByUrl.containsKey(url))
          _fetch(url).then((preview) {
            fetched[url] = preview;
          }),
    ]);

    if (_generations[blockId] != generation) return;

    final next = <LinkPreview>[
      for (final url in urls)
        if (existingByUrl[url] != null)
          existingByUrl[url]!
        else if (fetched[url] != null)
          fetched[url]!,
    ];

    if (!_samePreviews(next, current)) {
      onApply(next);
    }
  }

  Future<LinkPreview?> _fetch(String url) {
    final pending = _inFlight[url];
    if (pending != null) return pending;

    final future = service.fetchMetadata(url);
    _inFlight[url] = future;
    future.whenComplete(() {
      if (identical(_inFlight[url], future)) {
        _inFlight.remove(url);
      }
    });
    return future;
  }

  bool _samePreviews(List<LinkPreview> a, List<LinkPreview> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _cancelTimer(String blockId) {
    _timers.remove(blockId)?.cancel();
  }

  void cancel(String blockId) {
    _cancelTimer(blockId);
    _generations[blockId] = (_generations[blockId] ?? 0) + 1;
  }

  void dispose() {
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
    _generations.clear();
    _inFlight.clear();
  }
}
