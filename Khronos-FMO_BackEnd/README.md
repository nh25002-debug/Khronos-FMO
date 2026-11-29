# Khronos-FMO — Backend

API REST ASP.NET Core .NET 10, C#, Entity Framework Core 10 y Npgsql. Database First: usa el respaldo existente `database/base28.1` de PostgreSQL 17. No ejecuta migraciones ni EnsureCreated. No reemplaza el frontend ni la base original.

## Instalación (Windows / Visual Studio 2026)

1. Extraer este ZIP dentro del proyecto, de modo que `Proyecto_final/BackEnd/Khronos.Api.csproj` quede junto a `database` y `Frontend-Khronos-FMO`.
2. Restaurar el respaldo `base28.1` en una base vacía llamada `Khronos-FMO` mediante pgAdmin Restore (formato Custom), o con pg_restore 17: `pg_restore -h localhost -p 5434 -U postgres --no-owner --no-privileges -d "Khronos-FMO" ../database/base28.1`. Crear la base primero. No restaurar encima de datos existentes sin respaldo.
3. Instalar SDK .NET 10. Abrir el csproj en Visual Studio o una terminal en BackEnd.
4. Configurar host, puerto, base, usuario y contraseña en `appsettings.json` o preferiblemente en variable de entorno `ConnectionStrings__Khronos`. El puerto 5434 sigue la guía docente; ajustar si usan 5432. No publicar credenciales reales en Git.
5. Ejecutar `dotnet restore`, `dotnet build`, `dotnet run --launch-profile Khronos.Api`. URL local: http://localhost:5080. OpenAPI: http://localhost:5080/openapi/v1.json (desarrollo).
6. Revisar `Sql/diagnostico.sql` en pgAdmin. Ajustar los nombres de roles en appsettings para que coincidan con los de la BD (se normalizan a minúsculas). La autorización se basa en rol y carnet de sesión, no en un carnet enviado desde el formulario.
7. El inicio de sesión exige hash BCrypt. Si el respaldo tiene contraseñas en otro formato, establecer una nueva clave para una cuenta existente con la utilidad local, antes de levantar la API. En PowerShell: `$env:KHRONOS_NUEVA_CLAVE = Read-Host 'Nueva clave' -MaskInput`; `dotnet run -- --establecer-clave CARNET_REAL`; `Remove-Item Env:KHRONOS_NUEVA_CLAVE`. Usar solamente cuentas autorizadas y no reutilizar contraseñas reales. El comando cambia la contraseña de esa cuenta en la base configurada. No hay contraseña universal ni login simulado.
8. Probar en Postman conservando las cookies; ver `Pruebas/Khronos.http` y `Pruebas/plan.md`.

## Arquitectura explicable

- Models: 23 entidades y 5 enums PostgreSQL. Propiedades con get/set, tipos C# compatibles con las columnas, navegación y atributos de longitud.
- Data/AppDbContext.cs: constructor con opciones, DbSet, OnModelCreating, ToTable, HasKey, HasColumnName, HasOne/WithMany/HasForeignKey/HasPrincipalKey. Incluye la relación compuesta del historial de reservas. Las restricciones, índices y triggers existentes se mantienen en PostgreSQL.
- Controllers: API con GET, POST, PUT, DELETE según la operación; las solicitudes se cancelan por cambio de estado, no se borran para preservar historial.
- Dtos: peticiones y proyección de la vista de solicitudes. No se devuelve la contraseña. Los CRUD de catálogos reciben modelos de columnas, con navegaciones ignoradas en JSON.
- Data/Procedimientos.cs: invoca CALL con parámetros Npgsql sobre la conexión de EF y su transacción actual. Los procedimientos tienen parámetro OUT, por lo que se lee con ExecuteScalarAsync.
- Program.cs: inyección de contexto, CORS, JSON, cookies, autorización y tratamiento de errores. Para producción se requiere HTTPS, política de seguridad y protección CSRF apropiada; la configuración incluida está orientada a la demostración local.

## Endpoints

| Método | Ruta | Uso |
|---|---|---|
| POST | /api/auth/login | Iniciar sesión (carnet, contrasena) |
| GET | /api/auth/me | Identidad de sesión |
| POST | /api/auth/logout | Cerrar sesión |
| GET | /api/consultas/resumen | Indicadores |
| GET | /api/consultas/espacios | Detalle con ubicación |
| GET | /api/consultas/tipos-espacio | Catálogo enum |
| GET | /api/consultas/espacios-por-tipo | Opciones para select |
| GET | /api/consultas/calendario?desde=YYYY-MM-DD&hasta=YYYY-MM-DD | Eventos de reservas aprobadas |
| GET | /api/solicitudes?estado=pendiente | Solicitudes propias o todas para admin |
| POST | /api/solicitudes | Registrar reserva de grupo propio |
| PUT | /api/solicitudes/{id}/decision | Aprobar o rechazar (admin encargado) |
| PUT | /api/solicitudes/{id}/cancelar | Cancelar según procedimiento |
| GET, POST | /api/reportes | Consultar/crear incidencia |
| PUT | /api/reportes/{id}/resolver | Resolver incidencia (admin) |
| GET, POST, PUT, DELETE | /api/grupos | Gestión de grupos |
| GET, POST | /api/grupos/{id}/estudiantes | Consultar/importar lista JSON |
| DELETE | /api/grupos/{id}/estudiantes/{carnet} | Retirar del grupo |
| GET, POST, PUT, DELETE | /api/usuarios | Administración de cuentas |
| GET, POST, PUT, DELETE | /api/horarios | Horario ordinario |
| GET, POST, DELETE | /api/bloqueos | Bloqueos temporales |
| POST | /api/bloqueos/espacios/{id}/mantenimiento | Procedimiento bloquear_espacio |
| GET | /api/consultas/historial | Auditoría admin |
| GET | /api/consultas/historial-reservas | Historial admin |

Catálogos CRUD: `/api/asignatura`, `/api/carrera`, `/api/categoria`, `/api/categoria-espacio`, `/api/disponibilidad-espacio`, `/api/espacio-recurso`, `/api/espacios`, `/api/motivo`, `/api/prioridades`, `/api/recursos`, `/api/rol`, `/api/ubicacion`. GET por colección o por `{id}`, POST colección, PUT/DELETE por `{id}`. Escritura reservada a administrador. Los nombres de propiedades JSON son camelCase.

## Integración pendiente con Angular

El frontend entregado tiene login sin lógica, listas vacías, formularios que llaman `pendienteApi` y cambios locales en el administrador. No se modificaron esos archivos. Crear servicios HttpClient y registrarlo en app.config.ts (provideHttpClient). Usar `withCredentials: true` en las llamadas, y exactamente localhost para ambas aplicaciones. Ver `INTEGRACION.md`.

## Estado de verificación

Se generaron archivos según el DDL extraído del respaldo y se revisaron las rutas y nombres de modelos estáticamente. El entorno de generación no dispone de SDK .NET ni servidor PostgreSQL para restaurar y ejecutar el proyecto, por lo que la compilación, restauración, prueba de procedimientos y prueba integral quedan pendientes. No se afirma que la rúbrica esté cumplida al 100%. No se modificaron archivos de tu computadora ni se incluyeron credenciales o datos de prueba inventados.
