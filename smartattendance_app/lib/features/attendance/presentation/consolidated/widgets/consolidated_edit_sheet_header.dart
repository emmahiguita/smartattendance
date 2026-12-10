// ============================================================================
// ARCHIVO: consolidated_edit_sheet_header.dart
// QUÉ HACE: Renderiza la cabecera y la barra de acciones inferior (Cancelar /
//           Guardar) del modal de edición/creación del Consolidado.
// PARA QUÉ SIRVE: Separa la presentación de controles de borde de
//                 `consolidated_edit_sheet.dart`.
// CÓMO FUNCIONA: Widgets sin estado con soporte de indicador de carga e iOS.
// POR QUÉ: Cumple SRP y mantiene `consolidated_edit_sheet.dart` < 199 líneas.
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../../../core/theme/app_theme.dart';
import '../models/consolidated_record.dart';

/// Cabecera del modal de edición o creación manual de asistencia.
class ConsolidatedEditSheetHeader extends StatelessWidget {
  const ConsolidatedEditSheetHeader({
    super.key,
    required this.isCreateMode,
    required this.record,
    required this.onClose,
  });

  final bool isCreateMode;
  final ConsolidatedRecord? record;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final r = record;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isCreateMode ? 'Registrar Asistencia Manual' : 'Editar Asistencia Completa',
                style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, color: context.cTextPrimary),
              ),
              Text(
                r != null ? '${r.colaborador} · CC ${r.cedula}' : 'Selecciona el colaborador, sede y horario',
                style: TextStyle(fontSize: 12, color: context.cTextSecondary),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: onClose,
          icon: const Icon(CupertinoIcons.clear_circled_solid, size: 22),
          color: context.cTextSecondary,
        ),
      ],
    );
  }
}

/// Barra inferior de acciones del modal (Cancelar / Guardar).
class ConsolidatedEditSheetActions extends StatelessWidget {
  const ConsolidatedEditSheetActions({
    super.key,
    required this.isSaving,
    required this.isCreateMode,
    required this.onCancel,
    required this.onSubmit,
  });

  final bool isSaving;
  final bool isCreateMode;
  final VoidCallback onCancel;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: isSaving ? null : onCancel,
            child: const Text('Cancelar'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: FilledButton(
            onPressed: isSaving ? null : onSubmit,
            child: isSaving
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: isDark ? Colors.black : Colors.white),
                  )
                : Text(
                    isCreateMode ? 'Registrar Asistencia' : 'Guardar Información',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
          ),
        ),
      ],
    );
  }
}
