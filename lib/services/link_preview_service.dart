import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../models/link_preview.dart';
import '../utils/link_detector.dart';

class LinkPreviewService {
  static const String _linkPreviewsEnabledKey = 'sensus_link_previews_enabled';
  static final ValueNotifier<bool> previewsEnabled = ValueNotifier<bool>(false);

  final http.Client _client;
  final FlutterSecureStorage _storage;

  LinkPreviewService({http.Client? client, FlutterSecureStorage? storage})
    : _client = client ?? http.Client(),
      _storage = storage ?? const FlutterSecureStorage();

  static Future<bool> init({FlutterSecureStorage? storage}) async {
    try {
      final s = storage ?? const FlutterSecureStorage();
      final value = await s.read(key: _linkPreviewsEnabledKey);
      previewsEnabled.value = value == 'true';
    } catch (_) {
      previewsEnabled.value = false;
    }
    return previewsEnabled.value;
  }

  Future<bool> isEnabled() async {
    return init(storage: _storage);
  }

  Future<void> setEnabled(bool enabled) async {
    previewsEnabled.value = enabled;
    try {
      await _storage.write(
        key: _linkPreviewsEnabledKey,
        value: enabled ? 'true' : 'false',
      );
    } catch (_) {}
  }

  List<String> extractUrls(String text) {
    final urls = <String>[];
    final seen = <String>{};
    for (final link in LinkDetector.findLinks(text)) {
      if (seen.add(link.url)) {
        urls.add(link.url);
      }
    }
    return urls;
  }

  Future<LinkPreview?> fetchMetadata(String url) async {
    if (!previewsEnabled.value) return null;
    if (kIsWeb) {
      return _fetchMetadataViaServer(url);
    }
    try {
      final uri = Uri.parse(url);
      final response = await _client
          .get(
            uri,
            headers: {
              'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
            },
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode != 200) {
        return null;
      }

      final body = utf8.decode(response.bodyBytes, allowMalformed: true);

      final title =
          _extractTag(
            body,
            RegExp(
              r'<meta\s+property=["\x27]og:title["\x27]\s+content=["\x27]([^"\x27]+)["\x27]',
              caseSensitive: false,
            ),
          ) ??
          _extractTag(
            body,
            RegExp(
              r'<meta\s+content=["\x27]([^"\x27]+)["\x27]\s+property=["\x27]og:title["\x27]',
              caseSensitive: false,
            ),
          ) ??
          _extractTag(
            body,
            RegExp(
              r'<meta\s+name=["\x27]twitter:title["\x27]\s+content=["\x27]([^"\x27]+)["\x27]',
              caseSensitive: false,
            ),
          ) ??
          _extractTag(
            body,
            RegExp(r'<title[^>]*>([^<]+)</title>', caseSensitive: false),
          ) ??
          uri.host;

      final description =
          _extractTag(
            body,
            RegExp(
              r'<meta\s+property=["\x27]og:description["\x27]\s+content=["\x27]([^"\x27]+)["\x27]',
              caseSensitive: false,
            ),
          ) ??
          _extractTag(
            body,
            RegExp(
              r'<meta\s+content=["\x27]([^"\x27]+)["\x27]\s+property=["\x27]og:description["\x27]',
              caseSensitive: false,
            ),
          ) ??
          _extractTag(
            body,
            RegExp(
              r'<meta\s+name=["\x27]description["\x27]\s+content=["\x27]([^"\x27]+)["\x27]',
              caseSensitive: false,
            ),
          );

      var imageUrl =
          _extractTag(
            body,
            RegExp(
              r'<meta\s+property=["\x27]og:image["\x27]\s+content=["\x27]([^"\x27]+)["\x27]',
              caseSensitive: false,
            ),
          ) ??
          _extractTag(
            body,
            RegExp(
              r'<meta\s+content=["\x27]([^"\x27]+)["\x27]\s+property=["\x27]og:image["\x27]',
              caseSensitive: false,
            ),
          ) ??
          _extractTag(
            body,
            RegExp(
              r'<meta\s+name=["\x27]twitter:image["\x27]\s+content=["\x27]([^"\x27]+)["\x27]',
              caseSensitive: false,
            ),
          );

      if (imageUrl != null && imageUrl.isNotEmpty) {
        final parsedImg = Uri.tryParse(imageUrl);
        if (parsedImg != null && !parsedImg.hasScheme) {
          imageUrl = uri.resolve(imageUrl).toString();
        }
      }

      var faviconUrl =
          _extractTag(
            body,
            RegExp(
              r'<link\s+[^>]*rel=["\x27](?:shortcut\s+)?icon["\x27][^>]*href=["\x27]([^"\x27]+)["\x27]',
              caseSensitive: false,
            ),
          ) ??
          _extractTag(
            body,
            RegExp(
              r'<link\s+[^>]*href=["\x27]([^"\x27]+)["\x27][^>]*rel=["\x27](?:shortcut\s+)?icon["\x27]',
              caseSensitive: false,
            ),
          ) ??
          _extractTag(
            body,
            RegExp(
              r'<link\s+[^>]*rel=["\x27]apple-touch-icon["\x27][^>]*href=["\x27]([^"\x27]+)["\x27]',
              caseSensitive: false,
            ),
          );

      if (faviconUrl != null && faviconUrl.trim().isNotEmpty) {
        final parsedFav = Uri.tryParse(faviconUrl.trim());
        if (parsedFav != null && !parsedFav.hasScheme) {
          faviconUrl = uri.resolve(faviconUrl.trim()).toString();
        } else {
          faviconUrl = faviconUrl.trim();
        }
      } else {
        faviconUrl = '${uri.scheme}://${uri.host}/favicon.ico';
      }

      final decodedTitle = _decodeEntities(title.trim());
      if (decodedTitle.isEmpty) return null;

      final decodedDesc = description != null
          ? _decodeEntities(description.trim())
          : null;

      return LinkPreview(
        url: url,
        title: decodedTitle,
        description: decodedDesc != null && decodedDesc.isNotEmpty
            ? decodedDesc
            : null,
        imageUrl: imageUrl != null && imageUrl.isNotEmpty ? imageUrl : null,
        faviconUrl: faviconUrl,
      );
    } catch (_) {
      return null;
    }
  }

  Future<LinkPreview?> _fetchMetadataViaServer(String url) async {
    try {
      final endpoint = Uri.base
          .resolve('/api/v1/link-preview')
          .replace(queryParameters: {'url': url});
      final response = await _client
          .get(endpoint)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;
      final data =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final title = (data['title'] as String? ?? '').trim();
      if (title.isEmpty) return null;
      final description = (data['description'] as String? ?? '').trim();
      final imageUrl = (data['imageUrl'] as String? ?? '').trim();
      final faviconUrl = (data['faviconUrl'] as String? ?? '').trim();
      return LinkPreview(
        url: url,
        title: title,
        description: description.isEmpty ? null : description,
        imageUrl: imageUrl.isEmpty ? null : imageUrl,
        faviconUrl: faviconUrl.isEmpty ? null : faviconUrl,
      );
    } catch (_) {
      return null;
    }
  }

  String? _extractTag(String html, RegExp regex) {
    final match = regex.firstMatch(html);
    return match?.group(1);
  }

  String _decodeEntities(String input) {
    return input
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'")
        .replaceAll('&#39;', "'")
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&nbsp;', ' ');
  }
}
