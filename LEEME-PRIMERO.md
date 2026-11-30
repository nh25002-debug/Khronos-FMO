# Khrónos-FMO — versión de pruebas consolidada

Base: Proyecto_final(5).zip y documento final de requisitos v3, 12/11/2026. Se mantienen las 24 tablas originales y se agregan dos columnas, funciones y restricciones. Los archivos de inicialización originales se conservan. No contiene .git, node_modules ni binarios de compilación.

## Actualizar tu instalación existente
1. Guarda una copia de tu carpeta Proyecto_final antes de reemplazar archivos (especialmente cambios locales).
2. Extrae este ZIP **dentro** de Proyecto_final, acepta reemplazar los archivos. Los directorios Frontend-Khronos-FMO, Khronos-FMO_BackEnd y database deben quedar directamente allí.
3. Abre Docker Desktop. Desde PowerShell en Proyecto_final ejecuta:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\INSTALAR-ACTUALIZACION.ps1
```

El script compila primero, detiene frontend/backend, conserva el proyecto Docker `khronos_actualizado`, crea una copia pg_dump en `respaldos/`, aplica migraciones y vuelve a iniciar. Si falla, no borres volúmenes; comparte el error exacto. Si ya existía la base, conserva cuentas y contraseñas. Si es una instalación nueva, configura las claves de las cuentas precargadas con `docker compose exec backend dotnet Khronos.Api.dll --establecer-clave CARNET`.

## Accesos
- Sistema: http://localhost:4200 (Ctrl+F5; vuelve a iniciar sesión).
- API: http://localhost:5080; pgAdmin: http://localhost:8080.
- Buzón de prueba Mailpit: http://localhost:8025. Se capturan correos de prueba, **no se entregan a direcciones reales**. Para SMTP real, usar SMTP_HOST, SMTP_PORT, SMTP_FROM, SMTP_USER, SMTP_PASSWORD, SMTP_SSL en un .env local no versionado; no subir claves a Git.
- Para iniciar normalmente: `docker compose up -d`; apagar: `docker compose stop`; nunca `docker compose down -v` si quieres conservar datos.

## Decisiones y límites
- Las nuevas solicitudes son extraordinarias y justificadas; los horarios oficiales son un flujo independiente. Las reservas históricas sin tipo se conservan y se muestran como históricas.
- El plazo inicial por espacio es 0 porque el respaldo no define valores oficiales. Configúralo desde Administrador > Espacios académicos > Editar. Los valores de 8 y 3 días del análisis previo no se imponen automáticamente a todos los espacios.
- Se usa la ubicación del catálogo que contiene “industrial” para delimitar espacios de Ingeniería Industrial. El respaldo tiene esa ubicación, pero no tiene ningún espacio asignado a ella. Para la prueba con PR26002, crea un espacio de prueba en esa ubicación, con capacidad suficiente y encargado ENC001, sin modificar los otros espacios. Grupo industrial de prueba: IND001, grupo 01 (verificar inscripción). No se crean registros ficticios automáticamente.
- Los recursos se registran por nombres separados por comas; la advertencia compara los nombres con el catálogo, no reserva inventario ni cantidades de equipo. El filtro de disponibilidad se basa en las ocupaciones confirmadas y el estado del espacio, no en disponibilidad textual informal.
- Los correos tienen registro en logs del backend incluso si fallan. Las aprobaciones, rechazos y cancelaciones se mantienen aunque falle SMTP. El servidor SMTP local es una prueba, no correo institucional.
- Los pendientes no ocupan una franja; se validan al enviar y al aprobar. Se agrega restricción de exclusión de intervalos aprobados por espacio. La migración falla de forma segura si existen datos históricos incompatibles, sin borrarlos.
- No se modificaron versiones NuGet/npm sin poder verificar sus dependencias; revisar vulnerabilidades antes de desplegar fuera del piloto.
- Se verificó sintaxis TypeScript por transpilación y estructura YAML, no la compilación Angular completa, .NET ni ejecución PostgreSQL: esas herramientas no están instaladas en el entorno de preparación. Usar MATRIZ-PRUEBAS.md para verificar los resultados, no declarar los 37 requisitos aprobados sin evidencia.

## Respaldo y restauración de prueba
Para un respaldo manual: `docker compose exec -T pg-ues pg_dump -U postgres -d Khronos-FMO -Fc -f /tmp/khronos.backup` y `docker compose cp pg-ues:/tmp/khronos.backup ./Khronos.backup`.
Para verificar una copia, crea **otra** base con nombre único (ej. Khronos-PruebaRestauracion): `docker compose exec -T pg-ues createdb -U postgres Khronos-PruebaRestauracion`. Copia un respaldo: `docker compose cp ./Khronos.backup pg-ues:/tmp/restaurar.backup`. Restaura en la base de prueba: `docker compose exec -T pg-ues pg_restore -U postgres -d Khronos-PruebaRestauracion --exit-on-error /tmp/restaurar.backup`. Comprueba los datos de esa base y no apuntes el sistema a ella sin intención. No restaures encima de Khronos-FMO.
