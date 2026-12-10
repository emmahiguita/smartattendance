// ============================================================================
// ARCHIVO: cloud_sync_gateway.dart
// QUÉ HACE: Define el contrato agnóstico de sincronización en la nube para
//           compartir usuarios, zonas, horarios y marcaciones entre celulares.
// CÓMO FUNCIONA: Expone una interfaz pura (`CloudSyncGateway`) y sus modelos
//                inmutables de resultado (`CloudSyncResult`) sin acoplarse a
//                ningún proveedor (REST, Firebase, Supabase, GraphQL, etc.).
// POR QUÉ: Permite que cualquier integrador conecte su propio backend
//          implementando un único adaptador sin reescribir la UI ni SQLite.
// ============================================================================

/// Resultado tipado de una operación de sincronización remota.
class CloudSyncResult {
  const CloudSyncResult({
    required this.synced,
    this.syncedCount = 0,
    this.message,
  });

  final bool synced;
  final int syncedCount;
  final String? message;

  static const offline = CloudSyncResult(
    synced: false,
    message: 'Sin servidor remoto configurado o sin conexión.',
  );
}

/// Contrato único para sincronización multi-dispositivo.
///
/// Para integrar otro backend (por ejemplo Firebase Firestore o Supabase),
/// crea una clase que implemente `CloudSyncGateway` y sobrescribe
/// `cloudSyncGatewayProvider`.
abstract interface class CloudSyncGateway {
  /// Indica si el backend remoto está configurado y listo para sincronizar.
  bool get isConfigured;

  /// Envía un usuario (Super Admin, Supervisor u Operario) al backend remoto.
  Future<CloudSyncResult> pushUser(Map<String, dynamic> userPayload);

  /// Envía o actualiza una zona geográfica al backend remoto.
  Future<CloudSyncResult> pushZone(Map<String, dynamic> zonePayload);

  /// Envía o actualiza la asignación de horario de un operario.
  Future<CloudSyncResult> pushSchedule(Map<String, dynamic> schedulePayload);

  /// Envía un lote de marcaciones pendientes (`offline_attendances`).
  Future<CloudSyncResult> pushAttendanceBatch(
    List<Map<String, dynamic>> records,
  );

  /// Descarga el estado compartido (usuarios, zonas y horarios) desde la nube.
  Future<Map<String, List<Map<String, dynamic>>>> pullSharedState();
}
