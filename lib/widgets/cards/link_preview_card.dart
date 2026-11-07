import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/link_preview.dart';
import '../../services/link_preview_service.dart';
import '../../theme/sensus_tokens.dart';
import '../../utils/search_highlight_helper.dart';

class LinkPreviewCard extends StatelessWidget {
  final LinkPreview preview;
  final VoidCallback? onDismiss;
  final VoidCallback? onTap;
  final String? searchQuery;
  final TextRange? activeTitleMatch;
  final TextRange? activeUrlMatch;
  final TextRange? activeDescMatch;

  const LinkPreviewCard({
    super.key,
    required this.preview,
    this.onDismiss,
    this.onTap,
    this.searchQuery,
    this.activeTitleMatch,
    this.activeUrlMatch,
    this.activeDescMatch,
  });

  Future<void> _handleTap() async {
    if (onTap != null) {
      onTap!();
      return;
    }
    final uri = Uri.tryParse(preview.url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!LinkPreviewService.previewsEnabled.value) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final host = Uri.tryParse(preview.url)?.host ?? preview.url;

    return Card(
      clipBehavior: Clip.antiAlias,
      color: theme.colorScheme.surfaceContainerLow,
      child: InkWell(
        onTap: _handleTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (preview.imageUrl != null && preview.imageUrl!.isNotEmpty)
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.network(
                  preview.imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(SensusSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            ClipOval(
                              child: SizedBox(
                                width: SensusSpacing.lg,
                                height: SensusSpacing.lg,
                                child:
                                    preview.faviconUrl != null &&
                                        preview.faviconUrl!.isNotEmpty
                                    ? Image.network(
                                        preview.faviconUrl!,
                                        width: SensusSpacing.lg,
                                        height: SensusSpacing.lg,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => FittedBox(
                                          child: Icon(
                                            Icons.public_rounded,
                                            color: theme.colorScheme.primary,
                                          ),
                                        ),
                                      )
                                    : FittedBox(
                                        child: Icon(
                                          Icons.public_rounded,
                                          color: theme.colorScheme.primary,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(width: SensusSpacing.xs),
                            Expanded(
                              child: SearchHighlightedText(
                                text: host,
                                searchQuery: searchQuery ?? '',
                                activeRange: activeUrlMatch,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SensusSpacing.xs),
                        SearchHighlightedText(
                          text: preview.title,
                          searchQuery: searchQuery ?? '',
                          activeRange: activeTitleMatch,
                          style: theme.textTheme.titleSmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (preview.description != null &&
                            preview.description!.isNotEmpty) ...[
                          const SizedBox(height: SensusSpacing.xs),
                          SearchHighlightedText(
                            text: preview.description!,
                            searchQuery: searchQuery ?? '',
                            activeRange: activeDescMatch,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (onDismiss != null)
                    IconButton(
                      tooltip: 'Dismiss preview',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: onDismiss,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
