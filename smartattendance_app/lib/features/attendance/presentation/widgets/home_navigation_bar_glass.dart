// ============================================================================
// ARCHIVO: home_navigation_bar_glass.dart
// QUÉ HACE: Renderiza la cápsula flotante Liquid Glass iOS sin borde, la
//           píldora activa azul real y cada ítem interactivo del dock inferior.
// PARA QUÉ SIRVE: Separa la capa visual del dock de la lógica de gestos/resortes
//                 en `home_navigation_bar.dart` aplicando SRP y < 199 líneas.
// CÓMO FUNCIONA: Combina `ClipRRect` + `BackdropFilter(24px)` translúcido sin
//                borde duro, interpolación de color por proximidad y semántica.
// POR QUÉ: Evita archivos monolíticos y ofrece acabado Liquid Glass iOS real.
// ============================================================================

import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

/// Especificación inmutable de un destino dentro del dock inferior.
typedef NavSpec = ({
  int index,
  IconData icon,
  IconData activeIcon,
  String label,
});

/// Construye la lista ordenada de destinos del dock según rol administrativo.
List<NavSpec> buildDockNavSpecs({required bool isAdmin}) => [
      (index: 0, icon: CupertinoIcons.house, activeIcon: CupertinoIcons.house_fill, label: 'Inicio'),
      if (isAdmin)
        (index: 1, icon: CupertinoIcons.person_2, activeIcon: CupertinoIcons.person_2_fill, label: 'Equipos'),
      (index: 2, icon: CupertinoIcons.map, activeIcon: CupertinoIcons.map_fill, label: 'Mapa'),
      (index: 3, icon: CupertinoIcons.person, activeIcon: CupertinoIcons.person_fill, label: 'Perfil'),
    ];

/// Cápsula flotante Liquid Glass iOS sin borde con desenfoque real (24px).
class LiquidGlassDockCapsule extends StatelessWidget {
  const LiquidGlassDockCapsule({
    super.key,
    required this.isDark,
    required this.child,
  });

  final bool isDark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final topGlass = isDark
        ? const Color(0xFF0E1D34).withValues(alpha: 0.72)
        : Colors.white.withValues(alpha: 0.76);
    final bottomGlass = isDark
        ? const Color(0xFF07101E).withValues(alpha: 0.64)
        : const Color(0xFFEEF4FC).withValues(alpha: 0.68);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.48)
                : const Color(0xFF00245C).withValues(alpha: 0.16),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [topGlass, bottomGlass],
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Píldora activa azul real que desliza suavemente bajo la pestaña seleccionada.
class RoyalBlueActivePill extends StatelessWidget {
  const RoyalBlueActivePill({super.key});

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF005AC8), Color(0xFF003885)],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF003885).withValues(alpha: 0.34),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
      );
}

/// Ítem individual del dock con interpolación de color y accesibilidad táctil.
class LiquidGlassDockItem extends StatelessWidget {
  const LiquidGlassDockItem({
    super.key,
    required this.spec,
    required this.slotIndex,
    required this.currentSlot,
    required this.isDark,
  });

  final NavSpec spec;
  final int slotIndex;
  final double currentSlot;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final proximity = Curves.easeOut
        .transform((1.0 - (currentSlot - slotIndex).abs()).clamp(0.0, 1.0));
    final isFocused = proximity > 0.52;
    final idleColor = isDark ? Colors.white70 : const Color(0xFF0F172A);
    final itemColor =
        Color.lerp(idleColor, Colors.white, proximity) ?? idleColor;

    return Expanded(
      child: Semantics(
        selected: isFocused,
        button: true,
        label: spec.label,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isFocused ? spec.activeIcon : spec.icon,
              size: 18,
              color: itemColor,
            ),
            const SizedBox(height: 1.5),
            Text(
              spec.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.0,
                height: 1.05,
                letterSpacing: -0.15,
                fontWeight: isFocused ? FontWeight.w800 : FontWeight.w700,
                color: itemColor,
                fontFeatures: AppTheme.editorialFeatures,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
