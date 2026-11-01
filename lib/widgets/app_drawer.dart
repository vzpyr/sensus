import 'package:flutter/material.dart';

import 'package:package_info_plus/package_info_plus.dart';

import '../models/note.dart';
import '../theme/sensus_tokens.dart';

class AppDrawer extends StatelessWidget {
  final NoteFolder selectedFolder;
  final ValueChanged<NoteFolder> onFolderSelected;
  final VoidCallback? onImport;
  final VoidCallback? onExport;
  final VoidCallback? onSyncSettings;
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
    this.onExport,
    this.onSyncSettings,
    this.onLock,
    this.onReset,
    this.allLabels = const [],
    this.selectedLabels = const {},
    this.onToggleLabel,
    this.onClearLabelFilter,
  });

  List<VoidCallback?> get actions => [
    onImport,
    onExport,
    onSyncSettings,
    onLock,
    onReset,
  ];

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
          padding: const EdgeInsets.fromLTRB(
            SensusSpacing.xl,
            SensusSpacing.xl,
            SensusSpacing.lg,
            SensusSpacing.lg,
          ),
          child: Row(
            children: [
              SizedBox.square(
                dimension: SensusSpacing.xxl,
                child: Image.asset('assets/icons/512.png'),
              ),
              const SizedBox(width: SensusSpacing.md),
              Text('Sensus', style: theme.textTheme.titleLarge),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(
              SensusSpacing.xl,
              SensusSpacing.sm,
              SensusSpacing.lg,
              SensusSpacing.sm,
            ),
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
                  opacity: selectedLabels.isNotEmpty ? 1 : 0,
                  duration: Durations.short4,
                  curve: Easing.standard,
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
          for (final label in allLabels)
            CheckboxListTile(
              value: selectedLabels.contains(label),
              title: Text(label),
              secondary: Icon(
                selectedLabels.contains(label)
                    ? Icons.label_rounded
                    : Icons.label_outline_rounded,
              ),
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
          icon: Icon(Icons.download_rounded),
          selectedIcon: Icon(Icons.download_rounded),
          label: Text('Export all'),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.sync_rounded),
          selectedIcon: Icon(Icons.sync_rounded),
          label: Text('Sync settings'),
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
                padding: const EdgeInsets.fromLTRB(
                  SensusSpacing.xl,
                  SensusSpacing.lg,
                  SensusSpacing.lg,
                  SensusSpacing.xl,
                ),
                child: Text('Sensus', style: theme.textTheme.labelMedium),
              );
            }
            final versionText = info.buildNumber.isNotEmpty
                ? 'v${info.version}+${info.buildNumber}'
                : 'v${info.version}';
            return Padding(
              padding: const EdgeInsets.fromLTRB(
                SensusSpacing.xl,
                SensusSpacing.lg,
                SensusSpacing.lg,
                SensusSpacing.xl,
              ),
              child: Text(versionText, style: theme.textTheme.labelMedium),
            );
          },
        ),
      ],
    );
  }
}
