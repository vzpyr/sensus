import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'database/app_database.dart';
import 'screens/vault_lock_screen.dart';
import 'platform/blob_storage/blob_storage_platform.dart';
import 'services/blob_storage_service.dart';
import 'services/encryption_service.dart';
import 'services/link_preview_service.dart';
import 'services/snack_bar_settings.dart';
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
  unawaited(LinkPreviewService.init());
  unawaited(SnackBarSettings.init());
  final database = AppDatabase();
  final encryptionService = EncryptionService();
  final blobStorage = createBlobStorage();
  runApp(
    SensusApp(
      database: database,
      encryptionService: encryptionService,
      blobStorage: blobStorage,
    ),
  );
}

class SensusApp extends StatefulWidget {
  final AppDatabase database;
  final EncryptionService encryptionService;
  final BlobStorageService blobStorage;

  const SensusApp({
    super.key,
    required this.database,
    required this.encryptionService,
    required this.blobStorage,
  });

  @override
  State<SensusApp> createState() => _SensusAppState();
}

class _SensusAppState extends State<SensusApp> {
  ColorScheme? _dynamicLight;
  ColorScheme? _dynamicDark;

  @override
  void initState() {
    super.initState();
    _loadDynamicColors();
  }

  Future<void> _loadDynamicColors() async {
    final light = await SystemDynamicColorService.getDynamicColorScheme(
      brightness: Brightness.light,
    );
    final dark = await SystemDynamicColorService.getDynamicColorScheme(
      brightness: Brightness.dark,
    );
    if (mounted && (light != null || dark != null)) {
      setState(() {
        _dynamicLight = light;
        _dynamicDark = dark;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lightScheme = SystemDynamicColorService.resolveScheme(
      dynamicScheme: _dynamicLight,
      brightness: Brightness.light,
    );
    final darkScheme = SystemDynamicColorService.resolveScheme(
      dynamicScheme: _dynamicDark,
      brightness: Brightness.dark,
    );

    return MaterialApp(
      title: 'Sensus',
      debugShowCheckedModeBanner: false,
      theme: SensusTheme.createTheme(lightScheme),
      darkTheme: SensusTheme.createTheme(darkScheme),
      themeMode: ThemeMode.system,
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        return MediaQuery(
          data: mediaQuery.copyWith(
            accessibleNavigation: mediaQuery.disableAnimations,
          ),
          child: child!,
        );
      },
      home: VaultLockScreen(
        database: widget.database,
        encryptionService: widget.encryptionService,
        blobStorage: widget.blobStorage,
      ),
    );
  }
}
