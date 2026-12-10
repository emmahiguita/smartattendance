// ============================================================================
// ARCHIVO: consolidated_edit_sheet.dart
// CAPA: Presentation / Consolidated / Widgets
// QUÉ HACE: Modal para crear o editar la información completa de la asistencia.
// PARA QUÉ SIRVE: Permite corregir o registrar asistencias reales en SQLite.
// CÓMO FUNCIONA: Orquesta fecha, entrada, salida, sede, estado, extras y
//                motivo delegando cabecera y botones a `consolidated_edit_sheet_header.dart`.
// POR QUÉ: Aplica SRP y cumple límite estricto < 199 líneas físicas.
// ============================================================================

import 'package:flutter/material.dart';
import '../../../../../core/theme/app_theme.dart';
import '../controllers/consolidated_attendance_controller.dart';
import '../models/consolidated_record.dart';
import 'consolidated_edit_admin_section.dart';
import 'consolidated_edit_sheet_header.dart';
import 'consolidated_edit_time_section.dart';

/// Hoja modal de creación manual y corrección administrativa de jornadas.
class ConsolidatedEditSheet extends StatefulWidget {
  const ConsolidatedEditSheet({
    super.key,
    required this.record,
    required this.controller,
    required this.availableZones,
  });

  final ConsolidatedRecord? record;
  final ConsolidatedAttendanceController controller;
  final List<String> availableZones;

  @override
  State<ConsolidatedEditSheet> createState() => _ConsolidatedEditSheetState();
}

class _ConsolidatedEditSheetState extends State<ConsolidatedEditSheet> {
  late DateTime _selectedDate;
  TimeOfDay? _entradaTime, _salidaTime;
  late String _selectedZone, _selectedStatus;
  int? _selectedWorkerId;
  late final TextEditingController _reasonCtrl, _extrasMinutesCtrl;
  List<Map<String, dynamic>> _workers = const [];
  bool _isSaving = false;
  String? _errorText;

  bool get _isCreateMode => widget.record == null;

  @override
  void initState() {
    super.initState();
    final r = widget.record;
    _selectedDate = r?.fecha ?? DateTime.now();
    _entradaTime = r?.entradaDateTime != null
        ? TimeOfDay.fromDateTime(r!.entradaDateTime!.toLocal())
        : (_isCreateMode ? const TimeOfDay(hour: 7, minute: 0) : null);
    _salidaTime = r?.salidaDateTime != null
        ? TimeOfDay.fromDateTime(r!.salidaDateTime!.toLocal())
        : (_isCreateMode ? const TimeOfDay(hour: 16, minute: 0) : null);
    _selectedZone = r?.zona ?? (widget.availableZones.firstOrNull ?? 'Planta Operativa Dosquebradas');
    _selectedStatus = r?.estado ?? 'Cerrada';
    _selectedWorkerId = r?.workerId;
    _extrasMinutesCtrl = TextEditingController(text: '${((r?.approvedSeconds ?? 0) ~/ 60)}');
    _reasonCtrl = TextEditingController(
      text: r?.reviewNote ?? (_isCreateMode ? 'Registro administrativo de asistencia' : ''),
    );

    widget.controller.getWorkers().then((list) {
      if (!mounted) return;
      setState(() {
        _workers = list;
        _selectedWorkerId ??= list.firstOrNull?['id'] as int?;
      });
    });
  }

  @override
  void dispose() {
    _extrasMinutesCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final reason = _reasonCtrl.text.trim();
    if (reason.isEmpty) {
      setState(() => _errorText = 'Ingresa el motivo o justificación de la operación.');
      return;
    }
    final minutes = int.tryParse(_extrasMinutesCtrl.text.trim()) ?? 0;
    if (minutes < 0 || minutes > 960) {
      setState(() => _errorText = 'Minutos fuera de rango válido (0 a 960).');
      return;
    }
    if (_isCreateMode && (_selectedWorkerId == null || _entradaTime == null)) {
      setState(() => _errorText = 'Selecciona un colaborador y la hora de entrada.');
      return;
    }

    setState(() { _isSaving = true; _errorText = null; });
    final messenger = ScaffoldMessenger.maybeOf(context);
    final rawStatus = _selectedStatus == 'Anulada' ? 'void' : (_selectedStatus == 'Cerrada' ? 'closed' : 'open');

    final success = _isCreateMode
        ? await widget.controller.createManualRecord(
            workerId: _selectedWorkerId!,
            workDate: _selectedDate,
            entradaTime: _entradaTime!,
            salidaTime: _salidaTime,
            zoneName: _selectedZone,
            status: rawStatus,
            approvedSeconds: minutes > 0 ? minutes * 60 : null,
            reason: reason,
          )
        : await widget.controller.saveCorrection(
            journeyId: widget.record!.journeyId,
            newZone: _selectedZone,
            newStatus: rawStatus,
            newApprovedSeconds: minutes > 0 ? minutes * 60 : null,
            reason: reason,
            newDate: _selectedDate,
            newEntradaTime: _entradaTime,
            newSalidaTime: _salidaTime,
            newWorkerId: _selectedWorkerId,
          );

    if (!mounted) return;
    setState(() => _isSaving = false);
    if (success) {
      Navigator.pop(context, true);
      messenger?.showSnackBar(SnackBar(
        content: Text(_isCreateMode ? 'Asistencia registrada con éxito.' : 'Información actualizada con éxito.'),
        behavior: SnackBarBehavior.floating,
      ));
    } else {
      setState(() => _errorText = 'No se pudo guardar en la base de datos local.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.record;
    final isDark = context.isDark;
    return Padding(
      padding: EdgeInsets.only(left: 20, right: 20, top: 14, bottom: MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            ConsolidatedEditSheetHeader(isCreateMode: _isCreateMode, record: r, onClose: () => Navigator.pop(context)),
            const Divider(height: 18),
            ConsolidatedEditTimeSection(
              selectedDate: _selectedDate,
              entradaTime: _entradaTime,
              salidaTime: _salidaTime,
              onDateChanged: (d) => setState(() => _selectedDate = d),
              onEntradaChanged: (t) => setState(() => _entradaTime = t),
              onSalidaChanged: (t) => setState(() {
                _salidaTime = t;
                if (t != null && _selectedStatus == 'Abierta') _selectedStatus = 'Cerrada';
              }),
            ),
            const SizedBox(height: 12),
            ConsolidatedEditAdminSection(
              selectedZone: _selectedZone,
              selectedStatus: _selectedStatus,
              availableZones: widget.availableZones,
              extrasCtrl: _extrasMinutesCtrl,
              reasonCtrl: _reasonCtrl,
              workers: _workers,
              selectedWorkerId: _selectedWorkerId,
              onWorkerChanged: (id) => setState(() => _selectedWorkerId = id),
              onZoneChanged: (z) => setState(() => _selectedZone = z),
              onStatusChanged: (s) => setState(() => _selectedStatus = s),
            ),
            if (r?.reviewedBy != null) ...[
              const SizedBox(height: 8),
              Text('Auditado por ${r!.reviewedBy} (${r.reviewedAt ?? ''})',
                  style: TextStyle(fontSize: 10.5, fontStyle: FontStyle.italic, color: context.cTextSecondary)),
            ],
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(_errorText!,
                  style: TextStyle(fontSize: 11.5, color: isDark ? Colors.red.shade300 : Colors.red.shade700, fontWeight: FontWeight.w600)),
            ],
            const SizedBox(height: 16),
            ConsolidatedEditSheetActions(
              isSaving: _isSaving,
              isCreateMode: _isCreateMode,
              onCancel: () => Navigator.pop(context),
              onSubmit: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
