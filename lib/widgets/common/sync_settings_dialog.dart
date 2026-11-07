import 'package:flutter/material.dart';

import '../../database/app_database.dart';
import '../../services/sync_service.dart';
import '../../theme/sensus_tokens.dart';

class SyncSettingsDialog extends StatefulWidget {
  final SyncService syncService;
  final AppDatabase database;

  const SyncSettingsDialog({
    super.key,
    required this.syncService,
    required this.database,
  });

  static Future<void> show({
    required BuildContext context,
    required SyncService syncService,
    required AppDatabase database,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) =>
          SyncSettingsDialog(syncService: syncService, database: database),
    );
  }

  @override
  State<SyncSettingsDialog> createState() => _SyncSettingsDialogState();
}

class _SyncSettingsDialogState extends State<SyncSettingsDialog> {
  final TextEditingController _urlController = TextEditingController();
  final TextEditingController _tokenController = TextEditingController();
  bool _isEnabled = false;
  bool _isLoading = true;
  bool _obscureToken = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    widget.syncService.addListener(_onSyncChanged);
  }

  @override
  void dispose() {
    widget.syncService.removeListener(_onSyncChanged);
    _urlController.dispose();
    _tokenController.dispose();
    super.dispose();
  }

  void _onSyncChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _loadSettings() async {
    final settings = await widget.database.getSyncSettings();
    if (!mounted) return;
    setState(() {
      if (settings != null) {
        _urlController.text = settings.serverUrl;
        _tokenController.text = settings.serverToken;
        _isEnabled = settings.isEnabled;
      }
      _isLoading = false;
    });
  }

  Future<void> _saveAndApply() async {
    await widget.syncService.configure(
      serverUrl: _urlController.text,
      serverToken: _tokenController.text,
      isEnabled: _isEnabled,
    );
  }

  String _formatStatus() {
    switch (widget.syncService.state) {
      case SyncState.syncing:
        return 'Syncing';
      case SyncState.idle:
        return 'Synced';
      case SyncState.error:
        final err = widget.syncService.errorMessage;
        return err != null && err.isNotEmpty
            ? 'Sync error: $err'
            : 'Sync error';
      case SyncState.unconfigured:
        return 'Sync disabled';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isLoading) {
      return const AlertDialog(
        content: Center(child: CircularProgressIndicator()),
      );
    }

    return AlertDialog(
      title: const Text('Sync settings'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile(
              title: const Text('Enable sync'),
              value: _isEnabled,
              onChanged: (val) {
                setState(() {
                  _isEnabled = val;
                });
              },
            ),
            const SizedBox(height: SensusSpacing.md),
            TextField(
              controller: _urlController,
              decoration: const InputDecoration(
                labelText: 'Server URL',
                hintText: 'https://sync.example.com',
                prefixIcon: Icon(Icons.dns_outlined),
              ),
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: SensusSpacing.md),
            TextField(
              controller: _tokenController,
              obscureText: _obscureToken,
              decoration: InputDecoration(
                labelText: 'Auth token',
                prefixIcon: const Icon(Icons.key_outlined),
                suffixIcon: IconButton(
                  tooltip: _obscureToken ? 'Show token' : 'Hide token',
                  icon: Icon(
                    _obscureToken
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscureToken = !_obscureToken;
                    });
                  },
                ),
              ),
            ),
            const SizedBox(height: SensusSpacing.lg),
            Text(
              _formatStatus(),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: widget.syncService.state == SyncState.error
                    ? theme.colorScheme.error
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      actions: [
        if (_isEnabled && widget.syncService.state != SyncState.syncing)
          TextButton(
            onPressed: () async {
              await _saveAndApply();
              await widget.syncService.syncNow(force: true);
            },
            child: const Text('Sync now'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            await _saveAndApply();
            if (context.mounted) {
              Navigator.of(context).pop();
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
