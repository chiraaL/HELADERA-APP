import 'package:shared_preferences/shared_preferences.dart';

import '../models/family_profile.dart';

/// Guarda el perfil elegido en este celular.
///
/// No es una autenticación: solo identifica quién está usando la app.
class ProfileService {
  static const String _profileKey = 'heladera.profile.v1';

  Future<FamilyProfile?> load() async {
    final prefs = await SharedPreferences.getInstance();
    return FamilyProfile.fromId(prefs.getString(_profileKey));
  }

  Future<void> save(FamilyProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, profile.id);
  }
}
