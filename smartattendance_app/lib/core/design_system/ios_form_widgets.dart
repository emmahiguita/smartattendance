// ============================================================================
// ARCHIVO: ios_form_widgets.dart
// QUÉ HACE: Agrupadores (`IosFormGroup`) y filas de campo (`IosFormFieldRow`)
//           estilo Apple iOS adaptados a modo claro y oscuro azul noche.
// PARA QUÉ SIRVE: Desacopla los controles de formulario de `ios_modal_scaffold`
//                 cumpliendo SRP y el límite de 199 líneas físicas.
// CÓMO FUNCIONA: Renderiza encabezados en mayúsculas, divisores de 0.6px y
//                campos `TextField` sin bordes redundantes con alto contraste.
// POR QUÉ: Evita cajas pesadas y mantiene legibilidad en ambos temas.
// ============================================================================

import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Grupo de campos de formulario con cabecera y divisores finos estilo iOS.
class IosFormGroup extends StatelessWidget {
  const IosFormGroup({super.key, this.header, required this.children});

  final String? header;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (header != null)
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 6),
              child: Text(
                header!.toUpperCase(),
                style: TextStyle(
                  fontSize: 11.2,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: context.cTextSecondary,
                ),
              ),
            ),
          Divider(height: 1, thickness: 0.6, color: context.cBorder),
          for (final child in children) ...[
            child,
            Divider(height: 1, thickness: 0.6, color: context.cBorder),
          ],
        ],
      );
}

/// Fila de campo de texto limpia dentro de un `IosFormGroup`.
class IosFormFieldRow extends StatelessWidget {
  const IosFormFieldRow({
    super.key,
    required this.label,
    required this.placeholder,
    required this.controller,
    this.keyboardType = TextInputType.text,
    this.textCapitalization = TextCapitalization.none,
    this.onChanged,
    this.prefixIcon,
    this.trailing,
  });

  final String label, placeholder;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onChanged;
  final IconData? prefixIcon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                keyboardType: keyboardType,
                textCapitalization: textCapitalization,
                onChanged: onChanged,
                style: TextStyle(fontSize: 14, color: context.cTextPrimary),
                decoration: InputDecoration(
                  isDense: true,
                  labelText: label,
                  hintText: placeholder,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  prefixIcon: prefixIcon == null
                      ? null
                      : Icon(
                          prefixIcon,
                          size: 18,
                          color: context.cTextSecondary,
                        ),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing!,
            ],
          ],
        ),
      );
}
