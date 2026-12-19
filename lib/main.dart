import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'config/app_config.dart';
import 'models/user_profile.dart';
import 'repositories/firestore_grocery_repository.dart';
import 'repositories/grocery_repository.dart';
import 'screens/family_code_screen.dart';
import 'screens/home_screen.dart';
import 'screens/profile_selection_screen.dart';
import 'services/device_service.dart';
import 'services/notification_dispatcher.dart';
import 'services/notification_service.dart';
import 'services/pop_sound_service.dart';
import 'services/profile_service.dart';
import 'services/storage_service.dart';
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

    if (savedHouseholdId == null) {
      // Primera vez: no hay código de familia. Mostrar pantalla para generar
      // o ingresar uno antes de arrancar la heladera.
      runApp(
        _OnboardingApp(
          deviceId: deviceId,
          initialProfile: profile,
          profileService: profileService,
          firestore: FirebaseFirestore.instance,
        ),
      );
      return;
    }

    await notifications.initialize(
      deviceId: deviceId,
      profile: profile,
      householdId: savedHouseholdId,
    );

    // Migrar datos del hogar legacy si el hogar nuevo está vacío.
    // Si falla (por permisos u otro motivo), no rompemos el inicio de la app.
    try {
      await _migrateLegacyIfNeeded(
        firestore: FirebaseFirestore.instance,
        newHouseholdId: savedHouseholdId,
      );
    } catch (error) {
      debugPrint('Migración de datos legacy falló (no crítico): $error');
    }

    runApp(
      HeladeraApp(
        householdId: savedHouseholdId,
        repository: FirestoreGroceryRepository(
          householdId: savedHouseholdId,
        ),
        deviceId: deviceId,
        initialProfile: profile,
        profileService: profileService,
        notifications: notifications,
        onProfileChanged: (profile) =>
            notifications.updateProfile(profile),
      ),
    );
  } catch (error, stackTrace) {
    debugPrint('Error al iniciar la app: $error');
    debugPrintStack(stackTrace: stackTrace);
    runApp(const StartupErrorApp());
  }
}

/// Migra items y actividad del hogar legacy al nuevo hogar, solo si el nuevo
/// hogar no tiene ítems todavía. Así el primer usuario no pierde su heladera.
Future<void> _migrateLegacyIfNeeded({
  required FirebaseFirestore firestore,
  required String newHouseholdId,
}) async {
  final legacy = AppConfig.legacyHouseholdId;
  if (newHouseholdId == legacy) return;

  final itemsSnapshot = await firestore
      .collection('households')
      .doc(legacy)
      .collection('items')
      .limit(1)
      .get();

  if (itemsSnapshot.docs.isEmpty) return;

  // Copiar todos los items del legacy al nuevo hogar.
  final allItems = await firestore
      .collection('households')
      .doc(legacy)
      .collection('items')
      .get();

  var batch = firestore.batch();
  var count = 0;
  for (final doc in allItems.docs) {
    batch.set(
      firestore
          .collection('households')
          .doc(newHouseholdId)
          .collection('items')
          .doc(doc.id),
      Map<String, dynamic>.from(doc.data()),
    );
    count++;
    if (count % 450 == 0) {
      await batch.commit();
      batch = firestore.batch();
    }
  }
  if (count > 0) {
    await batch.commit();
  }

  // Copiar actividad reciente (últimos 7 días, hasta 200 eventos).
  final cutoff = Timestamp.fromDate(
    DateTime.now().subtract(const Duration(days: 7)),
  );
  final activitySnapshot = await firestore
      .collection('households')
      .doc(legacy)
      .collection('activity')
      .where('createdAt', isGreaterThanOrEqualTo: cutoff)
      .orderBy('createdAt', descending: true)
      .limit(200)
      .get();

  var activityBatch = firestore.batch();
  var actCount = 0;
  for (final doc in activitySnapshot.docs) {
    activityBatch.set(
      firestore
          .collection('households')
          .doc(newHouseholdId)
          .collection('activity')
          .doc(doc.id),
      Map<String, dynamic>.from(doc.data()),
    );
    actCount++;
    if (actCount % 450 == 0) {
      await activityBatch.commit();
      activityBatch = firestore.batch();
    }
  }
  if (actCount > 0) {
    await activityBatch.commit();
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
  final FirebaseFirestore firestore;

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
                firestore: widget.firestore,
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
          initialProfile: profile,
          profileService: widget.profileService,
          notifications: NotificationService.instance,
          onProfileChanged: (p) =>
              NotificationService.instance.updateProfile(p),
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
    this.initialProfile,
    this.profileService,
    this.notifications,
    this.popSound,
    this.onProfileChanged,
  });

  final String householdId;
  final GroceryRepository repository;
  final String deviceId;
  final UserProfile? initialProfile;
  final ProfileService? profileService;
  final NotificationDispatcher? notifications;
  final PopSoundPlayer? popSound;
  final Future<void> Function(UserProfile profile)? onProfileChanged;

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
              householdId: widget.householdId,
              profile: profile,
              deviceId: widget.deviceId,
              notifications: widget.notifications,
              popSound: widget.popSound,
              onChangeProfile: (selected) =>
                  unawaited(_selectProfile(selected)),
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
