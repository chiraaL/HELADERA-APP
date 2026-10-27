import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// Identificador estable de este celular.
///
/// Se usa para no enviar la notificación push al dispositivo que hizo el
/// cambio. No identifica a la persona: eso lo hace [FamilyProfile].
class DeviceService {
  static const String _deviceKey = 'heladera.device.v1';

  Future<String> loadOrCreate() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_deviceKey);
    if (existing != null && existing.isNotEmpty) return existing;

    final random = Random();
    final id = '${DateTime.now().microsecondsSinceEpoch}'
        '_${random.nextInt(1 << 32)}';
    await prefs.setString(_deviceKey, id);
    return id;
  }
}
