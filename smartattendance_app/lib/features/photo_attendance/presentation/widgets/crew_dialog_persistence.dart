// ============================================================================
// ARCHIVO: crew_dialog_persistence.dart
// QUÉ HACE: Encapsula el selector de supervisor y el guardado integral de un
//           equipo (sitio/geocerca opcional, cuadrilla, puestos e integrantes).
// CÓMO FUNCIONA: Geocodifica la dirección si se crea un nuevo sitio, persiste
//                en `LocalAdminStore` y asigna puestos y miembros pendientes.
// POR QUÉ: Mantiene `crew_dialog.dart` por debajo de 200 líneas (SRP).
// ============================================================================

import 'package:flutter/cupertino.dart';
import '../../../../core/location/traccar_service.dart';
import '../../data/local_admin_store.dart';
import '../../domain/photo_record.dart';

/// QUÉ HACE: Abre un `CupertinoActionSheet` para elegir el supervisor del equipo.
Future<LocalWorker?> pickCrewSupervisorSheet(
  BuildContext context,
  List<LocalWorker> workers,
) async {
  if (workers.isEmpty) return null;
  return showCupertinoModalPopup<LocalWorker>(
    context: context,
    builder: (ctx) => CupertinoActionSheet(
      title: const Text('Seleccionar Supervisor / Encargado'),
      actions: [
        for (final w in workers)
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(ctx, w),
            child: Text(
              '${w.name} · ${w.job} (CC ${w.document})',
              style: const TextStyle(fontSize: 13.5),
            ),
          ),
      ],
      cancelButton: CupertinoActionSheetAction(
        onPressed: () => Navigator.pop(ctx),
        child: const Text('Cancelar'),
      ),
    ),
  );
}

/// QUÉ HACE: Persiste el sitio (si es nuevo), la cuadrilla, sus puestos y miembros.
Future<void> persistCrewDialog({
  required LocalAdminStore store,
  required int? existingCrewId,
  required String name,
  required String supervisorDocument,
  required String alternateDocument,
  required int? selectedZoneId,
  required int newZoneSentinel,
  required String newZoneName,
  required String newZoneAddress,
  required String? validFrom,
  required String? validUntil,
  required List<String> selectedPositions,
  required Map<int, String> pendingRolesByWorkerId,
}) async {
  int? targetZoneId = selectedZoneId;
  if (selectedZoneId == newZoneSentinel ||
      (newZoneName.isNotEmpty && newZoneAddress.isNotEmpty)) {
    final zName = newZoneName.isNotEmpty ? newZoneName : 'Sitio $name';
    if (newZoneAddress.isEmpty) {
      throw const FormatException('Ingresa la dirección física del sitio de trabajo.');
    }
    final pt = await const TraccarService().geocodeAddress(newZoneAddress);
    targetZoneId = await store.saveZone({
      'name': zName,
      'address': newZoneAddress,
      'latitude': pt?.latitude ?? 4.8333,
      'longitude': pt?.longitude ?? -75.6833,
      'radius_m': 150.0,
    });
  }
  final savedCrewId = await store.saveCrew({
    'name': name,
    'supervisor_document': supervisorDocument,
    'driver_document': alternateDocument,
    'zone_id': targetZoneId,
    'valid_from': validFrom,
    'valid_until': validUntil,
  }, id: existingCrewId);

  await store.saveCrewPositions(savedCrewId, selectedPositions);
  for (final entry in pendingRolesByWorkerId.entries) {
    await store.setWorkerCrew(entry.key, savedCrewId, role: entry.value);
  }
}
