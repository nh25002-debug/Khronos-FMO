# Khrónos-FMO — actualización de base de datos

Esta carpeta parte exclusivamente del archivo Proyecto_final(2).zip. Conserva el panel ampliado del encargado y las correcciones manuales del calendario y del formulario de recursos. La base SQL corresponde al respaldo Khronos-FMO-Actualizada.backup, sin modificar sus reglas ni introducir contraseñas predeterminadas.

## 1. Separación de las instalaciones

No reemplazar la carpeta anterior. Extraer el ZIP de entrega en Documentos, de modo que la carpeta nueva se llame Proyecto_final_actualizado. No ejecutar `docker compose down -v`.

En PowerShell, detener la instalación anterior (mantiene sus volúmenes):

```powershell
cd "$env:USERPROFILE\Documents\Proyecto_final"
docker compose stop
```

Opcionalmente, antes de detenerla, respaldar la base de datos existente:

```powershell
docker compose exec pg-ues pg_dump -U postgres -d Khronos-FMO -Fc -f /tmp/khronos-anterior.backup
docker compose cp pg-ues:/tmp/khronos-anterior.backup ./khronos-anterior.backup
```

Iniciar desde la nueva carpeta:

```powershell
cd "$env:USERPROFILE\Documents\Proyecto_final_actualizado"
docker compose up -d --build
docker compose ps
```

El nombre explícito de proyecto `khronos_actualizado` y los contenedores nuevos evitan reutilizar el volumen anterior. Las instalaciones usan los mismos puertos: no pueden estar activas simultáneamente. PostgreSQL restaura el SQL en un volumen nuevo y el healthcheck exige 24 tablas. Si el volumen nuevo ya existía, no vuelve a inicializarse automáticamente.

## 2. Verificar PostgreSQL y la API

```powershell
docker compose exec pg-ues psql -U postgres -d Khronos-FMO -c "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='public' AND table_type='BASE TABLE';"
docker compose exec pg-ues psql -U postgres -d Khronos-FMO -c "SELECT u.carnet_usuario, r.rol FROM tbl_usuarios u JOIN tbl_rol r ON r.id_rol=u.id_rol ORDER BY u.carnet_usuario;"
$api=Invoke-RestMethod http://localhost:5080/openapi/v1.json
$api.paths.PSObject.Properties.Name
```

Esperado: 24 tablas, los cuatro roles y rutas /api/estudiante y /api/notificaciones. Revisar `docker compose logs --tail=80 pg-ues` si la inicialización falla.

## 3. Configurar contraseñas de las cuentas del respaldo

El SQL original contiene hashes de ASP.NET Identity, marcadores de demostración y cuentas estudiantiles sin configurar. El backend admite Identity y BCrypt; no es posible deducir la contraseña original a partir de un hash. La utilidad local establece una clave BCrypt elegida por el operador. Ejecutar uno por uno; escribir una contraseña de al menos ocho caracteres cuando se solicite (no se muestra mientras se escribe).

```powershell
docker compose exec backend dotnet Khronos.Api.dll --establecer-clave ADM004
docker compose exec backend dotnet Khronos.Api.dll --establecer-clave ENC001
docker compose exec backend dotnet Khronos.Api.dll --establecer-clave DOC001
docker compose exec backend dotnet Khronos.Api.dll --establecer-clave DOC002
docker compose exec backend dotnet Khronos.Api.dll --establecer-clave PR26001
docker compose exec backend dotnet Khronos.Api.dll --establecer-clave PR26002
```

Si el terminal no permite entrada interactiva, se puede usar la variable KHRONOS_NUEVA_CLAVE con `docker compose exec -e` (evitar contraseñas en archivos, comandos guardados o capturas). La utilidad no es un endpoint HTTP. No se configuraron contraseñas conocidas en el archivo SQL.

El respaldo vincula DOC001 y DOC002 al mismo perfil; revisar si esa decisión fue intencional antes de editar sus datos personales. No se alteró esa relación.

## 4. Acceso

Frontend: http://localhost:4200
OpenAPI: http://localhost:5080/openapi/v1.json
pgAdmin: http://localhost:8080
Desde pgAdmin, servidor `pg-ues`, puerto interno 5432, base `Khronos-FMO`. Se mantienen las credenciales locales de Docker Compose; cambiar para un despliegue real.

## 5. Cambios y pruebas necesarias

- Usuarios: id_perfil admite NULL; las cuentas de estudiantes se vinculan al carnet ya registrado en tbl_estudiantes. El administrador puede crear una cuenta para un estudiante existente y restablecer su contraseña. El perfil de personal sigue siendo obligatorio. No se permite convertir cuentas de personal a estudiantes ni viceversa desde el editor.
- Estudiante: panel con grupos inscritos, horarios, reservas de grupo, espacios, solicitudes propias, notificaciones y cierre de sesión. El procedimiento registrar_solicitud_estudiante y los triggers existentes validan las solicitudes. Ingeniería Industrial (I505502) puede solicitarlas; otras carreras solo consultan. Los campos tipo y justificación son obligatorios. Las solicitudes pendientes se pueden editar si cumplen las reglas de la BD. El encargado ve tipo y justificación antes de decidir. La cancelación usa el procedimiento existente.
- Notificaciones: consulta y marcado como leídas, restringidos al estudiante autenticado. Los triggers de la BD crean notificaciones para cambios de horarios y estados de reservas.
- Correcciones adicionales: mensajes específicos de reglas de negocio (P0001), mensaje de conflicto de integridad referencial, limpieza del formulario de bloqueos y pequeños ajustes visuales. No se eliminan automáticamente dependencias de laboratorios.

Pruebas prioritarias:
1. Iniciar sesión con ADM004, ENC001 y un docente; revisar sus paneles y las funciones previamente probadas.
2. Iniciar sesión con PR26001 (Sistemas) y comprobar que no pueda crear reservas, incluso vía API.
3. Iniciar sesión con PR26002 (Industrial), seleccionar el grupo Industrial al que pertenece y solicitar una reserva futura que no choque con horarios existentes. Indicar tipo y justificación.
4. Editar esa solicitud pendiente y verificar sus datos; aprobarla como ENC001; verificar que se muestra en el calendario y que el estudiante recibe una notificación. Marcarla como leída; comprobar persistencia al recargar.
5. Probar cancelación antes de que comience la reserva; crear otra solicitud y rechazarla con motivo. Comprobar notificaciones y permisos entre cuentas.
6. Repetir pruebas de grupos, recursos, mantenimiento, disponibilidad, bloqueos, reportes y horarios ordinarios. No se migraron las pruebas del volumen anterior.

## 6. Límites conocidos

No se ejecutó Docker, PostgreSQL ni la compilación completa de .NET/Angular en el entorno de generación. Se realizaron revisiones estáticas y de integridad del ZIP. Los módulos nuevos requieren pruebas reales. No se afirma cumplimiento total de la rúbrica. Archivos adjuntos, equipo requerido de reservas, eliminación automática de dependencias, auditoría de paquetes y requisitos aún no comprobados siguen pendientes. La función heredada `fn_khronos_validar_solicitud_estudiante` menciona una tabla `tbl_carrera_espacio` ausente; no está asociada a un trigger del respaldo y no se usa desde la nueva API. Se preserva el respaldo y se utiliza el procedimiento estudiantil y el trigger activo `fn_validar_solicitud_estudiante`, que limita las reservas a Industrial. Consultar al equipo de BD antes de activar la función heredada.

## 7. Volver al proyecto anterior

Detener la nueva instalación con `docker compose stop` desde esta carpeta. Abrir la carpeta Proyecto_final anterior y ejecutar `docker compose up -d`. El volumen anterior no se toca. Las guías previas dentro de este ZIP son documentación histórica; para instalar la base nueva prevalece esta guía.
