import 'package:flutter/material.dart';

import '../repositories/encrypted_notes_repository.dart';
import '../repositories/notes_repository.dart';
import '../services/biometric_auth_service.dart';
import '../services/link_preview_service.dart';
import '../services/snack_bar_settings.dart';
import '../services/sync_service.dart';
import '../services/theme_settings.dart';
import '../services/trash_auto_delete_service.dart';
import '../theme/sensus_tokens.dart';
import '../widgets/common/sensus_snack_bar.dart';

class SettingsScreen extends StatefulWidget {
  final NotesRepository repository;
  final BiometricAuthService biometricAuthService;
  final LinkPreviewService linkPreviewService;

  SettingsScreen({
    super.key,
    required this.repository,
    BiometricAuthService? biometricAuthService,
    LinkPreviewService? linkPreviewService,
  }) : biometricAuthService = biometricAuthService ?? BiometricAuthService(),
       linkPreviewService = linkPreviewService ?? LinkPreviewService();

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _syncUrlController = TextEditingController();
  final TextEditingController _syncTokenController = TextEditingController();

  bool _isLoading = true;
  bool _isDeviceSupported = false;
  bool _canAuthenticate = false;
  bool _isBiometricEnabled = false;
  bool _linkPreviewsEnabled = false;
  bool _syncEnabled = false;
  bool _obscureToken = true;
  ThemeMode _themeMode = ThemeSettings.defaultThemeMode;
  bool _trashAutoDeleteEnabled = false;
  TrashRetention _trashRetention = TrashAutoDeleteSettings.defaultRetention;
  bool _autoDismissSnackBars = false;
  int _snackBarDurationSeconds = SnackBarSettings.defaultDurationSeconds;
  int _autoDownloadThreshold = 10 * 1024 * 1024;
  int _maxCacheBytes = 1024 * 1024 * 1024;
  int _mediaCacheBytes = 0;

  SyncService? get _syncService {
    final repo = widget.repository;
    if (repo is EncryptedNotesRepository) {
      return repo.syncService;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _initSettings();
    _syncService?.addListener(_onSyncChanged);
  }

  @override
  void dispose() {
    _syncService?.removeListener(_onSyncChanged);
    _syncUrlController.dispose();
    _syncTokenController.dispose();
    super.dispose();
  }

  void _onSyncChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _initSettings() async {
    final supported = await widget.biometricAuthService.isDeviceSupported();
    final canAuth = await widget.biometricAuthService.canAuthenticate();
    final biometricEnabled = await widget.biometricAuthService
        .isBiometricUnlockEnabled();
    final previewsEnabled = await widget.linkPreviewService.isEnabled();
    await TrashAutoDeleteSettings.init();
    await SnackBarSettings.init();
    await ThemeSettings.init();

    var autoDownload = 10 * 1024 * 1024;
    var maxCache = 1024 * 1024 * 1024;
    final repo = widget.repository;
    if (repo is EncryptedNotesRepository) {
      final syncSettings = await repo.database.getSyncSettings();
      if (syncSettings != null) {
        _syncUrlController.text = syncSettings.serverUrl;
        _syncTokenController.text = syncSettings.serverToken;
        _syncEnabled = syncSettings.isEnabled;
        autoDownload = syncSettings.autoDownloadThresholdBytes;
        maxCache = syncSettings.maxCacheBytes;
      }
    }
    final cacheUsage = await widget.repository.getMediaCacheUsage();

    if (!mounted) return;
    setState(() {
      _isDeviceSupported = supported;
      _canAuthenticate = canAuth;
      _isBiometricEnabled = biometricEnabled;
      _linkPreviewsEnabled = previewsEnabled;
      _themeMode = ThemeSettings.themeMode.value;
      _trashAutoDeleteEnabled = TrashAutoDeleteSettings.enabled.value;
      _trashRetention = TrashAutoDeleteSettings.retention.value;
      _autoDismissSnackBars = SnackBarSettings.autoDismiss.value;
      _snackBarDurationSeconds = SnackBarSettings.durationSeconds.value;
      _autoDownloadThreshold = autoDownload;
      _maxCacheBytes = maxCache;
      _mediaCacheBytes = cacheUsage;
      _isLoading = false;
    });
  }

  Future<void> _onAutoDownloadThresholdChanged(int? value) async {
    if (value == null) return;
    setState(() {
      _autoDownloadThreshold = value;
    });
    await _syncService?.updateStorageSettings(
      autoDownloadThresholdBytes: value,
    );
  }

  Future<void> _onMaxCacheLimitChanged(int? value) async {
    if (value == null) return;
    setState(() {
      _maxCacheBytes = value;
    });
    await _syncService?.updateStorageSettings(maxCacheBytes: value);
    final usage = await widget.repository.getMediaCacheUsage();
    if (!mounted) return;
    setState(() {
      _mediaCacheBytes = usage;
    });
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      final kb = bytes / 1024;
      return '${kb < 10 ? kb.toStringAsFixed(1) : kb.toStringAsFixed(0)} kB';
    }
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  Future<void> _confirmClearMediaCache() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear media cache?'),
        content: const Text(
          'This will remove downloaded media from this device. Files will remain stored on your server and can be downloaded again when needed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear cache'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await widget.repository.clearMediaCache();
      final newUsage = await widget.repository.getMediaCacheUsage();
      if (!mounted) return;
      setState(() {
        _mediaCacheBytes = newUsage;
      });
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context)
          .showSnackBar(SensusSnackBar(content: Text('Media cache cleared')));
    }
  }

  Future<void> _onBiometricToggled(bool value) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();

    if (value) {
      final success = await widget.biometricAuthService.authenticate(
        localizedReason: 'Authenticate to enable biometric unlock',
      );
      if (!mounted) return;

      if (!success) {
        messenger.showSnackBar(
          SensusSnackBar(content: Text('Biometric authentication failed')),
        );
        return;
      }

      final repo = widget.repository;
      if (repo is EncryptedNotesRepository) {
        final keyBytes = await repo.secretKey.extractBytes();
        await widget.biometricAuthService.storeVaultKeyBytes(keyBytes);
        if (!mounted) return;
        setState(() {
          _isBiometricEnabled = true;
        });
        messenger.showSnackBar(
          SensusSnackBar(content: Text('Biometric unlock enabled')),
        );
      }
    } else {
      await widget.biometricAuthService.clearStoredVaultKey();
      if (!mounted) return;
      setState(() {
        _isBiometricEnabled = false;
      });
      messenger.showSnackBar(
        SensusSnackBar(content: Text('Biometric unlock disabled')),
      );
    }
  }

  Future<void> _onLinkPreviewsToggled(bool value) async {
    setState(() {
      _linkPreviewsEnabled = value;
    });
    await widget.linkPreviewService.setEnabled(value);
  }

  Future<void> _onTrashAutoDeleteToggled(bool value) async {
    setState(() {
      _trashAutoDeleteEnabled = value;
    });
    await TrashAutoDeleteSettings.setEnabled(value);
    if (value) {
      await TrashAutoDeleteService.run(widget.repository);
    }
  }

  Future<void> _onTrashRetentionChanged(TrashRetention value) async {
    setState(() {
      _trashRetention = value;
    });
    await TrashAutoDeleteSettings.setRetention(value);
    await TrashAutoDeleteService.run(widget.repository);
  }

  Future<void> _onThemeModeChanged(ThemeMode? value) async {
    if (value == null) return;
    setState(() {
      _themeMode = value;
    });
    await ThemeSettings.setThemeMode(value);
  }

  Future<void> _onAutoDismissSnackBarsToggled(bool value) async {
    setState(() {
      _autoDismissSnackBars = value;
    });
    await SnackBarSettings.setAutoDismiss(value);
  }

  Future<void> _onSnackBarDurationChanged(int? value) async {
    if (value == null) return;
    setState(() {
      _snackBarDurationSeconds = value;
    });
    await SnackBarSettings.setDurationSeconds(value);
  }

  Future<void> _testBiometrics() async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();

    final success = await widget.biometricAuthService.authenticate(
      localizedReason: 'Authenticate to test biometric authentication',
    );
    if (!mounted) return;

    messenger.showSnackBar(
      SensusSnackBar(
        content: Text(
          success
              ? 'Biometric authentication succeeded'
              : 'Biometric authentication failed',
        ),
      ),
    );
  }

  Future<void> _saveSyncSettings() async {
    final service = _syncService;
    if (service == null) return;

    await service.configure(
      serverUrl: _syncUrlController.text,
      serverToken: _syncTokenController.text,
      isEnabled: _syncEnabled,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context)
        .showSnackBar(SensusSnackBar(content: Text('Sync settings saved')));
  }

  Future<void> _syncNow() async {
    await _saveSyncSettings();
    await _syncService?.syncNow(force: true);
  }

  String _formatSyncStatus() {
    final service = _syncService;
    if (service == null) return 'Sync disabled';

    switch (service.state) {
      case SyncState.syncing:
        return 'Syncing';
      case SyncState.idle:
        return 'Synced';
      case SyncState.error:
        final err = service.errorMessage;
        return err != null && err.isNotEmpty
            ? 'Sync error: $err'
            : 'Sync error';
      case SyncState.unconfigured:
        return 'Sync disabled';
    }
  }

  Widget _buildBiometricSubtitle() {
    if (!_isDeviceSupported) {
      return const Text('Not supported on this device');
    }
    if (!_canAuthenticate) {
      return const Text('No biometrics enrolled');
    }
    if (_isBiometricEnabled) {
      return const Text('Unlock your vault using biometrics');
    }
    return const Text('Use biometrics to unlock your vault');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final canToggleBiometrics =
        _isDeviceSupported &&
        _canAuthenticate &&
        widget.repository is EncryptedNotesRepository;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: SensusBreakpoints.compactMaxWidth,
            ),
            child: ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    SensusSpacing.lg,
                    SensusSpacing.lg,
                    SensusSpacing.lg,
                    SensusSpacing.sm,
                  ),
                  child: Text(
                    'Appearance',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.brightness_6_outlined),
                  title: const Text('Theme'),
                  subtitle: const Text(
                    'Follow the system setting or choose a mode',
                  ),
                  trailing: DropdownButton<ThemeMode>(
                    value: _themeMode,
                    onChanged: _onThemeModeChanged,
                    items: ThemeMode.values
                        .map(
                          (value) => DropdownMenuItem<ThemeMode>(
                            value: value,
                            child: Text(ThemeSettings.labelFor(value)),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    SensusSpacing.lg,
                    SensusSpacing.lg,
                    SensusSpacing.lg,
                    SensusSpacing.sm,
                  ),
                  child: Text(
                    'Security',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.fingerprint_rounded),
                  title: const Text('Biometric unlock'),
                  subtitle: _buildBiometricSubtitle(),
                  value: _isBiometricEnabled,
                  onChanged: canToggleBiometrics ? _onBiometricToggled : null,
                ),
                ListTile(
                  leading: const Icon(Icons.security_rounded),
                  title: const Text('Test biometric authentication'),
                  subtitle: const Text(
                    'Verify biometric authentication works on this device',
                  ),
                  enabled: _isDeviceSupported && _canAuthenticate,
                  onTap: _testBiometrics,
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    SensusSpacing.lg,
                    SensusSpacing.lg,
                    SensusSpacing.lg,
                    SensusSpacing.sm,
                  ),
                  child: Text(
                    'Privacy',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.link_rounded),
                  title: const Text('Link previews'),
                  subtitle: const Text('Fetch web previews for links in notes'),
                  value: _linkPreviewsEnabled,
                  onChanged: _onLinkPreviewsToggled,
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.delete_outline_rounded),
                  title: const Text('Auto-delete trash'),
                  subtitle: const Text(
                    'Permanently delete trashed notes after a set time',
                  ),
                  value: _trashAutoDeleteEnabled,
                  onChanged: _onTrashAutoDeleteToggled,
                ),
                if (_trashAutoDeleteEnabled)
                  ListTile(
                    leading: const Icon(Icons.schedule_rounded),
                    title: const Text('Delete after'),
                    trailing: DropdownButton<TrashRetention>(
                      value: _trashRetention,
                      onChanged: (value) {
                        if (value != null) {
                          _onTrashRetentionChanged(value);
                        }
                      },
                      items: TrashRetention.values
                          .map(
                            (value) => DropdownMenuItem<TrashRetention>(
                              value: value,
                              child: Text(value.label),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    SensusSpacing.lg,
                    SensusSpacing.lg,
                    SensusSpacing.lg,
                    SensusSpacing.sm,
                  ),
                  child: Text(
                    'Notifications',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Auto-dismiss snackbars'),
                  subtitle: const Text(
                    'Hide snackbars automatically after a set time',
                  ),
                  value: _autoDismissSnackBars,
                  onChanged: _onAutoDismissSnackBarsToggled,
                ),
                if (_autoDismissSnackBars)
                  ListTile(
                    leading: const Icon(Icons.timer_outlined),
                    title: const Text('Dismiss after'),
                    trailing: DropdownButton<int>(
                      value: _snackBarDurationSeconds,
                      onChanged: _onSnackBarDurationChanged,
                      items: SnackBarSettings.durationOptions
                          .map(
                            (value) => DropdownMenuItem<int>(
                              value: value,
                              child: Text('$value seconds'),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    SensusSpacing.lg,
                    SensusSpacing.lg,
                    SensusSpacing.lg,
                    SensusSpacing.sm,
                  ),
                  child: Text(
                    'Sync',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.sync_rounded),
                  title: const Text('Enable sync'),
                  value: _syncEnabled,
                  onChanged: (val) {
                    setState(() {
                      _syncEnabled = val;
                    });
                  },
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    SensusSpacing.lg,
                    SensusSpacing.sm,
                    SensusSpacing.lg,
                    SensusSpacing.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _syncUrlController,
                        decoration: const InputDecoration(
                          labelText: 'Server URL',
                          hintText: 'https://sync.example.com',
                          prefixIcon: Icon(Icons.dns_outlined),
                        ),
                        keyboardType: TextInputType.url,
                      ),
                      const SizedBox(height: SensusSpacing.md),
                      TextField(
                        controller: _syncTokenController,
                        obscureText: _obscureToken,
                        decoration: InputDecoration(
                          labelText: 'Auth token',
                          prefixIcon: const Icon(Icons.key_outlined),
                          suffixIcon: IconButton(
                            tooltip: _obscureToken
                                ? 'Show token'
                                : 'Hide token',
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
                      const SizedBox(height: SensusSpacing.md),
                      Text(
                        _formatSyncStatus(),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: _syncService?.state == SyncState.error
                              ? theme.colorScheme.error
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: SensusSpacing.md),
                      Row(
                        children: [
                          FilledButton(
                            onPressed: _saveSyncSettings,
                            child: const Text('Save'),
                          ),
                          if (_syncEnabled &&
                              _syncService?.state != SyncState.syncing) ...[
                            const SizedBox(width: SensusSpacing.sm),
                            TextButton(
                              onPressed: _syncNow,
                              child: const Text('Sync now'),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    SensusSpacing.lg,
                    SensusSpacing.lg,
                    SensusSpacing.lg,
                    SensusSpacing.sm,
                  ),
                  child: Text(
                    'Storage and media',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.cloud_download_outlined),
                  title: const Text('Auto-download media'),
                  subtitle: const Text(
                    'Download media automatically during sync',
                  ),
                  trailing: DropdownButton<int>(
                    value: _autoDownloadThreshold,
                    onChanged: _onAutoDownloadThresholdChanged,
                    items: const [
                      DropdownMenuItem(value: 0, child: Text('Never')),
                      DropdownMenuItem(
                        value: 5 * 1024 * 1024,
                        child: Text('Up to 5 MB'),
                      ),
                      DropdownMenuItem(
                        value: 10 * 1024 * 1024,
                        child: Text('Up to 10 MB'),
                      ),
                      DropdownMenuItem(
                        value: 25 * 1024 * 1024,
                        child: Text('Up to 25 MB'),
                      ),
                      DropdownMenuItem(
                        value: 50 * 1024 * 1024,
                        child: Text('Up to 50 MB'),
                      ),
                      DropdownMenuItem(value: -1, child: Text('Always')),
                    ],
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.pie_chart_outline_rounded),
                  title: const Text('Cache limit'),
                  subtitle: const Text(
                    'Evict unpinned media when cache exceeds limit',
                  ),
                  trailing: DropdownButton<int>(
                    value: _maxCacheBytes,
                    onChanged: _onMaxCacheLimitChanged,
                    items: const [
                      DropdownMenuItem(
                        value: 500 * 1024 * 1024,
                        child: Text('500 MB'),
                      ),
                      DropdownMenuItem(
                        value: 1024 * 1024 * 1024,
                        child: Text('1 GB'),
                      ),
                      DropdownMenuItem(
                        value: 2 * 1024 * 1024 * 1024,
                        child: Text('2 GB'),
                      ),
                      DropdownMenuItem(
                        value: 5 * 1024 * 1024 * 1024,
                        child: Text('5 GB'),
                      ),
                      DropdownMenuItem(value: -1, child: Text('Unlimited')),
                    ],
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.folder_outlined),
                  title: const Text('Media cache'),
                  subtitle: Text('${_formatBytes(_mediaCacheBytes)} used'),
                  trailing: TextButton(
                    onPressed: _mediaCacheBytes > 0
                        ? _confirmClearMediaCache
                        : null,
                    child: const Text('Clear'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
