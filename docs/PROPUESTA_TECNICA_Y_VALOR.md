# Documento Técnico, Metodología y Propuesta de Valor — BuenTiempo (`SmartAttendance`)

## 1. Resumen Ejecutivo
**BuenTiempo** es una plataforma móvil multiplataforma (**Android e iOS**) para el control empresarial de asistencia en campo y oficina. Combina validación biométrica facial en dispositivo, geolocalización GPS con zonas operativas, control jerárquico por roles y operación **Offline-First** (funciona sin internet y encola registros para sincronización automática al conectar un backend).

---

## 2. Arquitectura y Metodología de Desarrollo

### Arquitectura Limpia (Clean Architecture) + Principios SOLID
El código está estructurado por responsabilidades y capas desacopladas:
- **`core/`**: Infraestructura transversal reutilizable (`auth`, `config`, `design_system`, `localstore`, `location`, `network`, `services`, `sync`, `theme`).
- **`features/`**: Módulos independientes por dominio (`auth`, `attendance`, `photo_attendance`, `qr`, `history`, `messaging`, `profile`, `settings`, `users`), cada uno dividido en:
  - **`domain/`**: Entidades, reglas de negocio y modelos puros (`LocalActor`, `ShiftTemplate`, `MarkSequence`).
  - **`data/`**: Repositorios, fuentes locales SQLite, colas de sincronización y adaptadores remotos (`AuthRepositoryImpl`, `AttendanceRepositoryImpl`, `LocalDatabaseService`, `RestCloudSyncGateway`).
  - **`presentation/`**: Pantallas, controladores de estado Riverpod y widgets modulares (`< 200` líneas por archivo).

### Principios aplicados
- **Single Responsibility (SRP):** Archivos y widgets descompuestos en módulos pequeños (`< 200` líneas en los módulos intervenidos) para facilitar mantenimiento y auditoría.
- **Dependency Inversion & Open/Closed (DIP / OCP):** Contrato único `CloudSyncGateway` (`lib/core/sync/cloud_sync_gateway.dart`) con `cloudSyncGatewayProvider`, permitiendo conectar **API REST**, **Firebase (Firestore)** u otro backend sin reescribir la UI ni la persistencia local.
- **Offline-First:** Toda marcación se guarda primero en SQLite y se encola en `offline_attendances` (`sincronizado = 0`) para evitar pérdida de datos en zonas sin señal.

---

## 3. Stack Tecnológico

### Aplicación Móvil (`smartattendance_app`)
| Componente | Tecnología / Librería | Propósito |
|---|---|---|
| Framework multiplataforma | **Flutter 3.x / Dart 3.4+** | Base única para Android e iOS |
| Gestión de estado | **Riverpod 2.6** | Estado reactivo e inyección de dependencias |
| Navegación | **GoRouter 14** | Enrutamiento declarativo y guardas de sesión |
| Base de datos local | **SQLite (`sqflite`)** | Persistencia offline de usuarios, zonas, horarios y marcas |
| Almacenamiento seguro | **`flutter_secure_storage`** | Resguardo cifrado de tokens y credenciales |
| Criptografía local | **`cryptography` (`pbkdf2-sha256`)** | Hash seguro de contraseñas locales |
| Red / API REST | **`dio` 5.7** | Cliente HTTP con timeouts, TLS/HTTPS y sincronización |
| Biometría facial | **`google_mlkit_face_detection`** | Verificación de rostro en dispositivo al marcar |
| Cámara y QR | **`camera`, `image_picker`, `mobile_scanner`, `qr_flutter`** | Captura fotográfica y lectura/generación de QR |
| Mapas y GPS | **`geolocator`, `geocoding`, `flutter_map`, `maplibre`, `latlong2`** | Ubicación en tiempo real y geocercas/zonas |
| Reportes | **`pdf`, `archive`, `image`, `share_plus`** | Exportación de reportes PDF y Excel (`.xlsx`) con fotos |

### Backend Incluido (`smartattendance_backend`)
| Componente | Tecnología | Propósito |
|---|---|---|
| API REST | **FastAPI (Python)** | Endpoints versionados (`/api/v1`) de alto rendimiento |
| ORM y Base de Datos | **SQLAlchemy 2.x** | Modelos de usuarios, cuadrillas, zonas, QR, asistencia y mensajes |
| Seguridad | **JWT + rotación de sesión + rate-limiting** | Protección de endpoints, límites de carga y control de acceso |
| Exportación / Nube | **Excel (`openpyxl`) + Google Sheets (`gspread`)** | Reportes administrativos y respaldo en hojas |
| Despliegue | **`fly.toml`, `fly.Dockerfile`, `render.yaml`** | Listo para contenedor o PaaS (Render / Fly.io / Cloud Run) |

---

## 4. Roles, Seguridad y Control Operativo

1. **Super Administrador:** Gestión global de zonas geográficas, creación/administración de usuarios, cuadrillas, horarios y acceso total a reportes consolidados.
2. **Supervisor:** Asignación de horarios y ventanas de marcado a operarios, revisión/edición de jornadas, gestión de cuadrillas y monitoreo.
3. **Operario:** Blindado por reglas de negocio (`capture_gate.dart`): solo puede marcar `Entrada` dentro de la ventana habilitada por su Supervisor y siguiendo la secuencia de jornada (`Entrada → Almuerzo → Salida`), con foto y GPS.

### Controles de seguridad implementados
- Exigencia de **HTTPS** en ambientes `staging` y `production` (`EnvironmentConfig`).
- Firma de producción aislada fuera del código fuente (`android/key.properties` y secretos CI de Apple).
- Ocultamiento de documentación Swagger/ReDoc en producción (`DEBUG=false` en `smartattendance_backend/main.py`).
- Hash `pbkdf2-sha256` en almacenamiento local y tokens JWT con rotación en backend.

---

## 5. Calidad, Pruebas y Entregables Verificados

- **Análisis estático Flutter (`flutter analyze --no-pub`):** `0` errores.
- **Pruebas automatizadas Flutter (`flutter test --no-pub`):** `184` pruebas pasando (`1` omitida), cubriendo lógica de dominio, UI responsive/modo oscuro, control de roles/horarios e integración real con SQLite.
- **Pruebas de seguridad y backend (`pytest`):** `57` pruebas pasando sobre límites de autenticación, JWT, rotación de sesiones, tamaño de archivos y sincronización *(con 2 pruebas de `/docs` esperando `DEBUG=true` y 2 fixtures dependientes de base limpia)*.
- **CI/CD iOS (`.github/workflows/build_ios.yml`):** Compilación automatizada en `macOS` generando `.ipa`.
- **Entregables actuales:**
  - APK Android compilado listo para distribución / demo 30 días (`BuenTiempo_arm64.apk` y `BuenTiempo_armeabi_v7a.apk`).
  - Paquete iOS compilado (`SmartAttendance_iOS.ipa`, pendiente únicamente de firma Apple Developer).
  - Código fuente documentado + guía de integración (`INTEGRACION_BACKEND.md`).

---

## 6. Valoración Comercial Referencial (Mercado Colombia)

| Alcance | Rango estimado (COP) | Qué incluye |
|---|---|---|
| **Fase 1 — App Móvil Completa (Entrega actual)** | **$4.500.000 – $6.500.000 COP** | App Android/iOS con 3 roles, biometría ML Kit, GPS/zonas, SQLite offline, cola de sincronización, reportes PDF/Excel con fotos, pruebas automatizadas y APK demo. |
| **Fase 2 — Integración Backend/Firebase y Despliegue** | **+$1.500.000 – $3.000.000 COP** | Conexión a servidor REST o Firebase del cliente, sincronización multi-dispositivo en la nube, pruebas en producción y compilación final firmada. |
| **Publicación en Tiendas (Opcional)** | **+$600.000 – $1.200.000 COP** | Configuración y subida en Google Play Console y App Store Connect (con cuentas del cliente). |

> **Nota comercial:** Se recomienda entregar inicialmente el APK de demo para validación funcional y liberar el código fuente o compilación final de producción una vez completado el acuerdo de pago.
