# ============================================================================
# ARCHIVO: sync.py
# QUÉ HACE: Expone los endpoints `/api/v1/sync/push` y `/api/v1/sync/state`
#           para sincronizar usuarios, zonas, cuadrillas, operarios y horarios
#           entre múltiples celulares conectados al mismo backend.
# CÓMO FUNCIONA: Fusiona cada colección por su clave natural (`cedula`,
#                `document`, `name`) en la tabla `sync_state` (SQLAlchemy).
# POR QUÉ: Permite que un Supervisor cree un operario u horario en un celular
#          y el Operario inicie sesión y marque al instante en otro celular.
# ============================================================================
import json
from datetime import datetime, timezone
from typing import Any

from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session

from app.database.base import get_db
from app.models.sync_state import SyncState
from app.models.user import User
from app.api.v1.deps import get_current_user, require_manager

router = APIRouter(prefix="/sync", tags=["Sync"])

_COLLECTION_KEYS: dict[str, str] = {
    "users": "cedula",
    "work_zones": "name",
    "crews": "name",
    "workers": "document",
    "shift_templates": "name",
}


class SyncPushPayload(BaseModel):
    users: list[dict[str, Any]] = Field(default_factory=list)
    work_zones: list[dict[str, Any]] = Field(default_factory=list)
    crews: list[dict[str, Any]] = Field(default_factory=list)
    workers: list[dict[str, Any]] = Field(default_factory=list)
    shift_templates: list[dict[str, Any]] = Field(default_factory=list)


def _load_collection(db: Session, key: str) -> list[dict[str, Any]]:
    row = db.query(SyncState).filter(SyncState.key == key).first()
    if not row or not row.payload_json:
        return []
    try:
        data = json.loads(row.payload_json)
        return data if isinstance(data, list) else []
    except Exception:
        return []


def _save_collection(db: Session, key: str, items: list[dict[str, Any]]) -> None:
    row = db.query(SyncState).filter(SyncState.key == key).first()
    raw = json.dumps(items, ensure_ascii=False)
    now = datetime.now(timezone.utc)
    if row is None:
        db.add(SyncState(key=key, payload_json=raw, updated_at=now))
    else:
        row.payload_json = raw
        row.updated_at = now


def _merge_by_key(
    existing: list[dict[str, Any]],
    incoming: list[dict[str, Any]],
    natural_key: str,
) -> list[dict[str, Any]]:
    merged: dict[str, dict[str, Any]] = {}
    for item in existing:
        k = str(item.get(natural_key, "")).strip()
        if k:
            merged[k] = item
    for item in incoming:
        k = str(item.get(natural_key, "")).strip()
        if k:
            prev = merged.get(k, {})
            merged[k] = {**prev, **item}
    return list(merged.values())


@router.post("/push", summary="Enviar estado operativo local hacia la nube")
def push_shared_state(
    payload: SyncPushPayload,
    db: Session = Depends(get_db),
    current_user: User = Depends(require_manager),
) -> dict[str, Any]:
    counts: dict[str, int] = {}
    body = payload.model_dump()
    for col, nat_key in _COLLECTION_KEYS.items():
        incoming = body.get(col) or []
        if not incoming:
            counts[col] = len(_load_collection(db, col))
            continue
        merged = _merge_by_key(_load_collection(db, col), incoming, nat_key)
        _save_collection(db, col, merged)
        counts[col] = len(merged)
    db.commit()
    return {"ok": True, "counts": counts}


@router.get("/state", summary="Descargar estado operativo compartido")
def pull_shared_state(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> dict[str, list[dict[str, Any]]]:
    return {col: _load_collection(db, col) for col in _COLLECTION_KEYS}
