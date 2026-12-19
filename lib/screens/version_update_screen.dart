import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/version_service.dart';
import '../theme/app_theme.dart';

/// Pantalla que se muestra cuando hay una actualización disponible.
///
/// Si [version.forceUpdate] es true, no hay forma de saltarse la
/// actualización: la app no arranca hasta que el usuario se vaya a descargar
/// el APK nuevo.
class VersionUpdateScreen extends StatelessWidget {
  const VersionUpdateScreen({
    super.key,
    required this.version,
    required this.onUpdateChecked,
  });

  final AppVersionInfo version;
  final VoidCallback onUpdateChecked;

  Future<void> _openDownloadUrl() async {
    final url = version.downloadUrl;
    if (url.isEmpty) return;
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return MaterialApp(
      title: 'Heladera App',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: const Icon(
                          Icons.update_rounded,
                          size: 40,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Nueva versión disponible',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Versión actual: ${version.latestVersion}',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (version.changelog.isNotEmpty) ...[
                      Text(
                        'Novedades:',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        version.changelog,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                    Text(
                      version.forceUpdate
                          ? 'Esta actualización es obligatoria para seguir usando la app.'
                          : 'Descargá el APK e instalalo para actualizar.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (version.downloadUrl.isNotEmpty) ...[
                      FilledButton(
                        onPressed: _openDownloadUrl,
                        child: const Text('Descargar actualización'),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Luego de descargarlo, abrí el archivo para instalar la nueva versión.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (!version.forceUpdate) ...[
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: onUpdateChecked,
                        child: const Text('Más tarde'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
