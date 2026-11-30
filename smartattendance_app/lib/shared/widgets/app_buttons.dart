// ============================================================================
// ARCHIVO: app_buttons.dart
// QUÉ HACE: Provee el botón de autenticación federada con Google en estilo
//           iOS Liquid Glass + Material Expressive, adaptable a claro y oscuro.
// PARA QUÉ SIRVE: Permite iniciar sesión con Google OAuth (`id_token`) sin
//                 romper la armonía visual translúcida de la pantalla Login.
// CÓMO FUNCIONA: Combina `ClipRRect` + `BackdropFilter(18px)` con superficie
//                translúcida, emblema vectorial "G" sin depender de red y
//                objetivo táctil mínimo de 50dp accesible.
// POR QUÉ: Depura métodos zombis no usados y cumple SRP (< 199 líneas).
// ============================================================================

import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

/// Kit de botones corporativos Liquid Glass para autenticación federada.
abstract final class AppButtons {
  /// Botón "Continuar con Google" conectado al flujo OAuth (`POST /auth/google`).
  ///
  /// Entradas: [context] para tokens de tema, [onPressed] nulo cuando está
  /// cargando y [text] opcional. Salida: [Widget] accesible de altura mínima 50dp.
  static Widget googleAuth({
    required BuildContext context,
    required VoidCallback? onPressed,
    String text = 'Continuar con Google',
  }) {
    final isDark = context.isDark;
    final glassStart = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : Colors.white.withValues(alpha: 0.86);
    final glassEnd = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : const Color(0xFFF1F5F9).withValues(alpha: 0.78);
    final labelColor = isDark ? Colors.white : const Color(0xFF0F172A);

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [glassStart, glassEnd],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.08),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              borderRadius: BorderRadius.circular(16),
              onPressed: onPressed,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _GoogleBadge(),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: labelColor,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.25,
                      ),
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

/// Insignia local minimalista de Google sin dependencia de red ni parpadeos.
class _GoogleBadge extends StatelessWidget {
  const _GoogleBadge();

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isDark ? Colors.white : const Color(0xFFF8FAFC),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: const Text(
        'G',
        style: TextStyle(
          color: Color(0xFF2563EB),
          fontSize: 14,
          fontWeight: FontWeight.w800,
          height: 1.0,
        ),
      ),
    );
  }
}
