import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'config/app_config.dart';
import 'models/family_profile.dart';
import 'repositories/firestore_grocery_repository.dart';
import 'repositories/grocery_repository.dart';
import 'screens/home_screen.dart';
import 'screens/profile_selection_screen.dart';
import 'services/device_service.dart';
import 'services/notification_dispatcher.dart';
import 'services/notification_service.dart';
import 'services/pop_sound_service.dart';
import 'services/profile_service.dart';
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
    final notifications = NotificationService.instance;
    await notifications.initialize(deviceId: deviceId, profile: profile);

    runApp(
      HeladeraApp(
        repository: FirestoreGroceryRepository(
          householdId: AppConfig.householdId,
        ),
        deviceId: deviceId,
        initialProfile: profile,
        profileService: profileService,
        notifications: notifications,
        onProfileChanged: notifications.updateProfile,
      ),
    );
  } catch (error, stackTrace) {
    debugPrint('Error al iniciar la app: $error');
    debugPrintStack(stackTrace: stackTrace);
    runApp(const StartupErrorApp());
  }
}

class HeladeraApp extends StatefulWidget {
  const HeladeraApp({
    super.key,
    required this.repository,
    required this.deviceId,
    this.initialProfile,
    this.profileService,
    this.notifications,
    this.popSound,
    this.onProfileChanged,
  });

  final GroceryRepository repository;
  final String deviceId;
  final FamilyProfile? initialProfile;
  final ProfileService? profileService;
  final NotificationDispatcher? notifications;
  final PopSoundPlayer? popSound;
  final Future<void> Function(FamilyProfile profile)? onProfileChanged;

  @override
  State<HeladeraApp> createState() => _HeladeraAppState();
}

class _HeladeraAppState extends State<HeladeraApp> {
  late final ProfileService _profileService =
      widget.profileService ?? ProfileService();
  FamilyProfile? _profile;

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile;
  }

  Future<void> _selectProfile(FamilyProfile profile) async {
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
