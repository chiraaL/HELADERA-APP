import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Reproductor del sonido corto de "pop".
///
/// En Android se apoya en `SoundPool` mediante un canal nativo, para que el
/// sonido tenga poca latencia y no dependa de un paquete externo.
abstract interface class PopSoundPlayer {
  Future<void> play();

  Future<void> dispose();
}

class PopSoundService implements PopSoundPlayer {
  static const MethodChannel _channel = MethodChannel(
    'com.heladera.heladera_app/sound',
  );

  @override
  Future<void> play() async {
    try {
      await _channel.invokeMethod<void>('playPop');
    } on MissingPluginException {
      // En pruebas o en plataformas sin el canal nativo no hay sonido.
    } catch (error) {
      debugPrint('No se pudo reproducir el sonido: $error');
    }
  }

  @override
  Future<void> dispose() async {}
}
