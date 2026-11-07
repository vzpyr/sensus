import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/sync_service.dart';
import 'sync_settings_dialog.dart';

typedef PreSyncCallback = FutureOr<void> Function();

class SyncIndicatorButton extends StatefulWidget {
  final SyncService? syncService;
  final PreSyncCallback? onPreSync;

  const SyncIndicatorButton({super.key, this.syncService, this.onPreSync});

  @override
  State<SyncIndicatorButton> createState() => _SyncIndicatorButtonState();
}

class _SyncIndicatorButtonState extends State<SyncIndicatorButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rotationController;
  int _stateVersion = 0;
  SyncState? _lastState;
  bool? _lastIsSyncing;

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: Durations.extralong4,
    );
    widget.syncService?.addListener(_onSyncChanged);
    _checkSpin();
  }

  @override
  void didUpdateWidget(SyncIndicatorButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.syncService != widget.syncService) {
      oldWidget.syncService?.removeListener(_onSyncChanged);
      widget.syncService?.addListener(_onSyncChanged);
      _checkSpin();
    }
  }

  @override
  void dispose() {
    widget.syncService?.removeListener(_onSyncChanged);
    _rotationController.dispose();
    super.dispose();
  }

  void _onSyncChanged() {
    _checkSpin();
    if (mounted) {
      setState(() {});
    }
  }

  void _checkSpin() {
    if (widget.syncService?.isSyncing == true) {
      if (!_rotationController.isAnimating) {
        _rotationController.repeat();
      }
    } else {
      if (_rotationController.isAnimating) {
        _rotationController.stop();
        _rotationController.reset();
      }
    }
  }

  (IconData, String, Color?) _resolveState(ThemeData theme) {
    final service = widget.syncService;
    if (service == null || service.state == SyncState.unconfigured) {
      return (
        Icons.sync_disabled_rounded,
        'Sync disabled',
        theme.colorScheme.outline,
      );
    }
    switch (service.state) {
      case SyncState.syncing:
        return (Icons.sync_rounded, 'Syncing', theme.colorScheme.primary);
      case SyncState.idle:
        return (Icons.cloud_done_rounded, 'Synced', theme.colorScheme.primary);
      case SyncState.error:
        return (
          Icons.sync_problem_rounded,
          'Sync error',
          theme.colorScheme.error,
        );
      case SyncState.unconfigured:
        return (
          Icons.sync_disabled_rounded,
          'Sync disabled',
          theme.colorScheme.outline,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (iconData, tooltip, color) = _resolveState(theme);
    final isSyncing = widget.syncService?.isSyncing == true;
    final currentState = widget.syncService?.state;

    if (_lastState != currentState || _lastIsSyncing != isSyncing) {
      _lastState = currentState;
      _lastIsSyncing = isSyncing;
      _stateVersion++;
    }

    Widget iconWidget = Icon(iconData, color: color);
    if (isSyncing) {
      iconWidget = RotationTransition(
        turns: _rotationController,
        child: iconWidget,
      );
    }

    return IconButton(
      tooltip: tooltip,
      icon: AnimatedSwitcher(
        duration: Durations.short4,
        child: KeyedSubtree(key: ValueKey(_stateVersion), child: iconWidget),
      ),
      onPressed: () async {
        final service = widget.syncService;
        if (service == null) return;
        if (service.state == SyncState.unconfigured) {
          SyncSettingsDialog.show(
            context: context,
            syncService: service,
            database: service.database,
          );
        } else {
          await widget.onPreSync?.call();
          await service.syncNow();
        }
      },
    );
  }
}
