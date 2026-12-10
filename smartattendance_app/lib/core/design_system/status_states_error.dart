// ============================================================================
// ARCHIVO: status_states_error.dart
// QUÉ HACE: Componentes reutilizables para estados de error (`AppErrorState`)
//           y acceso restringido (`AppUnauthorizedState`).
// PARA QUÉ SIRVE: Mantiene consistencia visual y accesibilidad táctil (>= 48dp)
//                 en respuestas de error o permisos insuficientes.
// CÓMO FUNCIONA: Renderiza icono circular semántico, título, descripción y
//                botón de reintento opcional.
// POR QUÉ: Separa estados de fallo de `status_states_view.dart` (< 199 líneas).
// ============================================================================

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Estado de Error con botón de reintento accesible.
class AppErrorState extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback? onRetry;

  const AppErrorState({
    super.key,
    this.title = 'No se pudo completar la operación',
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDesignTokens.space24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.systemRed.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                size: 28,
                color: AppColors.systemRed,
              ),
            ),
            const SizedBox(height: AppDesignTokens.space16),
            Text(
              title,
              style: AppDesignTokens.title(color: context.cTextPrimary, fontSize: 17),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              message,
              style: TextStyle(color: context.cTextSecondary, fontSize: 13.5),
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AppDesignTokens.space16),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(120, AppDesignTokens.minTouchTargetSize),
                ),
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reintentar'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Estado de Acceso Restringido (Unauthorized).
class AppUnauthorizedState extends StatelessWidget {
  final String message;
  final VoidCallback? onAction;

  const AppUnauthorizedState({
    super.key,
    this.message = 'No tienes permisos asignados para acceder a esta sección.',
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDesignTokens.space24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.systemOrange.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_outline_rounded,
                size: 28,
                color: AppColors.systemOrange,
              ),
            ),
            const SizedBox(height: AppDesignTokens.space16),
            Text(
              'Acceso restringido',
              style: AppDesignTokens.title(color: context.cTextPrimary, fontSize: 17),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              style: TextStyle(color: context.cTextSecondary, fontSize: 13.5),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
