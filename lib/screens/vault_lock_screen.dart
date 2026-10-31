import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';

import '../database/app_database.dart';
import '../repositories/encrypted_notes_repository.dart';
import '../services/encryption_service.dart';
import 'home_screen.dart';
import '../theme/sensus_tokens.dart';

class VaultLockScreen extends StatefulWidget {
  final AppDatabase database;
  final EncryptionService encryptionService;

  const VaultLockScreen({
    super.key,
    required this.database,
    required this.encryptionService,
  });

  @override
  State<VaultLockScreen> createState() => _VaultLockScreenState();
}

class _VaultLockScreenState extends State<VaultLockScreen> {
  final TextEditingController _passphraseController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  bool _isLoading = true;
  bool _isProcessing = false;
  bool _isConfigured = false;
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
      if (!mounted) return;
      setState(() {
        _vaultConfig = config;
        _isConfigured = config != null;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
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
      final salt = await widget.encryptionService.generateSalt();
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
      );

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
      );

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
      _obscureText = true;
      _obscureConfirm = true;
    });
    _loadVaultConfig();
  }

  Future<void> _resetVault() async {
    setState(() {
      _isProcessing = true;
    });
    await widget.database.clearAllData();
    _passphraseController.clear();
    _confirmController.clear();
    if (!mounted) return;
    setState(() {
      _unlockedRepository = null;
      _vaultConfig = null;
      _isConfigured = false;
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
    if (_unlockedRepository != null) {
      return HomeScreen(
        repository: _unlockedRepository!,
        onLockVault: _lockVault,
        onResetVault: _resetVault,
      );
    }

    final theme = Theme.of(context);

    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: SensusSpacing.xxl,
              vertical: SensusSpacing.xxxl,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: SensusLayout.formMaxWidth,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    _isConfigured
                        ? Icons.lock_outline_rounded
                        : Icons.lock_reset_rounded,
                    size: SensusIconSizes.emptyState,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: SensusSpacing.xxl),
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
                  const SizedBox(height: SensusSpacing.xxxl),
                  Material(
                    color: theme.colorScheme.surfaceContainerHigh,
                    shape: const StadiumBorder(),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: SensusSpacing.sm,
                        vertical: SensusSpacing.sm,
                      ),
                      child: Row(
                        children: [
                          const Padding(
                            padding: EdgeInsets.all(SensusSpacing.sm),
                            child: Icon(Icons.key_rounded),
                          ),
                          const SizedBox(width: SensusSpacing.sm),
                          Expanded(
                            child: TextField(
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
                              style: theme.textTheme.bodyLarge,
                              decoration: InputDecoration(
                                hintText: 'Passphrase',
                                errorText: _errorMessage,
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.zero,
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: SensusSpacing.sm),
                          InkWell(
                            onTap: () {
                              setState(() {
                                _obscureText = !_obscureText;
                              });
                            },
                            borderRadius: SensusShapes.pillRadius,
                            child: Padding(
                              padding: const EdgeInsets.all(SensusSpacing.sm),
                              child: Icon(
                                _obscureText
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!_isConfigured) ...[
                    const SizedBox(height: SensusSpacing.lg),
                    Material(
                      color: theme.colorScheme.surfaceContainerHigh,
                      shape: const StadiumBorder(),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: SensusSpacing.sm,
                          vertical: SensusSpacing.sm,
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.key_rounded),
                            const SizedBox(width: SensusSpacing.sm),
                            Expanded(
                              child: TextField(
                                controller: _confirmController,
                                obscureText: _obscureConfirm,
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) => _setupVault(),
                                style: theme.textTheme.bodyLarge,
                                decoration: const InputDecoration(
                                  hintText: 'Confirm passphrase',
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.zero,
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: SensusSpacing.sm),
                            InkWell(
                              onTap: () {
                                setState(() {
                                  _obscureConfirm = !_obscureConfirm;
                                });
                              },
                              borderRadius: SensusShapes.pillRadius,
                              child: Padding(
                                padding: const EdgeInsets.all(SensusSpacing.sm),
                                child: Icon(
                                  _obscureConfirm
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: SensusSpacing.xxl),
                  FilledButton(
                    onPressed: _isProcessing
                        ? null
                        : (_isConfigured ? _unlockVault : _setupVault),
                    child: _isProcessing
                        ? SizedBox.square(
                            dimension: SensusIconSizes.standard,
                            child: CircularProgressIndicator(
                              strokeWidth: SensusStroke.medium,
                              color: theme.colorScheme.onPrimary,
                            ),
                          )
                        : Text(_isConfigured ? 'Unlock' : 'Create vault'),
                  ),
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
}
