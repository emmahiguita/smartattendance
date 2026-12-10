// ============================================================================
// ARCHIVO: status_states_view.dart
// QUÉ HACE: Componentes reutilizables para estados operacionales: Loading,
//           Empty y Success, además de re-exportar Error y Unauthorized.
// PARA QUÉ SIRVE: Unifica la retroalimentación visual y accesible en pantallas.
// CÓMO FUNCIONA: Widgets sin estado + `AppSuccessCheck` con `AnimationController`
//                liberado en `dispose()`.
// POR QUÉ: Aplica SRP y cumple límite estricto < 199 líneas físicas.
// ============================================================================

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

export 'status_states_error.dart';

/// Estado de Carga (`Loading`) centrado y accesible.
class AppLoadingState extends StatelessWidget {
  final String message;
  const AppLoadingState({super.key, this.message = 'Cargando información…'});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDesignTokens.space24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
            const SizedBox(height: AppDesignTokens.space16),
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

/// Estado Vacío (`Empty`) con acción opcional accesible (>= 48dp).
class AppEmptyState extends StatelessWidget {
  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  const AppEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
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
                color: context.cBackgroundSecondary,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 28, color: context.cTextSecondary),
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
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppDesignTokens.space16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(120, AppDesignTokens.minTouchTargetSize),
                ),
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Estado de Éxito (`Success`) con check animado sobrio.
class AppSuccessCheck extends StatefulWidget {
  final String message;
  final VoidCallback? onDone;
  final Duration duration;

  const AppSuccessCheck({
    super.key,
    required this.message,
    this.onDone,
    this.duration = AppDesignTokens.durationSuccess,
  });

  @override
  State<AppSuccessCheck> createState() => _AppSuccessCheckState();
}

class _AppSuccessCheckState extends State<AppSuccessCheck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _scaleAnimation = CurvedAnimation(
      parent: _controller,
      curve: AppDesignTokens.curveBounce,
    );
    _controller.forward().then((_) => widget.onDone?.call());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ScaleTransition(
            scale: _scaleAnimation,
            child: Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: AppColors.systemGreen,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded, color: Colors.white, size: 36),
            ),
          ),
          const SizedBox(height: AppDesignTokens.space16),
          Text(
            widget.message,
            style: AppDesignTokens.title(color: context.cTextPrimary, fontSize: 17),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
