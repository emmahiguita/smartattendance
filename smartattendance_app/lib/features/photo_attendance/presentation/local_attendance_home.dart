// ============================================================================
// ARCHIVO: local_attendance_home.dart
// QUÉ HACE: Directorio de colaboradores y selector de marcaciones fotográficas
//           estilo Apple iOS con recuperación de borradores y búsqueda en vivo.
// PARA QUÉ SIRVE: Permite iniciar marcaciones biométricas o editar asignaciones.
// CÓMO FUNCIONA: Filtra `localWorkersProvider` y delega cada tarjeta a
//                `LocalAttendanceWorkerTile` con despeje inferior seguro.
// POR QUÉ: Cumple SRP, 120 FPS en scroll y límite < 199 líneas físicas.
// ============================================================================

import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../data/capture_draft.dart';
import '../domain/photo_record.dart';
import 'local_attendance_worker_tile.dart';
import 'local_providers.dart';
import 'photo_capture_screen.dart';
import 'photo_history_screen.dart';
import 'worker_assignment_dialog.dart';
import 'worker_dialog.dart';

/// Pantalla de directorio de personal para marcación fotográfica local.
class LocalAttendanceHome extends ConsumerStatefulWidget {
  const LocalAttendanceHome({super.key, this.initialType});
  final String? initialType;

  @override
  ConsumerState<LocalAttendanceHome> createState() => _LocalAttendanceHomeState();
}

class _LocalAttendanceHomeState extends ConsumerState<LocalAttendanceHome> {
  String _search = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _recoverCapture());
  }

  Future<void> _recoverCapture() async {
    try {
      final draft = await CaptureDraft().recover();
      if (!mounted || draft == null) return;
      await Navigator.push(
        context,
        MaterialPageRoute<bool>(
          builder: (_) => PhotoCaptureScreen(
            worker: draft.worker,
            initialPath: draft.path,
            initialType: draft.type,
            initialCaptureId: draft.captureId,
          ),
        ),
      );
    } catch (_) {}
  }

  void _create() => WorkerDialog.open(context);

  Future<void> _openCapture(LocalWorker worker) async {
    if (widget.initialType != null) {
      await Navigator.push(
        context,
        MaterialPageRoute<bool>(
          builder: (_) => PhotoCaptureScreen(worker: worker, initialType: widget.initialType!),
        ),
      );
      return;
    }

    const types = [
      ('entrada', 'Inicio (Entrada)', CupertinoIcons.arrow_right_circle),
      ('salida_almuerzo', 'Salida a Almuerzo', CupertinoIcons.moon_zzz),
      ('regreso_almuerzo', 'Regreso de Almuerzo', CupertinoIcons.sunrise),
      ('salida', 'Salida Final', CupertinoIcons.arrow_left_circle),
    ];

    final chosen = await showCupertinoModalPopup<String>(
      context: context,
      builder: (_) => CupertinoActionSheet(
        title: Text(worker.name),
        message: const Text('Selecciona el tipo de marcación a registrar'),
        actions: [
          for (final t in types)
            CupertinoActionSheetAction(
              onPressed: () => Navigator.pop(context, t.$1),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(t.$3, size: 17),
                const SizedBox(width: 8),
                Text(t.$2),
              ]),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDestructiveAction: true,
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
      ),
    );

    if (!mounted || chosen == null) return;
    await Navigator.push(context, MaterialPageRoute<bool>(builder: (_) => PhotoCaptureScreen(worker: worker, initialType: chosen)));
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, bool isAdmin) => PreferredSize(
        preferredSize: const Size.fromHeight(54),
        child: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              decoration: BoxDecoration(
                color: context.cSurface.withValues(alpha: context.isDark ? 0.72 : 0.85),
                border: Border(bottom: BorderSide(color: context.cBorder.withValues(alpha: 0.6), width: 0.6)),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(children: [
                    IconButton(icon: const Icon(CupertinoIcons.back, size: 20), onPressed: () => Navigator.maybePop(context)),
                    const SizedBox(width: 4),
                    Text('Directorio de Personal', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: context.cTextPrimary)),
                    const Spacer(),
                    IconButton(tooltip: 'Historial', icon: const Icon(CupertinoIcons.clock, size: 19), onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const PhotoHistoryScreen()))),
                    if (isAdmin) IconButton(tooltip: 'Registrar', icon: const Icon(CupertinoIcons.person_add, size: 19, color: AppColors.primary), onPressed: _create),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final workers = ref.watch(localWorkersProvider);
    final isAdmin = ref.watch(localActorProvider).isAdmin;
    final bottomPad = MediaQuery.paddingOf(context).bottom + 24;

    return Scaffold(
      backgroundColor: context.cBackground,
      appBar: _buildAppBar(context, isAdmin),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                child: CupertinoSearchTextField(
                  placeholder: 'Buscar colaborador por nombre o cédula…',
                  onChanged: (text) => setState(() => _search = text.toLowerCase().trim()),
                ),
              ),
              Expanded(
                child: workers.when(
                  loading: () => const Center(child: CupertinoActivityIndicator()),
                  error: (_, __) => Center(
                    child: TextButton(onPressed: () => ref.invalidate(localWorkersProvider), child: const Text('Reintentar')),
                  ),
                  data: (rows) {
                    final filtered = rows.where((w) => w.name.toLowerCase().contains(_search) || w.document.contains(_search)).toList();
                    if (rows.isEmpty) {
                      return Center(child: Text('No hay colaboradores registrados.', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, color: context.cTextPrimary)));
                    }
                    if (filtered.isEmpty) {
                      return Center(child: Text('Sin coincidencias para "$_search"', style: TextStyle(fontSize: 12.5, color: context.cTextSecondary)));
                    }
                    return ListView.builder(
                      padding: EdgeInsets.fromLTRB(14, 14, 14, bottomPad),
                      itemCount: filtered.length,
                      itemBuilder: (_, i) => LocalAttendanceWorkerTile(
                        worker: filtered[i],
                        isAdmin: isAdmin,
                        onTap: () => _openCapture(filtered[i]),
                        onEditAssignment: () => showDialog<bool>(
                          context: context,
                          barrierDismissible: false,
                          builder: (_) => WorkerAssignmentDialog(worker: filtered[i]),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
