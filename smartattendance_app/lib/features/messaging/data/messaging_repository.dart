// ============================================================================
// ARCHIVO: messaging_repository.dart
// QUÉ HACE: Repositorio de mensajería interna corporativa con soporte online
//           (Dio) y cola offline persistente en SQLite.
// PARA QUÉ SIRVE: Carga contactos, conversaciones, envía mensajes y sincroniza.
// CÓMO FUNCIONA: Re-exporta `messaging_models.dart` y delega persistencia
//                offline a `LocalDatabaseService` ante errores de red.
// POR QUÉ: Aplica SRP, DIP y cumple límite estricto < 199 líneas físicas.
// ============================================================================

import 'dart:math';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/session_controller.dart';
import '../../../core/localstore/local_database_service.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/network/dio_provider.dart';
import 'messaging_models.dart';

export 'messaging_models.dart';

/// Repositorio de mensajería interna con tolerancia offline.
class MessagingRepository {
  MessagingRepository(this.dio, this._localDb);
  final Dio dio;
  final LocalDatabaseService _localDb;

  /// ID del usuario actual inyectado desde la sesión activa.
  int? currentUserId;

  bool _isNetworkError(DioException e) =>
      e.type == DioExceptionType.connectionTimeout ||
      e.type == DioExceptionType.sendTimeout ||
      e.type == DioExceptionType.receiveTimeout ||
      e.type == DioExceptionType.connectionError ||
      (e.type == DioExceptionType.unknown &&
          e.error != null &&
          e.error.toString().contains('SocketException'));

  /// Obtiene lista de contactos disponibles (online o desde caché SQLite).
  Future<List<MessageContact>> contacts() async {
    try {
      return ((await dio.get<List<dynamic>>('/messages/contacts')).data!)
          .map((e) => MessageContact.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      if (!_isNetworkError(e)) rethrow;
      AppLogger.info('Offline mode: loading contacts from local SQLite');
      var users = await _localDb.getCachedEmpleados();
      if (users.isEmpty) users = await _localDb.getAllLocalUsers();
      final me = currentUserId;
      if (me != null) users = users.where((u) => u['id'] != me).toList();

      final pending = await _localDb.getPendingOfflineMessages();
      final unreadByUser = <int, int>{};
      final lastByUser = <int, String>{};
      for (final m in pending) {
        final uid = m['recipient_id'] as int;
        unreadByUser[uid] = (unreadByUser[uid] ?? 0) + 1;
        lastByUser[uid] = m['body'] as String;
      }
      final contacts = users
          .map((u) => MessageContact.fromLocalRow(
                u,
                unread: unreadByUser[u['id'] as int] ?? 0,
                lastMsg: lastByUser[u['id'] as int],
              ))
          .toList();
      contacts.sort((a, b) {
        if (a.lastMessage != null && b.lastMessage == null) return -1;
        if (a.lastMessage == null && b.lastMessage != null) return 1;
        return a.fullName.compareTo(b.fullName);
      });
      return contacts;
    }
  }

  /// Carga historial de conversación con `contactId`.
  Future<List<InternalMessage>> conversation(int contactId) async {
    try {
      return ((await dio.get<List<dynamic>>(
        '/messages/',
        queryParameters: {'with_user_id': contactId, 'limit': 300},
      ))
              .data!)
          .map((e) => InternalMessage.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      if (!_isNetworkError(e)) rethrow;
      final all = await _localDb.getPendingOfflineMessages();
      final me = currentUserId ?? 0;
      return all
          .where((m) => m['recipient_id'] == contactId)
          .map((m) => InternalMessage(
                id: m['id'] as int,
                senderId: me,
                recipientId: m['recipient_id'] as int,
                body: m['body'] as String,
                createdAt: DateTime.tryParse(m['created_at'] as String) ?? DateTime.now(),
              ))
          .toList();
    }
  }

  /// Envía un mensaje al destinatario o lo encola en SQLite si no hay red.
  Future<InternalMessage> send(
    int recipientId,
    String body, {
    int currentUserId = 0,
    String? recipientCedula,
  }) async {
    try {
      return InternalMessage.fromJson((await dio.post<Map<String, dynamic>>(
        '/messages/',
        data: {'recipient_id': recipientId, 'body': body},
      ))
          .data!);
    } on DioException catch (e) {
      if (!_isNetworkError(e)) rethrow;
      await _localDb.insertOfflineMessage(recipientId, body, recipientCedula: recipientCedula);
      final now = DateTime.now();
      return InternalMessage(
        id: -(now.millisecondsSinceEpoch + Random().nextInt(10000)),
        senderId: currentUserId,
        recipientId: recipientId,
        body: body,
        createdAt: now,
      );
    }
  }

  /// Marca como leídos todos los mensajes de una conversación.
  Future<int> markConversationRead(int contactId) async {
    try {
      final res = await dio.patch<Map<String, dynamic>>('/messages/read-all/$contactId');
      return res.data?['updated'] as int? ?? 0;
    } on DioException catch (_) {
      return 0;
    }
  }

  /// Sincroniza mensajes guardados offline con el backend.
  Future<int> syncPendingMessages() async {
    final pending = await _localDb.getPendingOfflineMessages();
    if (pending.isEmpty) return 0;

    final payload = pending
        .map((row) => {
              'recipient_id': row['recipient_id'],
              'recipient_cedula': row['recipient_cedula'],
              'body': row['body'],
              'client_id': row['id'],
              'created_at': row['created_at'],
            })
        .toList();

    try {
      final response = await dio.post('/messages/sync', data: {'messages': payload});
      if (response.statusCode != 200) return 0;
      final data = response.data as Map<String, dynamic>;
      final detalles = data['detalles'] as List<dynamic>? ?? [];
      final exitosos = <int>[];
      for (final d in detalles) {
        final detail = d as Map<String, dynamic>;
        final status = detail['status'] as String? ?? '';
        final clientId = detail['client_id'] as int?;
        if (clientId != null && (status == 'creado' || status == 'duplicado_ignorado')) {
          exitosos.add(clientId);
        }
      }
      if (exitosos.isNotEmpty) await _localDb.markMessagesAsSynced(exitosos);
      return exitosos.length;
    } catch (e) {
      AppLogger.warning('Fallo durante sincronización de mensajes offline: $e');
      return 0;
    }
  }
}

/// Proveedor Riverpod del repositorio de mensajería interna.
final messagingRepositoryProvider = Provider<MessagingRepository>((ref) {
  final repo = MessagingRepository(
    ref.watch(dioProvider),
    ref.watch(localDatabaseServiceProvider),
  );
  final session = ref.watch(sessionControllerProvider);
  repo.currentUserId = session is SessionAuthenticated ? session.user.id : null;
  return repo;
});
