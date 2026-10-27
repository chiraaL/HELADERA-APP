/// Perfiles familiares que pueden usar la app.
///
/// No hay contraseñas: el perfil identifica quién hizo cada cambio en el
/// dispositivo. Se elige una vez y se puede cambiar desde la pantalla principal.
enum FamilyProfile {
  lorena(
    id: 'lorena',
    name: 'Lorena',
    role: 'Mamá',
    emoji: '👩',
  ),
  horacio(
    id: 'horacio',
    name: 'Horacio',
    role: 'Papá',
    emoji: '👨',
  ),
  ulises(
    id: 'ulises',
    name: 'Ulises',
    role: 'Hijo',
    emoji: '🧑',
  );

  const FamilyProfile({
    required this.id,
    required this.name,
    required this.role,
    required this.emoji,
  });

  final String id;
  final String name;
  final String role;
  final String emoji;

  static FamilyProfile? fromId(String? id) {
    if (id == null) return null;
    for (final profile in values) {
      if (profile.id == id) return profile;
    }
    return null;
  }
}
