import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'database/app_database.dart';
import 'screens/vault_lock_screen.dart';
import 'services/encryption_service.dart';
import 'theme/sensus_theme.dart';
import 'theme/system_dynamic_color_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
    ),
  );
  final database = AppDatabase();
  final encryptionService = EncryptionService();
  runApp(SensusApp(database: database, encryptionService: encryptionService));
}

class SensusApp extends StatefulWidget {
  final AppDatabase database;
  final EncryptionService encryptionService;

  const SensusApp({
    super.key,
    required this.database,
    required this.encryptionService,
  });

  @override
  State<SensusApp> createState() => _SensusAppState();
}

class _SensusAppState extends State<SensusApp> {
  SystemCorePalettes? _corePalettes;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    if (_isAndroid) {
      SystemDynamicColorService.getCorePalettes().then((palettes) {
        if (mounted && palettes != null) {
          setState(() {
            _corePalettes = palettes;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme lightScheme;
    final ColorScheme darkScheme;

    if (_isAndroid && _corePalettes != null) {
      lightScheme = SystemDynamicColorService.createScheme(
        _corePalettes!,
        Brightness.light,
      );
      darkScheme = SystemDynamicColorService.createScheme(
        _corePalettes!,
        Brightness.dark,
      );
    } else {
      lightScheme = SensusTheme.lightMonochrome;
      darkScheme = SensusTheme.darkMonochrome;
    }

    return MaterialApp(
      title: 'sensus',
      debugShowCheckedModeBanner: false,
      theme: SensusTheme.createTheme(lightScheme),
      darkTheme: SensusTheme.createTheme(darkScheme),
      themeMode: ThemeMode.system,
      home: VaultLockScreen(
        database: widget.database,
        encryptionService: widget.encryptionService,
      ),
    );
  }
}
