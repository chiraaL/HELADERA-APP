import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Información de versión disponible en Firestore.
class AppVersionInfo {
  const AppVersionInfo({
    required this.latestVersion,
    required this.minVersion,
    required this.downloadUrl,
    required this.changelog,
    this.forceUpdate = false,
  });

  final String latestVersion;
  final String minVersion;
  final String downloadUrl;
  final String changelog;
  final bool forceUpdate;

  /// Devuelve true si la versión instalada es menor a [minVersion]
  /// (la app no funcionaría y debe actualizarse obligatoriamente).
  bool isBelowMinimum(String currentVersion) {
    return _compare(currentVersion, minVersion) < 0;
  }

  /// Devuelve true si hay una versión más nueva disponible.
  bool hasUpdate(String currentVersion) {
    return _compare(currentVersion, latestVersion) < 0;
  }

  /// Compara dos versiones semánticas simples (ej. "1.7.2").
  /// Devuelve -1 si a < b, 0 si son iguales, 1 si a > b.
  static int _compare(String a, String b) {
    final aParts = a.split('.').map(int.tryParse).map((e) => e ?? 0).toList();
    final bParts = b.split('.').map(int.tryParse).map((e) => e ?? 0).toList();
    final maxLen = aParts.length > bParts.length ? aParts.length : bParts.length;
    for (var i = 0; i < maxLen; i++) {
      final av = i < aParts.length ? aParts[i] : 0;
      final bv = i < bParts.length ? bParts[i] : 0;
      if (av < bv) return -1;
      if (av > bv) return 1;
    }
    return 0;
  }

  factory AppVersionInfo.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AppVersionInfo(
      latestVersion: data['latest_version'] as String? ?? '0.0.0',
      minVersion: data['min_version'] as String? ?? '0.0.0',
      downloadUrl: data['download_url'] as String? ?? '',
      changelog: data['changelog'] as String? ?? '',
      forceUpdate: data['force_update'] as bool? ?? false,
    );
  }
}

/// Servicio para verificar actualizaciones de la app desde Firestore.
class VersionService {
  VersionService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  /// Lee la versión instalada del paquete.
  Future<String> getInstalledVersion() async {
    final info = await PackageInfo.fromPlatform();
    return info.version;
  }

  /// Lee la información de versión desde Firestore.
  /// Devuelve null si no hay documento o falla la lectura.
  Future<AppVersionInfo?> getRemoteVersion() async {
    try {
      final doc = await _firestore
          .collection('app_config')
          .doc('latest')
          .get();
      if (!doc.exists) return null;
      return AppVersionInfo.fromFirestore(doc);
    } catch (error) {
      // Si no se puede leer (sin internet, reglas, etc.), no bloqueamos la app.
      return null;
    }
  }

  /// Verifica si hay actualización disponible.
  /// Devuelve null si no hay actualización o no se pudo verificar.
  Future<AppVersionInfo?> checkForUpdate() async {
    final remote = await getRemoteVersion();
    if (remote == null) return null;

    final current = await getInstalledVersion();
    if (remote.hasUpdate(current)) {
      return remote;
    }
    return null;
  }
}
