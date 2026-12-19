import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';

/// Guarda el perfil de usuario elegido en este celular.
///
/// No es una autenticación: solo identifica quién está usando la app.
class ProfileService {
  static const String _profileKey = 'heladera.user_profile.v1';

  Future<UserProfile?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_profileKey);
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>?);
    } catch (error) {
      print('No se pudo leer el perfil de usuario: $error');
      return null;
    }
  }

  Future<void> save(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, jsonEncode(profile.toJson()));
  }
}
