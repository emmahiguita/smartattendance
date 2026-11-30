# app/api/v1/endpoints/attendance.py
"""
Attendance endpoints — CRUD for attendance records.
SRP: router delegates all logic to AttendanceService.
"""
from datetime import date
import re
from fastapi import APIRouter, Depends, HTTPException, Query, BackgroundTasks, UploadFile, File
from fastapi.responses import Response
from sqlalchemy.orm import Session

from app.database.base import get_db
from app.schemas.attendance import AttendanceCreate, AttendanceResponse
from app.schemas.sync import AttendanceBatchSyncRequest, AttendanceBatchSyncResponse
from app.services.attendance_service import AttendanceService
from app.api.v1.deps import get_current_user, require_admin, is_admin, is_manager
from app.models.user import User

_UUID_RE = re.compile(r"^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$")
_MAX_PHOTO_BYTES = 5 * 1024 * 1024


def _is_valid_image_bytes(content: bytes) -> bool:
    """Valida firma mágica real (JPEG, PNG o WebP) para impedir carga arbitraria."""
    if len(content) < 12:
        return False
    return (
        content[:3] == b"\xff\xd8\xff"
        or content[:8] == b"\x89PNG\r\n\x1a\n"
        or (content[:4] == b"RIFF" and content[8:12] == b"WEBP")
    )

router = APIRouter(prefix="/attendance", tags=["Asistencia"])


@router.post("/", response_model=AttendanceResponse, status_code=201, summary="Registrar asistencia")
def register_attendance(
    data: AttendanceCreate,
    background_tasks: BackgroundTasks,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> AttendanceResponse:
    """
    Register an attendance entry for the authenticated employee.

    The server decides `tipo` (entrada/salida) — never trust the client clock.
    Employees can only register for themselves; admins may register on behalf
    of any employee (e.g. an admin scanning for someone else).
    """
    # Enforce ownership server-side: non-admins cannot impersonate others.
    if not is_admin(current_user):
        data = data.model_copy(update={"usuario_id": current_user.id})
    return AttendanceService(db).register(data, background_tasks)


@router.post("/sync", response_model=AttendanceBatchSyncResponse, status_code=200, summary="Sincronizar lote de asistencias offline")
def sync_offline_attendance(
    payload: AttendanceBatchSyncRequest,
    background_tasks: BackgroundTasks,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> AttendanceBatchSyncResponse:
    """
    Sincroniza un lote de asistencias capturadas localmente sin internet.

    Cada elemento incluye una `uuid_marca` única para garantizar idempotencia.
    Si el registro ya fue sincronizado anteriormente, el servidor lo ignora sin error.
    """
    records = payload.records
    if not is_admin(current_user):
        # Non-admins can only sync records with their own user id
        records = [
            r.model_copy(update={"usuario_id": current_user.id})
            for r in records
        ]
    return AttendanceService(db).sync_offline_batch(records, background_tasks)


@router.post("/photo-mark", response_model=AttendanceResponse, status_code=201, summary="Registrar marcación biométrica con foto")
async def register_photo_mark(
    cedula: str = Query(..., description="Cédula del colaborador"),
    tipo: str = Query(..., description="Tipo de marcación"),
    uuid_marca: str = Query(..., description="UUID generado en el dispositivo"),
    latitud: float | None = Query(None),
    longitud: float | None = Query(None),
    direccion: str | None = Query(None),
    foto: UploadFile = File(None, description="Foto de evidencia biométrica"),
    background_tasks: BackgroundTasks = None,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> AttendanceResponse:
    """Registra una marcación con evidencia fotográfica y coordenadas GPS."""
    from app.repositories.user_repository import UserRepository
    from app.repositories.attendance_repository import AttendanceRepository
    from app.core.file_storage import STATIC_DIRECTORY

    clean_cedula = cedula.strip()
    if not is_manager(current_user) and clean_cedula != current_user.cedula.strip():
        raise HTTPException(
            status_code=403,
            detail="No tienes permiso para registrar asistencia a nombre de otro colaborador.",
        )

    if not _UUID_RE.match(uuid_marca):
        raise HTTPException(status_code=400, detail="uuid_marca debe ser un UUID v4 válido.")

    user = UserRepository(db).get_by_cedula(clean_cedula)
    if not user:
        raise HTTPException(status_code=404, detail="Colaborador no encontrado.")

    att_repo = AttendanceRepository(db)
    existing = att_repo.get_by_uuid_marca(uuid_marca)
    if existing:
        return AttendanceResponse.model_validate(existing)

    foto_url = None
    if foto:
        content = await foto.read(_MAX_PHOTO_BYTES + 1)
        if len(content) > _MAX_PHOTO_BYTES:
            raise HTTPException(status_code=413, detail="La foto supera el límite máximo de 5 MB.")
        if not _is_valid_image_bytes(content):
            raise HTTPException(status_code=400, detail="Formato de imagen inválido. Solo se permite JPEG, PNG o WebP.")
        photos_dir = STATIC_DIRECTORY / "attendance_photos"
        photos_dir.mkdir(parents=True, exist_ok=True)
        filename = f"{uuid_marca}.jpg"
        filepath = (photos_dir / filename).resolve()
        if filepath.parent != photos_dir.resolve():
            raise HTTPException(status_code=400, detail="Ruta de archivo inválida.")
        filepath.write_bytes(content)
        foto_url = f"/api/v1/attendance/photo/{uuid_marca}"

    create_data = AttendanceCreate(
        usuario_id=user.id,
        tipo=tipo,
        latitud=latitud,
        longitud=longitud,
        direccion=direccion,
        uuid_marca=uuid_marca,
        foto_url=foto_url,
    )
    if background_tasks is None:
        background_tasks = BackgroundTasks()
    return AttendanceService(db).register(create_data, background_tasks)


@router.get("/photo/{uuid_marca}", summary="Obtener evidencia fotográfica autenticada")
def get_attendance_photo(
    uuid_marca: str,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> Response:
    """Retorna la foto biométrica exigiendo JWT y propiedad o rol de gestión."""
    from app.repositories.attendance_repository import AttendanceRepository
    from app.core.file_storage import STATIC_DIRECTORY

    if not _UUID_RE.match(uuid_marca):
        raise HTTPException(status_code=400, detail="UUID inválido.")
    record = AttendanceRepository(db).get_by_uuid_marca(uuid_marca)
    if not record:
        raise HTTPException(status_code=404, detail="Registro no encontrado.")
    if not is_manager(current_user) and record.usuario_id != current_user.id:
        raise HTTPException(status_code=403, detail="No tienes permiso para ver esta evidencia.")
    photos_dir = (STATIC_DIRECTORY / "attendance_photos").resolve()
    filepath = (photos_dir / f"{uuid_marca}.jpg").resolve()
    if filepath.parent != photos_dir or not filepath.exists():
        raise HTTPException(status_code=404, detail="Evidencia fotográfica no encontrada.")
    return Response(content=filepath.read_bytes(), media_type="image/jpeg")



@router.get("/", response_model=list[AttendanceResponse], summary="Listar todos los registros")
def list_attendance(
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=500),
    db: Session = Depends(get_db),
    current_user: User = Depends(require_admin),
) -> list[AttendanceResponse]:
    """Return paginated attendance records, newest first. Admins only."""
    return AttendanceService(db).get_all(skip=skip, limit=limit)


@router.get("/with-users", summary="Listar registros con datos de empleado")
def list_attendance_with_users(
    skip: int = Query(0, ge=0),
    limit: int = Query(200, ge=1, le=1000),
    db: Session = Depends(get_db),
    current_user: User = Depends(require_admin),
) -> list[dict]:
    """Return attendance records enriched with employee names. Admins only."""
    return AttendanceService(db).get_all_with_users(skip=skip, limit=limit)


@router.get("/user/{user_id}", response_model=list[AttendanceResponse], summary="Historial por empleado")
def list_by_user(
    user_id: int,
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=500),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> list[AttendanceResponse]:
    """Return attendance history for a specific employee.
    Employees can only read their own history; admins can read anyone's."""
    if not is_admin(current_user) and user_id != current_user.id:
        raise HTTPException(status_code=403, detail="No tienes permiso para ver este historial.")
    return AttendanceService(db).get_by_user(user_id, skip=skip, limit=limit)


@router.get("/date/{fecha}", response_model=list[AttendanceResponse], summary="Registros por fecha")
def list_by_date(
    fecha: date,
    skip: int = Query(0, ge=0),
    limit: int = Query(200, ge=1, le=1000),
    db: Session = Depends(get_db),
    current_user: User = Depends(require_admin),
) -> list[AttendanceResponse]:
    """Return all attendance records for a specific date (YYYY-MM-DD). Admins only."""
    return AttendanceService(db).get_by_date(fecha, skip=skip, limit=limit)


@router.get("/export/preview", summary="Preview de exportación")
def export_preview(
    fecha_desde: date | None = Query(None, description="Filtrar desde (YYYY-MM-DD)"),
    fecha_hasta: date | None = Query(None, description="Filtrar hasta (YYYY-MM-DD)"),
    db: Session = Depends(get_db),
    current_user: User = Depends(require_admin),
) -> dict:
    """Retorna metadata + 20 sample rows para mostrar en el preview antes de exportar."""
    return AttendanceService(db).export_preview(
        fecha_desde=fecha_desde, fecha_hasta=fecha_hasta,
    )


@router.get("/export/excel", summary="Exportar asistencias a Excel o CSV")
def export_excel(
    fecha_desde: date | None = Query(None, description="Filtrar desde (YYYY-MM-DD)"),
    fecha_hasta: date | None = Query(None, description="Filtrar hasta (YYYY-MM-DD)"),
    formato: str = Query("xlsx", description="Formato: xlsx o csv"),
    db: Session = Depends(get_db),
    current_user: User = Depends(require_admin),
) -> Response:
    """Export attendance history as Excel (.xlsx) or CSV. Admins only."""
    if formato == "csv":
        csv_bytes = AttendanceService(db).export_csv(
            fecha_desde=fecha_desde, fecha_hasta=fecha_hasta,
        )
        return Response(
            content=csv_bytes,
            media_type="text/csv",
            headers={"Content-Disposition": "attachment; filename=asistencias.csv"},
        )
    excel_bytes = AttendanceService(db).export_excel(
        fecha_desde=fecha_desde, fecha_hasta=fecha_hasta,
    )
    return Response(
        content=excel_bytes,
        media_type="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
        headers={"Content-Disposition": "attachment; filename=asistencias.xlsx"},
    )


@router.get("/today-status", summary="Asistencia HOY de todos los empleados")
def today_status(
    db: Session = Depends(get_db),
    current_user: User = Depends(require_admin),
) -> list[dict]:
    """Estado de asistencia de HOY para TODOS los empleados activos.
    Retorna nombre, cargo, foto, hora de entrada y si llegó a tiempo,
    tarde o no ha marcado. Ordenado: tarde primero, luego sin marcar,
    luego a tiempo. Incluye minutos de retraso. Admins only."""
    return AttendanceService(db).today_status()
