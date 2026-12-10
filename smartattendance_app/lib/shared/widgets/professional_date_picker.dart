// ============================================================================
// ARCHIVO: professional_date_picker.dart
// QUÉ HACE: Selector de fecha de nacimiento estilo iOS con cálculo automático
//           de edad y validación integrada en `FormField`.
// PARA QUÉ SIRVE: Captura fechas de nacimiento en perfiles y formularios.
// CÓMO FUNCIONA: Gestiona estado `_selectedDate`, abre `showDatePicker` en
//                modo año y delega la fila visual a `ProfessionalDatePickerRow`.
// POR QUÉ: Aplica SRP y cumple límite estricto < 199 líneas físicas.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'professional_date_picker_row.dart';

/// Selector de fecha de nacimiento con cálculo automático de edad.
class ProfessionalDatePicker extends StatefulWidget {
  final String label;
  final DateTime? initialDate;
  final ValueChanged<DateTime?> onChanged;
  final String? Function(DateTime?)? validator;
  final bool enabled;

  const ProfessionalDatePicker({
    super.key,
    this.label = 'Fecha de Nacimiento',
    this.initialDate,
    required this.onChanged,
    this.validator,
    this.enabled = true,
  });

  @override
  State<ProfessionalDatePicker> createState() => _ProfessionalDatePickerState();
}

class _ProfessionalDatePickerState extends State<ProfessionalDatePicker> {
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate;
  }

  @override
  void didUpdateWidget(covariant ProfessionalDatePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialDate != oldWidget.initialDate) {
      _selectedDate = widget.initialDate;
    }
  }

  int? get _calculateAge {
    final date = _selectedDate;
    if (date == null) return null;
    final now = DateTime.now();
    var age = now.year - date.year;
    if (now.month < date.month || (now.month == date.month && now.day < date.day)) {
      age--;
    }
    return age >= 0 ? age : 0;
  }

  Future<void> _pickDate() async {
    if (!widget.enabled) return;
    final now = DateTime.now();
    final firstDate = DateTime(1940, 1, 1);
    final lastDate = DateTime(now.year - 14, now.month, now.day);
    final def = _selectedDate ?? DateTime(now.year - 25, 1, 1);
    final initial = def.isBefore(firstDate)
        ? firstDate
        : (def.isAfter(lastDate) ? lastDate : def);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: now,
      helpText: 'SELECCIONAR FECHA DE NACIMIENTO',
      cancelText: 'CANCELAR',
      confirmText: 'SELECCIONAR',
      fieldLabelText: 'Fecha',
      initialDatePickerMode: DatePickerMode.year,
    );

    if (picked != null) {
      setState(() => _selectedDate = picked);
      widget.onChanged(picked);
    }
  }

  void _clearDate() {
    setState(() => _selectedDate = null);
    widget.onChanged(null);
  }

  @override
  Widget build(BuildContext context) {
    final formattedDate =
        _selectedDate != null ? DateFormat('dd/MM/yyyy').format(_selectedDate!) : null;
    return FormField<DateTime>(
      initialValue: _selectedDate,
      validator: (_) => widget.validator?.call(_selectedDate),
      builder: (state) => ProfessionalDatePickerRow(
        label: widget.label,
        formattedDate: formattedDate,
        age: _calculateAge,
        enabled: widget.enabled,
        hasSelection: _selectedDate != null,
        onTap: _pickDate,
        onClear: _clearDate,
        errorText: state.hasError ? state.errorText : null,
      ),
    );
  }
}
