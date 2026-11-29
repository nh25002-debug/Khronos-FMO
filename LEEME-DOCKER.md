> Documento histórico de la versión anterior. Para la instalación actual consulte LEEME-ACTUALIZACION.md.

# Khronos-FMO — Docker Compose

Extraer este ZIP directamente dentro de Proyecto_final, conservando las carpetas originales y el backend entregado. Los archivos incluidos son configuraciones, no reemplazan el código fuente. La estructura debe contener docker-compose.yml, database/base28.1.sql, BackEnd/Khronos.Api.csproj y Frontend-Khronos-FMO/package.json y package-lock.json.

Con Docker Desktop iniciado, abrir PowerShell en Proyecto_final:

```powershell
docker compose config
docker compose up --build -d
docker compose ps
docker compose logs -f backend
```

- Angular: http://localhost:4200
- API: http://localhost:5080/api (usar rutas concretas, p. ej. /api/auth/me; puede devolver 401 sin sesión)
- OpenAPI: http://localhost:5080/openapi/v1.json
- pgAdmin: http://localhost:8080; usuario admin@ues.edu.sv, contraseña ues2026.
- Registrar servidor en pgAdmin: host pg-ues, puerto 5432, base Khronos-FMO, usuario postgres, contraseña ues2026. Desde Windows usar localhost:5434.

La base se restaura automáticamente SOLO al inicializar un volumen vacío. Si ya existe pgdata, Docker conserva sus datos y no vuelve a ejecutar el SQL. Si la base ya contiene las 23 tablas del respaldo, no hace falta restaurarla. Si el volumen antiguo no contiene la base, consultar primero `docker compose logs pg-ues` y `docker compose exec pg-ues psql -U postgres -l`. Si la base no existe, crearla con `docker compose exec pg-ues createdb -U postgres Khronos-FMO`. Si está vacía, restaurar con `docker compose exec -T pg-ues psql -U postgres -d Khronos-FMO -v ON_ERROR_STOP=1 -f /docker-entrypoint-initdb.d/01-base.sql`. No ejecutar sobre una base con tablas existentes ni borrar el volumen sin respaldo. Tras recuperar el servicio, repetir `docker compose up -d`.

Para detener sin borrar datos: `docker compose down`. No usar `down -v` salvo que se quiera eliminar los datos persistentes.

La API se conecta a pg-ues:5432 mediante una variable de entorno; no se necesita editar appsettings.json. Nginx sirve Angular y reenvía /api/ al backend. En los servicios Angular usar URL relativa `/api`, no `http://backend:8080` (solo accesible dentro de Docker). Si se utiliza la dirección directa localhost:5080, conservar withCredentials: true y el origen localhost:4200. Los formularios originales todavía no consumen la API; consultar BackEnd/INTEGRACION.md. Docker no implementa esos formularios.

Se usa build Angular de desarrollo para evitar los límites de tamaño de CSS/bundle de producción durante la defensa. Se usa ASPNETCORE_ENVIRONMENT=Development para exponer OpenAPI. Credenciales y puertos son de desarrollo local, no para producción. Si se cambia la contraseña de un volumen existente, actualizar también el usuario PostgreSQL; cambiar la variable por sí solo no modifica su contraseña.

No se ejecutó Docker ni se compiló el proyecto en el entorno de generación. Se verificó el YAML, las rutas y el estructura del SQL. Los Dockerfiles y proxy deben comprobarse en Docker Desktop.

El archivo SQL sustituye al respaldo binario en Compose. El script 01-restaurar.sh antiguo puede eliminarse: ya no se monta. Se corrigió SET default_tablespace para usar una cadena vacía válida. No se ha ejecutado la restauración en PostgreSQL.
