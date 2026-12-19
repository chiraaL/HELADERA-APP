import 'user_profile.dart';

/// Tipo de suceso que se muestra en la actividad reciente.
enum ActivityType {
  purchase,
  outOfStock,
  added,
  deleted,
  restored;

  static ActivityType fromName(String? name) {
    for (final type in values) {
      if (type.name == name) return type;
    }
    return ActivityType.added;
  }
}

/// Un cambio realizado por un integrante de la familia.
class ActivityEvent {
  const ActivityEvent({
    required this.id,
    required this.type,
    required this.actorId,
    required this.actorName,
    required this.message,
    required this.createdAt,
    this.productCount = 0,
  });

  final String id;
  final ActivityType type;
  final String actorId;
  final String actorName;
  final String message;
  final DateTime createdAt;
  final int productCount;

  // El perfil de usuario se resuelve por nombre (actorName) en la UI, no por id.
  UserProfile? get actor => null;
}
