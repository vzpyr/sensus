import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

import 'clipboard_paste_contract.dart';

Future<ClipboardPastePayload?> readClipboardPayload() async =>
    ClipboardPasteBridge.instance.consumePending();

void addClipboardPasteListener(void Function() listener) {
  ClipboardPasteBridge.instance.addListener(listener);
}

void removeClipboardPasteListener(void Function() listener) {
  ClipboardPasteBridge.instance.removeListener(listener);
}

class ClipboardPasteBridge {
  ClipboardPasteBridge._() {
    web.document.addEventListener('paste', _onPaste.toJS, true.toJS);
  }

  static final ClipboardPasteBridge instance = ClipboardPasteBridge._();

  final List<void Function()> _listeners = [];
  _WebPastePayload? _pending;

  ClipboardPastePayload? consumePending() {
    final pending = _pending;
    _pending = null;
    return pending;
  }

  void addListener(void Function() listener) {
    if (!_listeners.contains(listener)) _listeners.add(listener);
  }

  void removeListener(void Function() listener) {
    _listeners.remove(listener);
    if (_listeners.isEmpty) _pending = null;
  }

  void _onPaste(web.Event event) {
    final clipboardEvent = event as web.ClipboardEvent;
    final data = clipboardEvent.clipboardData;
    if (data == null) return;

    final payload = _WebPastePayload();
    final text = data.getData('text/plain');
    payload.text = text.isEmpty ? null : text;

    final files = data.files;
    for (var i = 0; i < files.length; i++) {
      final file = files.item(i);
      if (file == null) continue;
      payload.addFile(
        name: file.name.isEmpty ? null : file.name,
        mimeType: file.type.isEmpty ? null : file.type,
        read: () async {
          final buffer = await file.arrayBuffer().toDart;
          return buffer.toDart.asUint8List();
        },
      );
    }

    if (!payload.hasFiles) {
      final items = data.items;
      for (var i = 0; i < items.length; i++) {
        final item = items[i];
        if (item.kind != 'file') continue;
        final file = item.getAsFile();
        if (file == null) continue;
        payload.addFile(
          name: file.name.isEmpty ? null : file.name,
          mimeType: file.type.isEmpty ? null : file.type,
          read: () async {
            final buffer = await file.arrayBuffer().toDart;
            return buffer.toDart.asUint8List();
          },
        );
      }
    }

    if (!payload.hasFiles) return;
    if (_listeners.isEmpty) return;

    clipboardEvent.preventDefault();
    clipboardEvent.stopImmediatePropagation();
    _pending = payload;
    for (final listener in _listeners) {
      listener();
    }
  }
}

class _WebPastePayload implements ClipboardPastePayload {
  String? text;

  final List<String?> _names = [];
  final List<String?> _mimeTypes = [];
  final List<Future<Uint8List> Function()> _readers = [];

  void addFile({
    required String? name,
    required String? mimeType,
    required Future<Uint8List> Function() read,
  }) {
    _names.add(name);
    _mimeTypes.add(mimeType);
    _readers.add(read);
  }

  @override
  bool get hasFiles => _readers.isNotEmpty;

  @override
  Future<List<ClipboardPastedFile>> get files async {
    final result = <ClipboardPastedFile>[];
    for (var i = 0; i < _readers.length; i++) {
      try {
        final bytes = await _readers[i]();
        if (bytes.isEmpty) continue;
        result.add(
          ClipboardPastedFile(
            bytes: bytes,
            name: _names[i],
            mimeType: _mimeTypes[i],
          ),
        );
      } catch (error) {
        debugPrint('Could not read pasted file: $error');
      }
    }
    return result;
  }
}
