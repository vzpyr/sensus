import 'package:flutter/material.dart';

import '../theme/sensus_metrics.dart';

import 'package:package_info_plus/package_info_plus.dart';

import '../models/note.dart';

class AppDrawer extends StatelessWidget {
  final NoteFolder selectedFolder;
  final ValueChanged<NoteFolder> onFolderSelected;
  final VoidCallback? onImport;
  final VoidCallback? onLock;
  final VoidCallback? onReset;
  final List<String> allLabels;
  final Set<String> selectedLabels;
  final ValueChanged<String>? onToggleLabel;
  final VoidCallback? onClearLabelFilter;

  const AppDrawer({
    super.key,
    required this.selectedFolder,
    required this.onFolderSelected,
    this.onImport,
    this.onLock,
    this.onReset,
    this.allLabels = const [],
    this.selectedLabels = const {},
    this.onToggleLabel,
    this.onClearLabelFilter,
  });

  List<VoidCallback?> get actions => [onImport, onLock, onReset];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return NavigationDrawer(
      selectedIndex: selectedFolder.index,
      onDestinationSelected: (index) {
        const folders = NoteFolder.values;
        if (index < folders.length) {
          onFolderSelected(folders[index]);
          return;
        }
        final offset = index - folders.length;
        if (offset >= 0 && offset < actions.length) {
          actions[offset]?.call();
        }
      },
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 16, 16),
          child: Row(
            children: [
              Image.asset(
                'assets/icons/512.png',
                width: SensusMetrics.brandMarkSize,
                height: SensusMetrics.brandMarkSize,
              ),
              const SizedBox(width: 12),
              Text('sensus', style: theme.textTheme.titleLarge),
            ],
          ),
        ),
        for (final folder in NoteFolder.values)
          NavigationDrawerDestination(
            icon: Icon(folder.icon),
            selectedIcon: Icon(folder.icon),
            label: Text(folder.label),
          ),
        if (allLabels.isNotEmpty) ...[
          const Divider(),
          SizedBox(
            height: SensusMetrics.floatingBarHeight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 16, 0),
              child: Row(
                children: [
                  Text(
                    'Labels',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  AnimatedOpacity(
                    opacity: selectedLabels.isNotEmpty ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.fastOutSlowIn,
                    child: IgnorePointer(
                      ignoring: selectedLabels.isEmpty,
                      child: TextButton(
                        onPressed: onClearLabelFilter,
                        child: const Text('Clear'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          for (final label in allLabels)
            CheckboxListTile(
              value: selectedLabels.contains(label),
              title: Text(label),
              secondary: Icon(
                selectedLabels.contains(label)
                    ? Icons.label_rounded
                    : Icons.label_outline_rounded,
              ),
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              onChanged: (_) => onToggleLabel?.call(label),
            ),
        ],
        const Divider(),
        const NavigationDrawerDestination(
          icon: Icon(Icons.upload_file_outlined),
          selectedIcon: Icon(Icons.upload_file_rounded),
          label: Text('Import'),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.lock_outline_rounded),
          selectedIcon: Icon(Icons.lock_rounded),
          label: Text('Lock vault'),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.restart_alt_rounded),
          selectedIcon: Icon(Icons.restart_alt_rounded),
          label: Text('Reset vault'),
        ),
        FutureBuilder<PackageInfo>(
          future: PackageInfo.fromPlatform(),
          builder: (context, snapshot) {
            final info = snapshot.data;
            if (info == null) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 16, 24),
                child: Text('sensus', style: theme.textTheme.labelMedium),
              );
            }
            final versionText = info.buildNumber.isNotEmpty
                ? 'v${info.version}+${info.buildNumber}'
                : 'v${info.version}';
            return Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 16, 24),
              child: Text(versionText, style: theme.textTheme.labelMedium),
            );
          },
        ),
      ],
    );
  }
}
