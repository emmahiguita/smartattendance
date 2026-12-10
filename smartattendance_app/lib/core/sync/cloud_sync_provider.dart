// ============================================================================
// ARCHIVO: cloud_sync_provider.dart
// QUÉ HACE: Expone el provider Riverpod de `CloudSyncGateway` para toda la app.
// CÓMO FUNCIONA: Instancia `RestCloudSyncGateway` usando `dioProvider`.
// POR QUÉ: Centraliza el punto único de reemplazo si el integrador conecta
//          Firebase, Supabase u otro backend personalizado.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/dio_provider.dart';
import 'cloud_sync_gateway.dart';
import 'rest_cloud_sync_gateway.dart';

/// Punto único de inyección del adaptador de sincronización en la nube.
final cloudSyncGatewayProvider = Provider<CloudSyncGateway>((ref) {
  return RestCloudSyncGateway(ref.watch(dioProvider));
});
