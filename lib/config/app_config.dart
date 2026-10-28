/// Configuración compartida de la app.
abstract final class AppConfig {
  /// Identificador fijo del hogar.
  ///
  /// Los tres celulares usan este mismo valor, por eso comparten la heladera
  /// sin necesidad de cuentas ni contraseñas. Se puede cambiar al compilar con:
  ///
  /// `flutter build apk --dart-define=HOUSEHOLD_ID=mi-hogar`
  ///
  /// Si se cambia, también hay que actualizar `firestore.rules`.
  static const String householdId = String.fromEnvironment(
    'HOUSEHOLD_ID',
    defaultValue: 'heladera-familia-lorena-horacio-ulises',
  );

  /// Endpoint del relay que envía las notificaciones FCM.
  ///
  /// Se puede compilar con `--dart-define=NOTIFY_RELAY_URL=...` o configurar
  /// desde Firestore en `households/{householdId}/config/notifications`.
  static const String notifyRelayUrl = String.fromEnvironment(
    'NOTIFY_RELAY_URL',
    defaultValue: '',
  );

  /// Secreto compartido con el relay. No es una credencial de Firebase.
  static const String notifyRelaySecret = String.fromEnvironment(
    'NOTIFY_RELAY_SECRET',
    defaultValue: '',
  );
}
