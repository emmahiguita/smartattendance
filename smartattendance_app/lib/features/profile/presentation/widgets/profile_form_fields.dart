// ============================================================================
// ARCHIVO: profile_form_fields.dart
// QUÉ HACE: Campos del formulario de edición de perfil estilo Apple iOS
//           con divisores finos de 0.5px, alto contraste y cero overflows.
// PARA QUÉ SIRVE: Renderiza los campos editables de identidad y contacto.
// CÓMO FUNCIONA: Filas compactas con icono neutro, etiqueta y `TextFormField`,
//                delegando la botonera final a `ProfileFormActionsRow`.
// POR QUÉ: Cumple SRP y límite estricto < 199 líneas físicas.
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/validators/input_validators.dart';
import '../../../../shared/widgets/professional_date_picker.dart';
import 'profile_form_actions_row.dart';

/// Formulario de edición de perfil estilo Apple iOS.
class ProfileFormFields extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController nombreCtrl, apellidoCtrl, correoCtrl, telefonoCtrl, direccionCtrl;
  final DateTime? fechaNacimiento;
  final ValueChanged<DateTime?> onFechaChanged;
  final bool saving;
  final VoidCallback onSave, onFieldChanged;

  const ProfileFormFields({
    super.key,
    required this.formKey,
    required this.nombreCtrl,
    required this.apellidoCtrl,
    required this.correoCtrl,
    required this.telefonoCtrl,
    required this.direccionCtrl,
    required this.fechaNacimiento,
    required this.onFechaChanged,
    required this.saving,
    required this.onSave,
    required this.onFieldChanged,
  });

  Widget _iosFieldRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String hint,
    required TextEditingController controller,
    TextInputType? keyboardType,
    ValueChanged<String>? onChanged,
    String? Function(String?)? validator,
  }) {
    final isDark = context.isDark;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.07) : Colors.black.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(icon, size: 15, color: context.cTextPrimary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: context.cTextSecondary)),
                    const SizedBox(height: 1),
                    TextFormField(
                      controller: controller,
                      keyboardType: keyboardType,
                      onChanged: onChanged,
                      validator: validator,
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: context.cTextPrimary),
                      decoration: InputDecoration(
                        hintText: hint,
                        hintStyle: TextStyle(fontSize: 14, color: context.cTextSecondary.withValues(alpha: 0.55)),
                        isDense: true,
                        filled: false,
                        contentPadding: const EdgeInsets.symmetric(vertical: 2),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        errorStyle: const TextStyle(fontSize: 11, height: 1.1),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, thickness: 0.5, color: context.cBorder),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Divider(height: 1, thickness: 0.5, color: context.cBorder),
          _iosFieldRow(
            context,
            icon: CupertinoIcons.person_fill,
            label: 'Nombre',
            hint: 'Ingresa tu nombre',
            controller: nombreCtrl,
            onChanged: (_) => onFieldChanged(),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'El nombre es obligatorio' : null,
          ),
          _iosFieldRow(
            context,
            icon: CupertinoIcons.person_crop_rectangle_fill,
            label: 'Apellido',
            hint: 'Ingresa tu apellido',
            controller: apellidoCtrl,
            validator: (v) => (v == null || v.trim().isEmpty) ? 'El apellido es obligatorio' : null,
          ),
          _iosFieldRow(
            context,
            icon: CupertinoIcons.mail_solid,
            label: 'Correo Electrónico',
            hint: 'correo@buentiempo.app',
            controller: correoCtrl,
            keyboardType: TextInputType.emailAddress,
            validator: InputValidators.validateEmail,
          ),
          ProfessionalDatePicker(
            label: 'Fecha de Nacimiento',
            initialDate: fechaNacimiento,
            onChanged: onFechaChanged,
          ),
          _iosFieldRow(
            context,
            icon: CupertinoIcons.phone_fill,
            label: 'Teléfono / Celular',
            hint: 'Ej: 300 123 4567',
            controller: telefonoCtrl,
            keyboardType: TextInputType.phone,
          ),
          _iosFieldRow(
            context,
            icon: CupertinoIcons.location_solid,
            label: 'Dirección de Residencia',
            hint: 'Ej: Calle 25 # 20-30, Dosquebradas',
            controller: direccionCtrl,
          ),
          const SizedBox(height: 20),
          ProfileFormActionsRow(saving: saving, onSave: onSave),
        ],
      ),
    );
  }
}
