// ============================================================================
// ARCHIVO: professional_date_picker_row.dart
// QUÉ HACE: Renderiza la fila visual estilo iOS del selector de fecha con
//           icono, etiqueta, valor formateado, chip de edad y divisor fino.
// PARA QUÉ SIRVE: Separa la presentación pura del diálogo de fecha.
// CÓMO FUNCIONA: Recibe callbacks `onTap` y `onClear` más texto de error.
// POR QUÉ: Cumple SRP y mantiene `professional_date_picker.dart` < 199 líneas.
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Fila visual iOS para el selector de fecha de nacimiento.
class ProfessionalDatePickerRow extends StatelessWidget {
  const ProfessionalDatePickerRow({
    super.key,
    required this.label,
    required this.formattedDate,
    required this.age,
    required this.enabled,
    required this.hasSelection,
    required this.onTap,
    required this.onClear,
    this.errorText,
  });

  final String label;
  final String? formattedDate;
  final int? age;
  final bool enabled;
  final bool hasSelection;
  final VoidCallback onTap;
  final VoidCallback onClear;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.07)
                        : Colors.black.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Icon(CupertinoIcons.calendar, size: 15, color: context.cTextPrimary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: context.cTextSecondary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formattedDate ?? 'Seleccionar en calendario',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: formattedDate != null ? FontWeight.w500 : FontWeight.w400,
                          color: formattedDate != null
                              ? context.cTextPrimary
                              : context.cTextSecondary.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ),
                if (age != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    margin: const EdgeInsets.only(right: 4),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: context.cBorder, width: 0.5),
                    ),
                    child: Text(
                      '$age años',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: context.cTextPrimary),
                    ),
                  ),
                if (hasSelection && enabled)
                  GestureDetector(
                    onTap: onClear,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(CupertinoIcons.clear_circled_solid, size: 16, color: context.cTextSecondary),
                    ),
                  )
                else
                  Icon(CupertinoIcons.chevron_forward, size: 14, color: context.cTextSecondary),
              ],
            ),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(left: 40, bottom: 4),
            child: Text(errorText!, style: const TextStyle(fontSize: 11, color: AppColors.systemRed)),
          ),
        Divider(height: 1, thickness: 0.5, color: context.cBorder),
      ],
    );
  }
}
