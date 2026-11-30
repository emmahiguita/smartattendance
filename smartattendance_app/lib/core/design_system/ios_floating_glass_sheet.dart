// ============================================================================
// ARCHIVO: ios_floating_glass_sheet.dart
// QUÉ HACE: Presenta vistas secundarias (Notificaciones, Detalle de Empleado,
//           Selector de Sedes y Documentos Legales) a pantalla completa limpia
//           y organizada con cabecera azul corporativa.
// CÓMO FUNCIONA: Usa `showGeneralDialog` con `Scaffold` de pantalla completa
//                (`maxWidth: 760` centrado en escritorio) y transición suave.
// POR QUÉ: Cumple "si tiene pantallas flotantes que sean completas" (< 115 líneas).
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
export 'ios_glass_menu.dart';

Future<T?> showIosFloatingGlassSheet<T>({
  required BuildContext context,
  required Widget child,
  String? title,
  String? subtitle,
  double maxHeightFactor = 1.0,
  bool showCloseButton = true,
}) {
  final disableAnim = MediaQuery.disableAnimationsOf(context);
  final isDark = Theme.of(context).brightness == Brightness.dark;

  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Cerrar',
    barrierColor: Colors.black.withValues(alpha: 0.45),
    transitionDuration:
        disableAnim ? Duration.zero : const Duration(milliseconds: 220),
    pageBuilder: (ctx, _, __) {
      final isDesktop = MediaQuery.sizeOf(ctx).width >= 760;
      return Scaffold(
        backgroundColor: isDark ? const Color(0xFF060E1C) : Colors.white,
        appBar: AppBar(
          backgroundColor:
              isDark ? const Color(0xFF041E42) : const Color(0xFF003882),
          foregroundColor: Colors.white,
          elevation: 0,
          toolbarHeight: subtitle != null ? 58 : 50,
          automaticallyImplyLeading: false,
          titleSpacing: 16,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (title != null)
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.25,
                    color: Colors.white,
                  ),
                ),
              if (subtitle != null)
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.88),
                  ),
                ),
            ],
          ),
          actions: [
            if (showCloseButton)
              IconButton(
                tooltip: 'Cerrar',
                onPressed: () {
                  HapticFeedback.selectionClick();
                  Navigator.pop(ctx);
                },
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints:
                  BoxConstraints(maxWidth: isDesktop ? 760 : double.infinity),
              child: SizedBox.expand(child: child),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (ctx, anim, secAnim, dialogChild) {
      if (disableAnim) return dialogChild;
      final curved = CurvedAnimation(
        parent: anim,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.03),
            end: Offset.zero,
          ).animate(curved),
          child: dialogChild,
        ),
      );
    },
  );
}
