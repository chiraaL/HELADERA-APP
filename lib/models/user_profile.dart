/// Perfil de usuario de este celular.
///
/// Cada persona elige su propio nombre de identificación. No es una
/// autenticación: solo identifica quién hizo cada cambio en la heladera.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    this.emoji = '👤',
  });

  final String id;
  final String name;
  final String emoji;

  /// Crea un perfil con un id único y el nombre dado.
  factory UserProfile.create(String name) {
    final clean = name.trim();
    return UserProfile(
      id: 'user_${DateTime.now().microsecondsSinceEpoch}_${clean.toLowerCase().replaceAll(RegExp(r'\s+'), '_')}',
      name: clean,
    );
  }

  /// Reconstruye un perfil desde JSON (shared_preferences).
  static UserProfile? fromJson(Map<String, dynamic>? json) {
    if (json == null) return null;
    final id = json['id'] as String? ?? '';
    final name = json['name'] as String? ?? '';
    if (id.isEmpty || name.isEmpty) return null;
    return UserProfile(
      id: id,
      name: name,
      emoji: json['emoji'] as String? ?? '👤',
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'emoji': emoji,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserProfile && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
