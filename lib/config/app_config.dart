/// Configuración compartida de la app.
///
/// El `householdId` (código de familia) ya no es un valor fijo de compilación:
/// lo elige cada usuario al instalar la app (generar o ingresar código) y se
/// guarda localmente. Se usa el ID legacy solo para migrar datos existentes la
/// primera vez.
abstract final class AppConfig {
  /// Identificador del hogar usado antes de introducir los códigos de familia.
  /// Se mantiene solo para migrar los datos del primer usuario a su propio
  /// código de familia sin perder nada.
  static const String legacyHouseholdId =
      'heladera-familia-lorena-horacio-ulises';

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
