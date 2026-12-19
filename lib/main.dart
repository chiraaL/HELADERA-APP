import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'models/user_profile.dart';
import 'repositories/firestore_grocery_repository.dart';
import 'repositories/grocery_repository.dart';
import 'screens/family_code_screen.dart';
import 'screens/home_screen.dart';
import 'screens/profile_selection_screen.dart';
import 'screens/version_update_screen.dart';
import 'services/device_service.dart';
import 'services/notification_service.dart';
import 'services/pop_sound_service.dart';
import 'services/profile_service.dart';
import 'services/storage_service.dart';
import 'services/version_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
    if (FirebaseAuth.instance.currentUser == null) {
      await FirebaseAuth.instance.signInAnonymously();
    }

    final deviceService = DeviceService();
    final deviceId = await deviceService.loadOrCreate();
    final profileService = ProfileService();
    final profile = await profileService.load();
    final storage = StorageService();

    // Intentar cargar el código de familia guardado localmente.
    final savedHouseholdId = await storage.loadHouseholdId();

    final notifications = NotificationService.instance;

    runApp(
      AppWrapper(
        deviceId: deviceId,
        initialProfile: profile,
        profileService: profileService,
        firestore: FirebaseFirestore.instance,
        notifications: notifications,
        savedHouseholdId: savedHouseholdId,
      ),
    );
  } catch (error, stackTrace) {
    debugPrint('Error al iniciar la app: $error');
    debugPrintStack(stackTrace: stackTrace);
    runApp(const StartupErrorApp());
  }
}

/// Widget que verifica si hay una actualización disponible antes de mostrar
/// la app principal o el onboarding.
class AppWrapper extends StatefulWidget {
  const AppWrapper({
    super.key,
    required this.deviceId,
    required this.initialProfile,
    required this.profileService,
    required this.firestore,
    required this.notifications,
    required this.savedHouseholdId,
  });

  final String deviceId;
  final UserProfile? initialProfile;
  final ProfileService profileService;
  final FirebaseFirestore firestore;
  final NotificationService notifications;
  final String? savedHouseholdId;

  @override
  State<AppWrapper> createState() => _AppWrapperState();
}

class _AppWrapperState extends State<AppWrapper> {
  bool _checking = true;
  AppVersionInfo? _updateInfo;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _checkVersion();
  }

  Future<void> _checkVersion() async {
    try {
      final versionService = VersionService(firestore: widget.firestore);
      final update = await versionService.checkForUpdate();
      if (!mounted) return;
      setState(() {
        _updateInfo = update;
        _checking = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _hasError = true;
        _checking = false;
      });
    }
  }

  void _retryVersionCheck() {
    setState(() {
      _checking = true;
      _hasError = false;
      _updateInfo = null;
    });
    _checkVersion();
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const MaterialApp(
        home: Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_updateInfo != null) {
      return VersionUpdateScreen(
        version: _updateInfo!,
        onUpdateChecked: _retryVersionCheck,
      );
    }

    return _buildMainApp();
  }

  Widget _buildMainApp() {
    final householdId = widget.savedHouseholdId;

    if (householdId == null) {
      // Primera vez: no hay código de familia. Mostrar pantalla para generar
      // o ingresar uno antes de arrancar la heladera.
      return _OnboardingApp(
        deviceId: widget.deviceId,
        initialProfile: widget.initialProfile,
        profileService: widget.profileService,
        firestore: widget.firestore,
      );
    }

    return HeladeraApp(
      householdId: householdId,
      repository: FirestoreGroceryRepository(
        householdId: householdId,
      ),
      deviceId: widget.deviceId,
      firestore: widget.firestore,
      initialProfile: widget.initialProfile,
      profileService: widget.profileService,
      notifications: widget.notifications,
      onProfileChanged: (profile) =>
          widget.notifications.updateProfile(profile),
      onLeaveHousehold: () {
        unawaited(StorageService().clearHouseholdId());
        if (!mounted) return;
        setState(() {
          // Forzar reconstrucción para mostrar onboarding
        });
        runApp(
          AppWrapper(
            deviceId: widget.deviceId,
            initialProfile: widget.initialProfile,
            profileService: widget.profileService,
            firestore: widget.firestore,
            notifications: widget.notifications,
            savedHouseholdId: null,
          ),
        );
      },
    );
  }
}

class _OnboardingApp extends StatefulWidget {
  const _OnboardingApp({
    required this.deviceId,
    this.initialProfile,
    this.profileService,
    required this.firestore,
  });

  final String deviceId;
  final UserProfile? initialProfile;
  final ProfileService? profileService;
  final FirebaseFirestore? firestore;

  @override
  State<_OnboardingApp> createState() => _OnboardingAppState();
}

class _OnboardingAppState extends State<_OnboardingApp> {
  UserProfile? _profile;
  String? _householdId;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile;
  }

  Future<void> _selectProfile(UserProfile profile) async {
    await widget.profileService?.save(profile);
    if (!mounted) return;
    setState(() => _profile = profile);
  }

  void _onCodeReady(String householdId) {
    setState(() {
      _householdId = householdId;
      _ready = true;
    });
  }

  Future<void> _onLeaveHousehold() async {
    await StorageService().clearHouseholdId();
    if (!mounted) return;
    setState(() {
      _householdId = null;
      _ready = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;

    if (!_ready) {
      return MaterialApp(
        title: 'Heladera App',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,
        home: profile == null
            ? ProfileSelectionScreen(
                onSelected: (selected) =>
                    unawaited(_selectProfile(selected)),
              )
            : FamilyCodeScreen(
                firestore: widget.firestore!,
                profile: profile,
                onCodeReady: _onCodeReady,
              ),
      );
    }

    // El código de familia está listo. Inicializar notificaciones y arrancar.
    return FutureBuilder<void>(
      future: _initializeAfterCode(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const MaterialApp(
            home: Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
          );
        }
        return HeladeraApp(
          householdId: _householdId!,
          repository: FirestoreGroceryRepository(
            householdId: _householdId!,
          ),
          deviceId: widget.deviceId,
          firestore: FirebaseFirestore.instance,
          initialProfile: profile,
          profileService: widget.profileService,
          notifications: NotificationService.instance,
          onProfileChanged: (p) =>
              NotificationService.instance.updateProfile(p),
          onLeaveHousehold: _onLeaveHousehold,
        );
      },
    );
  }

  Future<void> _initializeAfterCode() async {
    final notifications = NotificationService.instance;
    await notifications.initialize(
      deviceId: widget.deviceId,
      profile: _profile,
      householdId: _householdId!,
    );
  }
}

class HeladeraApp extends StatefulWidget {
  const HeladeraApp({
    super.key,
    required this.householdId,
    required this.repository,
    required this.deviceId,
    this.firestore,
    this.initialProfile,
    this.profileService,
    this.notifications,
    this.popSound,
    this.onProfileChanged,
    this.onLeaveHousehold,
  });

  final String householdId;
  final GroceryRepository repository;
  final String deviceId;
  final FirebaseFirestore? firestore;
  final UserProfile? initialProfile;
  final ProfileService? profileService;
  final NotificationService? notifications;
  final PopSoundPlayer? popSound;
  final Future<void> Function(UserProfile profile)? onProfileChanged;
  final VoidCallback? onLeaveHousehold;

  @override
  State<HeladeraApp> createState() => _HeladeraAppState();
}

class _HeladeraAppState extends State<HeladeraApp> {
  late final ProfileService _profileService =
      widget.profileService ?? ProfileService();
  UserProfile? _profile;

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile;
  }

  Future<void> _selectProfile(UserProfile profile) async {
    await _profileService.save(profile);
    try {
      await widget.onProfileChanged?.call(profile);
    } catch (error) {
      debugPrint('No se pudo actualizar el perfil del dispositivo: $error');
    }
    if (!mounted) return;
    setState(() => _profile = profile);
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;

    return MaterialApp(
      title: 'Heladera App',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: profile == null
          ? ProfileSelectionScreen(
              onSelected: (selected) => unawaited(_selectProfile(selected)),
            )
          : HomeScreen(
              key: ValueKey<String>(profile.id),
              repository: widget.repository,
              firestore: widget.firestore,
              householdId: widget.householdId,
              profile: profile,
              deviceId: widget.deviceId,
              notifications: widget.notifications,
              popSound: widget.popSound,
              onChangeProfile: (selected) =>
                  unawaited(_selectProfile(selected)),
              onLeaveHousehold: widget.onLeaveHousehold,
            ),
    );
  }
}

class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Heladera App',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          final scheme = theme.colorScheme;
          return Scaffold(
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.cloud_off_rounded,
                        size: 64,
                        color: scheme.primary,
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'No se pudo conectar',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Verificá la conexión a internet y volvé a abrir la app. '
                        'La heladera compartida necesita conectarse la primera vez.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
