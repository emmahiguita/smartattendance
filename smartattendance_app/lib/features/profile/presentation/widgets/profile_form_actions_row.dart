// ============================================================================
// ARCHIVO: profile_form_actions_row.dart
// QUÉ HACE: Barra de botones Cancelar y Guardar cambios del formulario de perfil.
// PARA QUÉ SIRVE: Desacopla la botonera final de `profile_form_fields.dart`.
// CÓMO FUNCIONA: Botones adaptativos con estado de carga e iconos Cupertino.
// POR QUÉ: Cumple SRP y mantiene `profile_form_fields.dart` < 199 líneas.
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

/// Fila de acciones inferior (Cancelar / Guardar cambios) del editor de perfil.
class ProfileFormActionsRow extends StatelessWidget {
  const ProfileFormActionsRow({
    super.key,
    required this.saving,
    required this.onSave,
  });

  final bool saving;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Row(
      children: [
        Expanded(
          flex: 4,
          child: SizedBox(
            height: 44,
            child: OutlinedButton(
              onPressed: saving ? null : () => Navigator.of(context).maybePop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: context.cTextPrimary,
                side: BorderSide(color: context.cBorder, width: 0.8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: const Text(
                'Cancelar',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 6,
          child: SizedBox(
            height: 44,
            child: FilledButton(
              onPressed: saving ? null : onSave,
              style: FilledButton.styleFrom(
                backgroundColor: isDark ? Colors.white : const Color(0xFF0F172A),
                foregroundColor: isDark ? Colors.black : Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: saving
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: isDark ? Colors.black : Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(CupertinoIcons.checkmark_alt, size: 16),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Guardar cambios',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
