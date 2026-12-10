// ============================================================================
// ARCHIVO: messaging_models.dart
// QUÉ HACE: Modelos de datos `MessageContact` e `InternalMessage` para la
//           mensajería interna corporativa (modo online y SQLite offline).
// PARA QUÉ SIRVE: Desacopla las entidades de datos de `messaging_repository.dart`.
// CÓMO FUNCIONA: Parseo JSON desde API y mapeo desde filas SQLite locales.
// POR QUÉ: Cumple SRP y mantiene `messaging_repository.dart` < 199 líneas.
// ============================================================================

/// Contacto corporativo disponible para mensajería interna.
class MessageContact {
  const MessageContact({
    required this.id,
    required this.nombre,
    required this.apellido,
    required this.cargo,
    this.fotoUrl,
    required this.unreadCount,
    this.lastMessage,
  });

  final int id;
  final String nombre, apellido, cargo;
  final String? fotoUrl, lastMessage;
  final int unreadCount;

  String get fullName => '$nombre $apellido'.trim();
  String get cedula => '';

  factory MessageContact.fromJson(Map<String, dynamic> j) => MessageContact(
        id: j['id'] as int,
        nombre: j['nombre'] as String,
        apellido: j['apellido'] as String,
        cargo: j['cargo'] as String,
        fotoUrl: j['foto_url'] as String?,
        unreadCount: j['unread_count'] as int? ?? 0,
        lastMessage: j['last_message'] as String?,
      );

  factory MessageContact.fromLocalRow(
    Map<String, dynamic> r, {
    int unread = 0,
    String? lastMsg,
  }) =>
      MessageContact(
        id: r['id'] as int,
        nombre: r['nombre'] as String,
        apellido: r['apellido'] as String,
        cargo: (r['cargo'] as String?) ?? 'Empleado',
        fotoUrl: r['foto_url'] as String?,
        unreadCount: unread,
        lastMessage: lastMsg,
      );
}

/// Mensaje individual dentro de una conversación interna.
class InternalMessage {
  const InternalMessage({
    required this.id,
    required this.senderId,
    required this.recipientId,
    required this.body,
    required this.createdAt,
    this.readAt,
  });

  final int id, senderId, recipientId;
  final String body;
  final DateTime createdAt;
  final DateTime? readAt;

  factory InternalMessage.fromJson(Map<String, dynamic> j) => InternalMessage(
        id: j['id'] as int,
        senderId: j['sender_id'] as int,
        recipientId: j['recipient_id'] as int,
        body: j['body'] as String,
        createdAt: DateTime.parse(j['created_at'] as String),
        readAt: j['read_at'] == null
            ? null
            : DateTime.parse(j['read_at'] as String),
      );
}
