# ============================================================================
# ARCHIVO: main.py
# QUÉ HACE: Punto de entrada y fábrica de la aplicación FastAPI SmartAttendance.
# CÓMO FUNCIONA: Inicializa tablas/seed en lifespan, aplica CORS, rate-limit
#                con IP real tras proxy, expone docs solo en DEBUG y monta
#                únicamente `/static/fotos` para avatares de perfil.
# POR QUÉ: Evita exponer Swagger/ReDoc en producción, protege fotos biométricas
#          de asistencia fuera de `/static` y previene bloqueos compartidos de IP.
# ============================================================================
from contextlib import asynccontextmanager

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles

from app.api.v1.router import api_v1_router
from app.core.config import settings
from app.core.file_storage import STATIC_DIRECTORY
from app.core.rate_limit import rate_limiter
from app.database.base import create_all_tables


def _extract_client_ip(request: Request) -> str:
    """Resuelve la IP real del cliente detrás de proxies reversos (Render/Nginx)."""
    forwarded = request.headers.get("x-forwarded-for", "").strip()
    if forwarded:
        first_ip = forwarded.split(",")[0].strip()
        if first_ip:
            return first_ip
    real_ip = request.headers.get("x-real-ip", "").strip()
    if real_ip:
        return real_ip
    return request.client.host if request.client else "unknown"


@asynccontextmanager
async def lifespan(app: FastAPI):
    create_all_tables()
    try:
        from seed import seed
        seed()
    except Exception:
        pass  # Ya tiene datos o no es crítico — la app funciona igual
    yield


def create_app() -> FastAPI:
    """Application factory — OCP: extend by calling include_router without modifying here."""
    app = FastAPI(
        title=settings.APP_NAME,
        version=settings.APP_VERSION,
        description=(
            "API REST para el sistema de control de asistencia SmartAttendance. "
            "Construida con FastAPI, SQLAlchemy y Clean Architecture."
        ),
        docs_url="/docs" if settings.DEBUG else None,
        redoc_url="/redoc" if settings.DEBUG else None,
        lifespan=lifespan,
    )

    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.ALLOWED_ORIGINS,
        allow_credentials=False,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    @app.middleware("http")
    async def limit_public_auth(request: Request, call_next):
        if request.url.path.startswith("/api/v1/auth/"):
            client_ip = _extract_client_ip(request)
            if not rate_limiter.allow(f"auth:{client_ip}", limit=5, window_seconds=60):
                return JSONResponse(
                    status_code=429,
                    content={"detail": "Demasiados intentos. Intenta de nuevo en un minuto."},
                    headers={"Retry-After": "60"},
                )
        return await call_next(request)

    app.include_router(api_v1_router)

    # Solo exponer avatares de perfil; las fotos biométricas de asistencia
    # se sirven únicamente vía GET /api/v1/attendance/photo/{uuid_marca} con JWT.
    fotos_dir = STATIC_DIRECTORY / "fotos"
    fotos_dir.mkdir(parents=True, exist_ok=True)
    app.mount("/static/fotos", StaticFiles(directory=str(fotos_dir)), name="profile_fotos")

    @app.get("/health", tags=["Sistema"], summary="Estado del servidor")
    async def health_check() -> dict:
        return {"status": "ok", "app": settings.APP_NAME, "version": settings.APP_VERSION}

    return app


app = create_app()
