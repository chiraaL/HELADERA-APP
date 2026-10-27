import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../config/app_config.dart';
import '../models/family_profile.dart';

const String _channelId = 'heladera_alertas';
const String _channelName = 'Alertas de la heladera';
const String _channelDescription =
    'Avisos cuando un producto se queda sin stock o cuando alguien compra.';

/// Registra el token FCM del celular y muestra las notificaciones en primer
/// plano.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  bool _initialized = false;
  String? _deviceId;
  FamilyProfile? _profile;
  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;

  Future<void> initialize({
    required String deviceId,
    FamilyProfile? profile,
  }) async {
    _deviceId = deviceId;
    _profile = profile;
    if (_initialized) {
      await _saveDevice();
      return;
    }
    _initialized = true;

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    await _initializeLocalNotifications();
    await _requestPermissions();
    await _listenToken();
    _foregroundSubscription ??= FirebaseMessaging.onMessage.listen(
      _showForegroundNotification,
    );
  }

  Future<void> updateProfile(FamilyProfile profile) async {
    _profile = profile;
    await _saveDevice();
  }

  Future<void> _initializeLocalNotifications() async {
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('ic_stat_heladera'),
    );
    await _local.initialize(settings: settings);

    final android = _local.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDescription,
        importance: Importance.high,
        playSound: true,
      ),
    );
  }

  Future<void> _requestPermissions() async {
    try {
      await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      final android = _local.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.requestNotificationsPermission();
    } catch (error) {
      debugPrint('No se pudieron pedir permisos de notificación: $error');
    }
  }

  Future<void> _listenToken() async {
    try {
      // FCM sigue entregando a los tokens de registro; `register()` devuelve un
      // FID para envíos directos y el backend actual usa `sendEachForMulticast`.
      // ignore: deprecated_member_use
      final token = await _messaging.getToken();
      if (token != null) await _saveToken(token);
      // ignore: deprecated_member_use
      _tokenSubscription ??= _messaging.onTokenRefresh.listen(_saveToken);
    } catch (error) {
      debugPrint('No se pudo obtener el token de notificaciones: $error');
    }
  }

  Future<void> _saveToken(String token) async {
    if (FirebaseAuth.instance.currentUser == null) return;
    final deviceId = _deviceId;
    if (deviceId == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('households')
          .doc(AppConfig.householdId)
          .collection('devices')
          .doc(deviceId)
          .set(<String, dynamic>{
        'token': token,
        'profileId': _profile?.id,
        'profileName': _profile?.name,
        'platform': 'android',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (error) {
      debugPrint('No se pudo registrar el dispositivo: $error');
    }
  }

  Future<void> _saveDevice() => _saveTokenFromCurrent();

  Future<void> _saveTokenFromCurrent() async {
    try {
      // ignore: deprecated_member_use
      final token = await _messaging.getToken();
      if (token != null) await _saveToken(token);
    } catch (error) {
      debugPrint('No se pudo actualizar el perfil del dispositivo: $error');
    }
  }

  void _showForegroundNotification(RemoteMessage message) {
    unawaited(showMessage(message, _local));
  }

  @visibleForTesting
  Future<void> dispose() async {
    await _tokenSubscription?.cancel();
    await _foregroundSubscription?.cancel();
    _tokenSubscription = null;
    _foregroundSubscription = null;
  }

  static Future<void> showMessage(
    RemoteMessage message,
    FlutterLocalNotificationsPlugin plugin,
  ) async {
    final notification = message.notification;
    final title = notification?.title ??
        message.data['title'] as String? ??
        'Heladera App';
    final body = notification?.body ??
        message.data['body'] as String? ??
        'Hay novedades en la heladera.';
    final id = DateTime.now().millisecondsSinceEpoch.remainder(1 << 31);

    await plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
          icon: 'ic_stat_heladera',
        ),
      ),
      payload: message.data['type'] as String?,
    );
  }
}

/// Se ejecuta cuando llega una notificación con la app cerrada o en segundo
/// plano. Si el mensaje trae bloque `notification`, Android la muestra solo.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (error) {
    debugPrint('No se pudo inicializar Firebase en segundo plano: $error');
  }

  if (message.notification != null) return;

  final plugin = FlutterLocalNotificationsPlugin();
  await plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('ic_stat_heladera'),
    ),
  );
  final android = plugin.resolvePlatformSpecificImplementation<
      AndroidFlutterLocalNotificationsPlugin>();
  await android?.createNotificationChannel(
    const AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDescription,
      importance: Importance.high,
      playSound: true,
    ),
  );
  await NotificationService.showMessage(message, plugin);
}
