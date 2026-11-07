import 'dart:async';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';

import '../database/app_database.dart';
import '../repositories/encrypted_notes_repository.dart';
import '../services/biometric_auth_service.dart';
import '../services/blob_cache_service.dart';
import '../services/blob_storage_platform.dart';
import '../services/blob_storage_service.dart';
import '../services/encryption_service.dart';
import '../services/sync_service.dart';
import '../services/trash_auto_delete_service.dart';
import '../widgets/note_attachment_card.dart';
import '../widgets/note_audio_card.dart';
import '../widgets/note_image_attachment.dart';
import '../widgets/note_video_card.dart';
import 'home_screen.dart';
import '../theme/sensus_tokens.dart';

class VaultLockScreen extends StatefulWidget {
  final AppDatabase database;
  final EncryptionService encryptionService;
  final BiometricAuthService biometricAuthService;
  final BlobStorageService blobStorage;

  VaultLockScreen({
    super.key,
    required this.database,
    required this.encryptionService,
    BiometricAuthService? biometricAuthService,
    BlobStorageService? blobStorage,
  }) : biometricAuthService = biometricAuthService ?? BiometricAuthService(),
       blobStorage = blobStorage ?? createBlobStorage();

  @override
  State<VaultLockScreen> createState() => _VaultLockScreenState();
}

class _VaultLockScreenState extends State<VaultLockScreen> {
  final TextEditingController _passphraseController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  bool _isLoading = true;
  bool _isProcessing = false;
  bool _isConfigured = false;
  bool _isBiometricAvailable = false;
  bool _hasAutoPromptedBiometrics = false;
  bool _obscureText = true;
  bool _obscureConfirm = true;
  String? _errorMessage;
  VaultConfig? _vaultConfig;
  EncryptedNotesRepository? _unlockedRepository;

  @override
  void initState() {
    super.initState();
    _loadVaultConfig();
  }

  @override
  void dispose() {
    _passphraseController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _loadVaultConfig() async {
    try {
      final config = await widget.database.getVaultConfig();
      final canAuth = await widget.biometricAuthService.canAuthenticate();
      final hasStoredKey = await widget.biometricAuthService
          .isBiometricUnlockEnabled();
      if (!mounted) return;
      setState(() {
        _vaultConfig = config;
        _isConfigured = config != null;
        _isBiometricAvailable = config != null && canAuth && hasStoredKey;
        _isLoading = false;
      });
      if (_isBiometricAvailable && !_hasAutoPromptedBiometrics) {
        _hasAutoPromptedBiometrics = true;
        unawaited(_unlockWithBiometrics());
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  Future<void> _unlockWithBiometrics() async {
    if (_vaultConfig == null || _isProcessing) return;

    final authenticated = await widget.biometricAuthService.authenticate(
      localizedReason: 'Authenticate to unlock your vault',
    );
    if (!authenticated) return;

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      final key = await widget.biometricAuthService.getStoredVaultSecretKey();
      if (key == null) {
        if (!mounted) return;
        setState(() {
          _isProcessing = false;
          _isBiometricAvailable = false;
          _errorMessage =
              'Biometric credentials expired. Please enter passphrase';
        });
        return;
      }

      final isValid = await widget.encryptionService.verifyCanary(
        key: key,
        nonce: _vaultConfig!.canaryNonce,
        ciphertext: _vaultConfig!.canaryCiphertext,
        mac: _vaultConfig!.canaryMac,
      );

      if (!isValid) {
        await widget.biometricAuthService.clearStoredVaultKey();
        if (!mounted) return;
        setState(() {
          _isProcessing = false;
          _isBiometricAvailable = false;
          _errorMessage =
              'Biometric credentials expired. Please enter passphrase';
        });
        return;
      }

      final repository = await EncryptedNotesRepository.load(
        database: widget.database,
        encryptionService: widget.encryptionService,
        secretKey: key,
        blobStorage: widget.blobStorage,
      );
      NoteImageAttachment.defaultBlobLoader = (blobId) =>
          repository.readBlobBytes(blobId);
      NoteImageAttachment.defaultBlobDownloadedChecker = (blobId) =>
          repository.isBlobDownloaded(blobId);
      NoteAttachmentCard.defaultBlobDownloadedChecker = (blobId) =>
          repository.isBlobDownloaded(blobId);
      NoteAttachmentCard.defaultBlobPinnedChecker = (blobId) =>
          repository.isBlobPinned(blobId);
      NoteAttachmentCard.defaultBlobPinSetter = (blobId, pinned) =>
          repository.setBlobPinned(blobId, pinned);
      NoteAttachmentCard.defaultBlobEvictor = (blobId) =>
          repository.evictBlob(blobId);
      NoteAudioCard.defaultBlobStorer = (bytes, {mimeType}) =>
          repository.storeBlob(bytes, mimeType: mimeType);
      NoteAudioCard.defaultBlobLoader = (blobId) =>
          repository.readBlobBytes(blobId);
      NoteVideoCard.defaultBlobLoader = (blobId) =>
          repository.readBlobBytes(blobId);

      final syncService = SyncService(
        database: widget.database,
        encryptionService: widget.encryptionService,
        secretKey: key,
        blobStorage: widget.blobStorage,
        onRemoteChangesApplied: () async {
          await _applyRemoteChanges(repository);
        },
      );
      repository.syncService = syncService;
      unawaited(syncService.initialize());
      unawaited(repository.cleanupOrphanBlobs());
      unawaited(_runTrashAutoDelete(repository));

      _passphraseController.clear();

      if (!mounted) return;
      setState(() {
        _unlockedRepository = repository;
        _isProcessing = false;
      });
    } catch (error) {
      debugPrint('Biometric unlock failed: $error');
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _errorMessage = 'Failed to unlock vault';
      });
    }
  }

  Future<void> _applyRemoteChanges(EncryptedNotesRepository repository) async {
    await repository.reloadFromDatabase();
    await TrashAutoDeleteService.run(repository);
  }

  Future<void> _runTrashAutoDelete(EncryptedNotesRepository repository) async {
    await TrashAutoDeleteSettings.init();
    await TrashAutoDeleteService.run(repository);
  }

  Future<void> _setupVault() async {
    final passphrase = _passphraseController.text;
    final confirm = _confirmController.text;

    if (passphrase.isEmpty) {
      setState(() {
        _errorMessage = 'Passphrase cannot be empty';
      });
      return;
    }
    if (passphrase != confirm) {
      setState(() {
        _errorMessage = 'Passphrases do not match';
      });
      return;
    }

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      final salt = await widget.encryptionService.generateSalt(passphrase);
      final key = await widget.encryptionService.deriveKey(
        passphrase: passphrase,
        salt: salt,
      );
      final canary = await widget.encryptionService.createCanary(key);

      await widget.database.saveVaultConfig(
        salt: salt,
        canaryNonce: Uint8List.fromList(canary.nonce),
        canaryCiphertext: Uint8List.fromList(canary.cipherText),
        canaryMac: Uint8List.fromList(canary.mac.bytes),
      );

      final repository = await EncryptedNotesRepository.load(
        database: widget.database,
        encryptionService: widget.encryptionService,
        secretKey: key,
        blobStorage: widget.blobStorage,
      );
      NoteImageAttachment.defaultBlobLoader = (blobId) =>
          repository.readBlobBytes(blobId);
      NoteImageAttachment.defaultBlobDownloadedChecker = (blobId) =>
          repository.isBlobDownloaded(blobId);
      NoteAttachmentCard.defaultBlobDownloadedChecker = (blobId) =>
          repository.isBlobDownloaded(blobId);
      NoteAttachmentCard.defaultBlobPinnedChecker = (blobId) =>
          repository.isBlobPinned(blobId);
      NoteAttachmentCard.defaultBlobPinSetter = (blobId, pinned) =>
          repository.setBlobPinned(blobId, pinned);
      NoteAttachmentCard.defaultBlobEvictor = (blobId) =>
          repository.evictBlob(blobId);
      NoteAudioCard.defaultBlobStorer = (bytes, {mimeType}) =>
          repository.storeBlob(bytes, mimeType: mimeType);
      NoteAudioCard.defaultBlobLoader = (blobId) =>
          repository.readBlobBytes(blobId);
      NoteVideoCard.defaultBlobLoader = (blobId) =>
          repository.readBlobBytes(blobId);

      final syncService = SyncService(
        database: widget.database,
        encryptionService: widget.encryptionService,
        secretKey: key,
        blobStorage: widget.blobStorage,
        onRemoteChangesApplied: () async {
          await _applyRemoteChanges(repository);
        },
      );
      repository.syncService = syncService;
      unawaited(syncService.initialize());
      unawaited(repository.cleanupOrphanBlobs());
      unawaited(_runTrashAutoDelete(repository));

      _passphraseController.clear();
      _confirmController.clear();

      if (!mounted) return;
      setState(() {
        _unlockedRepository = repository;
        _isConfigured = true;
        _isProcessing = false;
      });
    } catch (error) {
      debugPrint('Vault initialization failed: $error');
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _errorMessage = 'Failed to initialize vault';
      });
    }
  }

  Future<void> _unlockVault() async {
    final passphrase = _passphraseController.text;
    if (passphrase.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your passphrase';
      });
      return;
    }

    if (_vaultConfig == null) return;

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      final key = await widget.encryptionService.deriveKey(
        passphrase: passphrase,
        salt: _vaultConfig!.salt,
      );

      final isValid = await widget.encryptionService.verifyCanary(
        key: key,
        nonce: _vaultConfig!.canaryNonce,
        ciphertext: _vaultConfig!.canaryCiphertext,
        mac: _vaultConfig!.canaryMac,
      );

      if (!isValid) {
        if (!mounted) return;
        setState(() {
          _isProcessing = false;
          _errorMessage = 'Incorrect passphrase';
        });
        return;
      }

      final repository = await EncryptedNotesRepository.load(
        database: widget.database,
        encryptionService: widget.encryptionService,
        secretKey: key,
        blobStorage: widget.blobStorage,
      );
      NoteImageAttachment.defaultBlobLoader = (blobId) =>
          repository.readBlobBytes(blobId);
      NoteImageAttachment.defaultBlobDownloadedChecker = (blobId) =>
          repository.isBlobDownloaded(blobId);
      NoteAttachmentCard.defaultBlobDownloadedChecker = (blobId) =>
          repository.isBlobDownloaded(blobId);
      NoteAttachmentCard.defaultBlobPinnedChecker = (blobId) =>
          repository.isBlobPinned(blobId);
      NoteAttachmentCard.defaultBlobPinSetter = (blobId, pinned) =>
          repository.setBlobPinned(blobId, pinned);
      NoteAttachmentCard.defaultBlobEvictor = (blobId) =>
          repository.evictBlob(blobId);
      NoteAudioCard.defaultBlobStorer = (bytes, {mimeType}) =>
          repository.storeBlob(bytes, mimeType: mimeType);
      NoteAudioCard.defaultBlobLoader = (blobId) =>
          repository.readBlobBytes(blobId);
      NoteVideoCard.defaultBlobLoader = (blobId) =>
          repository.readBlobBytes(blobId);

      final syncService = SyncService(
        database: widget.database,
        encryptionService: widget.encryptionService,
        secretKey: key,
        blobStorage: widget.blobStorage,
        onRemoteChangesApplied: () async {
          await _applyRemoteChanges(repository);
        },
      );
      repository.syncService = syncService;
      unawaited(syncService.initialize());
      unawaited(repository.cleanupOrphanBlobs());
      unawaited(_runTrashAutoDelete(repository));

      _passphraseController.clear();

      if (!mounted) return;
      setState(() {
        _unlockedRepository = repository;
        _isProcessing = false;
      });
    } on SecretBoxAuthenticationError {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _errorMessage = 'Incorrect passphrase';
      });
    } catch (error) {
      debugPrint('Vault unlock failed: $error');
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _errorMessage = 'Failed to unlock vault';
      });
    }
  }

  void _lockVault() {
    _passphraseController.clear();
    _confirmController.clear();
    setState(() {
      _unlockedRepository = null;
      _errorMessage = null;
      _hasAutoPromptedBiometrics = false;
      _obscureText = true;
      _obscureConfirm = true;
    });
    _loadVaultConfig();
  }

  Future<void> _resetVault() async {
    setState(() {
      _isProcessing = true;
    });
    await widget.biometricAuthService.clearStoredVaultKey();
    await widget.database.clearAllData();
    await widget.blobStorage.clearAllBlobs();
    BlobCacheService().clear();
    _passphraseController.clear();
    _confirmController.clear();
    if (!mounted) return;
    setState(() {
      _unlockedRepository = null;
      _vaultConfig = null;
      _isConfigured = false;
      _isBiometricAvailable = false;
      _hasAutoPromptedBiometrics = false;
      _isProcessing = false;
      _errorMessage = null;
      _obscureText = true;
      _obscureConfirm = true;
    });
  }

  void _showResetConfirmationDialog() {
    final theme = Theme.of(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          icon: Icon(
            Icons.warning_amber_rounded,
            color: theme.colorScheme.error,
          ),
          title: const Text('Reset vault?'),
          content: const Text(
            'This will permanently delete all encrypted notes and settings. This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _resetVault();
              },
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final theme = Theme.of(context);
    final Widget child;
    if (_unlockedRepository != null) {
      child = HomeScreen(
        key: const ValueKey('home'),
        repository: _unlockedRepository!,
        onLockVault: _lockVault,
        onResetVault: _resetVault,
      );
    } else {
      child = Scaffold(
        key: const ValueKey('lock'),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: SensusSpacing.xl,
                vertical: SensusSpacing.xxl,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: SensusBreakpoints.compactMaxWidth,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      _isConfigured
                          ? Icons.lock_outline_rounded
                          : Icons.lock_reset_rounded,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: SensusSpacing.xl),
                    Text(
                      _isConfigured ? 'Unlock vault' : 'Set up vault',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: SensusSpacing.sm),
                    Text(
                      _isConfigured
                          ? 'Enter your passphrase to access your encrypted notes'
                          : 'Choose a passphrase to encrypt your notes on this device',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: SensusSpacing.xxl),
                    TextField(
                      controller: _passphraseController,
                      obscureText: _obscureText,
                      textInputAction: _isConfigured
                          ? TextInputAction.done
                          : TextInputAction.next,
                      onSubmitted: (_) {
                        if (_isConfigured) {
                          _unlockVault();
                        }
                      },
                      decoration: InputDecoration(
                        labelText: 'Passphrase',
                        errorText: _errorMessage,
                        prefixIcon: const Icon(Icons.key_rounded),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureText
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          tooltip: _obscureText
                              ? 'Show passphrase'
                              : 'Hide passphrase',
                          onPressed: () {
                            setState(() {
                              _obscureText = !_obscureText;
                            });
                          },
                        ),
                      ),
                    ),
                    if (!_isConfigured) ...[
                      const SizedBox(height: SensusSpacing.lg),
                      TextField(
                        controller: _confirmController,
                        obscureText: _obscureConfirm,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _setupVault(),
                        decoration: InputDecoration(
                          labelText: 'Confirm passphrase',
                          prefixIcon: const Icon(Icons.key_rounded),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureConfirm
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            tooltip: _obscureConfirm
                                ? 'Show passphrase'
                                : 'Hide passphrase',
                            onPressed: () {
                              setState(() {
                                _obscureConfirm = !_obscureConfirm;
                              });
                            },
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: SensusSpacing.xl),
                    FilledButton(
                      onPressed: _isProcessing
                          ? () {}
                          : (_isConfigured ? _unlockVault : _setupVault),
                      child: _isProcessing
                          ? SizedBox.square(
                              dimension: SensusSpacing.xl,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: theme.colorScheme.onPrimary,
                              ),
                            )
                          : Text(_isConfigured ? 'Unlock' : 'Create vault'),
                    ),
                    if (_isConfigured && _isBiometricAvailable) ...[
                      const SizedBox(height: SensusSpacing.md),
                      OutlinedButton.icon(
                        onPressed: _isProcessing ? null : _unlockWithBiometrics,
                        icon: const Icon(Icons.fingerprint_rounded),
                        label: const Text('Unlock with biometrics'),
                      ),
                    ],
                    if (_isConfigured) ...[
                      const SizedBox(height: SensusSpacing.lg),
                      TextButton(
                        onPressed: _showResetConfirmationDialog,
                        child: const Text('Forgot passphrase? Reset vault'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Material(
      color: theme.colorScheme.surface,
      child: AnimatedSwitcher(
        duration: Durations.medium2,
        switchInCurve: Easing.emphasizedDecelerate,
        switchOutCurve: Easing.emphasizedAccelerate,
        layoutBuilder: (currentChild, previousChildren) {
          return Stack(
            fit: StackFit.expand,
            children: [
              ...previousChildren,
              if (currentChild != null) currentChild,
            ],
          );
        },
        transitionBuilder: (child, animation) {
          return FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(animation),
              child: child,
            ),
          );
        },
        child: child,
      ),
    );
  }
}
