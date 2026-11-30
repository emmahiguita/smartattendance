// ============================================================================
// ARCHIVO: app_dialogs.dart
// QUÉ HACE: Provee fábricas universales de diálogos Material 3 (`confirm`,
//           `promptText`, `info`) con estilos, iconos y acciones consistentes.
// CÓMO FUNCIONA: Envuelve `showDialog` + `AlertDialog` heredando `DialogThemeData`
//                global, gestionando el ciclo de vida de `TextEditingController`.
// POR QUÉ: Reemplaza diálogos dispersos y mezcla Cupertino/Material por una
//          API única, accesible y fácil de mantener (< 150 líneas).
// ============================================================================

import 'package:flutter/material.dart';

/// Utilidades universales de diálogos Material 3 para toda la aplicación.
abstract final class AppDialogs {
  // QUÉ HACE: Muestra un diálogo M3 de confirmación con soporte destructivo.
  // CÓMO: Usa el slot nativo `icon` de M3, botón cancelar (`TextButton`) y
  //       acción primaria (`FilledButton`) coloreada según `isDestructive`.
  // POR QUÉ: Garantiza jerarquía visual clara y previene eliminaciones accidentales.
  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String cancelLabel = 'Cancelar',
    String confirmLabel = 'Confirmar',
    bool isDestructive = false,
    IconData? icon,
  }) async {
    final scheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: icon != null
            ? Icon(
                icon,
                size: 26,
                color: isDestructive ? scheme.error : scheme.primary,
              )
            : null,
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(cancelLabel),
          ),
          FilledButton(
            style: isDestructive
                ? FilledButton.styleFrom(
                    backgroundColor: scheme.error,
                    foregroundColor: scheme.onError,
                  )
                : null,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  // QUÉ HACE: Muestra un diálogo M3 con campo de texto para crear o editar valores.
  // CÓMO: Crea y libera su propio `TextEditingController` de forma determinista.
  // POR QUÉ: Evita fugas de memoria y unifica la captura rápida en toda la app.
  static Future<String?> promptText(
    BuildContext context, {
    required String title,
    String? initialValue,
    String? hintText,
    String cancelLabel = 'Cancelar',
    String confirmLabel = 'Guardar',
    IconData? icon,
    TextCapitalization textCapitalization = TextCapitalization.words,
  }) async {
    final ctrl = TextEditingController(text: initialValue);
    try {
      final result = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: icon != null ? Icon(icon, size: 26) : null,
          title: Text(title),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            textCapitalization: textCapitalization,
            decoration: InputDecoration(hintText: hintText),
            onSubmitted: (_) => Navigator.pop(ctx, ctrl.text.trim()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(cancelLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child: Text(confirmLabel),
            ),
          ],
        ),
      );
      if (result == null || result.isEmpty) return null;
      return result;
    } finally {
      ctrl.dispose();
    }
  }

  // QUÉ HACE: Muestra un diálogo M3 informativo de una sola acción.
  // CÓMO: Renderiza `AlertDialog` con icono opcional y botón `FilledButton.tonal`.
  // POR QUÉ: Estándar limpio para avisos que requieren lectura explícita.
  static Future<void> info(
    BuildContext context, {
    required String title,
    required String message,
    String actionLabel = 'Entendido',
    IconData? icon,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: icon != null ? Icon(icon, size: 26) : null,
        title: Text(title),
        content: Text(message),
        actions: [
          FilledButton.tonal(
            onPressed: () => Navigator.pop(ctx),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}
