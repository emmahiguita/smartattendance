# Guía de Integración de Backend — BuenTiempo (`smartattendance_app`)

Esta aplicación funciona en modo local (SQLite) en cada dispositivo y está preparada para conectar **cualquier backend** (API REST propia, Firebase, Supabase, etc.) para sincronizar usuarios, zonas, horarios y marcaciones entre varios celulares.

## 1. Datos de la app Android
- **Package / `applicationId`:** `io.smartattendance.attendance` (`android/app/build.gradle.kts`)
- **Certificado Debug actual (si el integrador usa Firebase / Google APIs para pruebas):**
  - `SHA-1`: `cc6d0aa83f3cf53b266a439005f337e464dbb10a`
  - `SHA-256`: `16dedc199a7b208ef66843399c57b7815769775068d9ca8d670fb2fbd410d732`
- **Firma Release:** copiar `android/key.properties.example` a `android/key.properties` con el keystore privado de producción.

## 2. Opción A — Conectar un Backend REST (Node, Python/FastAPI, etc.)
La app ya incluye cliente HTTP (`Dio`) y URL configurable:
- En compilación:
  ```bash
  flutter build apk --release --dart-define=APP_ENV=production --dart-define=API_BASE_URL=https://tu-servidor.com/api/v1
  ```
- O en tiempo de ejecución mediante `ServerConfigNotifier` (`lib/core/config/server_config_provider.dart`).
- Endpoints esperados por `RestCloudSyncGateway` (`lib/core/sync/rest_cloud_sync_gateway.dart`) y `AuthRemoteDataSource`:
  - `POST /auth/login-cedula`
  - `POST /attendance/sync` (`{ "records": [...] }`)
  - `POST /sync/users`, `POST /sync/zones`, `POST /sync/schedules`
  - `GET /sync/state` (`{ "users": [], "zones": [], "schedules": [] }`)

## 3. Opción B — Conectar Firebase (Firestore / Auth / App Distribution)
1. En `android/settings.gradle.kts` y `android/app/build.gradle.kts` ya está preparado el plugin `com.google.gms.google-services`: **se activa automáticamente** apenas coloques `android/app/google-services.json`.
2. Agrega `firebase_core` y `cloud_firestore` en `pubspec.yaml`.
3. Implementa `CloudSyncGateway` (`lib/core/sync/cloud_sync_gateway.dart`) contra Firestore y reemplázalo en `cloudSyncGatewayProvider` (`lib/core/sync/cloud_sync_provider.dart`).

## 4. Tablas locales a sincronizar entre dispositivos
- `usuarios_locales` (`id`, `cedula`, `nombre`, `apellido`, `correo`, `cargo`, `is_admin`, `password_hash`)
- `offline_attendances` (`uuid_marca`, `usuario_id`, `fecha_hora_local`, `tipo`, `latitud`, `longitud`, `direccion`, `foto_path`, `sincronizado`)
- `zones`, `schedules`, `photo_marks` (ver `lib/features/photo_attendance/data/photo_database.dart`)
