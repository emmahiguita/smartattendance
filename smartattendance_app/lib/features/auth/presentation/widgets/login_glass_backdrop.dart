// ============================================================================
// ARCHIVO: login_glass_backdrop.dart
// QUÉ HACE: Renderiza el fondo fotográfico corporativo con desenfoque Gaussiano
//           Liquid Glass (24px) y velo limpio en modo oscuro azul noche.
// PARA QUÉ SIRVE: Desacopla la capa visual de fondo de `login_screen.dart`.
// CÓMO FUNCIONA: Combina `Image(AppAssets.fondoPantalla)` dentro de
//                `RepaintBoundary` y `BackdropFilter(24px)`.
// POR QUÉ: Cumple SRP, evita halos decorativos artificiales y conserva < 199 líneas.
// ============================================================================

import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_theme.dart';

/// Fondo Liquid Glass iOS para la pantalla de inicio de sesión.
class LoginGlassBackdrop extends StatelessWidget {
  const LoginGlassBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;

    return Stack(
      fit: StackFit.expand,
      children: [
        const Positioned.fill(
          child: RepaintBoundary(
            child: Image(
              image: AssetImage(AppAssets.fondoPantalla),
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),
          ),
        ),
        Positioned.fill(
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF060E1C).withValues(alpha: 0.86)
                      : const Color(0xFFE2E8F0).withValues(alpha: 0.64),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
