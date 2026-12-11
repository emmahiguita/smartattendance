# ============================================================================
# ARCHIVO: sync_state.py
# QUÉ HACE: Modelo SQLAlchemy que persiste el estado compartido de operación
#           (usuarios, zonas, cuadrillas, trabajadores y plantillas de turno).
# CÓMO FUNCIONA: Almacena cada colección fusionada en formato JSON por clave
#                en la tabla `sync_state` para sincronización multi-dispositivo.
# POR QUÉ: Permite compartir altas y horarios entre múltiples celulares sin
#          duplicar IDs autoincrementales locales de SQLite (< 35 líneas).
# ============================================================================
from datetime import datetime, timezone

from sqlalchemy import Column, DateTime, String, Text

from app.database.base import Base


class SyncState(Base):
    __tablename__ = "sync_state"

    key = Column(String(64), primary_key=True, index=True)
    payload_json = Column(Text, nullable=False, default="[]")
    updated_at = Column(
        DateTime(timezone=True),
        nullable=False,
        default=lambda: datetime.now(timezone.utc),
    )
