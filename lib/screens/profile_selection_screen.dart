import 'package:flutter/material.dart';

import '../models/family_profile.dart';

/// Pantalla de bienvenida para elegir el perfil de este celular.
class ProfileSelectionScreen extends StatelessWidget {
  const ProfileSelectionScreen({
    super.key,
    required this.onSelected,
    this.current,
  });

  final FamilyProfile? current;
  final ValueChanged<FamilyProfile> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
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
                      child: Icon(
                        Icons.kitchen_rounded,
                        size: 40,
                        color: scheme.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    '¿Quién está usando\neste celular?',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'El perfil identifica quién agrega, cambia o compra productos. '
                    'No necesitás usuario ni contraseña.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 28),
                  for (var index = 0;
                      index < FamilyProfile.values.length;
                      index++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ProfileCard(
                        profile: FamilyProfile.values[index],
                        index: index,
                        selected: FamilyProfile.values[index] == current,
                        onTap: () => onSelected(FamilyProfile.values[index]),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    'Podés cambiarlo después tocando tu perfil arriba a la derecha.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Hoja para cambiar de perfil sin salir de la pantalla principal.
class ProfileSwitcherSheet extends StatelessWidget {
  const ProfileSwitcherSheet({
    super.key,
    required this.current,
    required this.onSelected,
  });

  final FamilyProfile current;
  final ValueChanged<FamilyProfile> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Cambiar de perfil',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'El perfil identifica quién hace cada cambio en este celular. '
              'No es una contraseña.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 18),
            for (var index = 0; index < FamilyProfile.values.length; index++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ProfileCard(
                  profile: FamilyProfile.values[index],
                  index: index,
                  selected: FamilyProfile.values[index] == current,
                  onTap: () {
                    Navigator.of(context).pop();
                    onSelected(FamilyProfile.values[index]);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Tarjeta reutilizable de un perfil familiar.
class ProfileCard extends StatelessWidget {
  const ProfileCard({
    super.key,
    required this.profile,
    required this.index,
    required this.selected,
    required this.onTap,
  });

  final FamilyProfile profile;
  final int index;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final backgrounds = <Color>[
      scheme.primaryContainer,
      scheme.secondaryContainer,
      scheme.tertiaryContainer,
    ];
    final foregrounds = <Color>[
      scheme.onPrimaryContainer,
      scheme.onSecondaryContainer,
      scheme.onTertiaryContainer,
    ];
    final background = backgrounds[index % backgrounds.length];
    final foreground = foregrounds[index % foregrounds.length];

    return Material(
      color: selected
          ? background
          : scheme.surfaceContainerHighest.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? scheme.primary : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: selected
                      ? foreground.withValues(alpha: 0.14)
                      : scheme.surface,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  profile.emoji,
                  style: const TextStyle(fontSize: 26),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: selected ? foreground : scheme.onSurface,
                          ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      profile.role,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: selected
                                ? foreground.withValues(alpha: 0.8)
                                : scheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.chevron_right_rounded,
                color: selected ? foreground : scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
