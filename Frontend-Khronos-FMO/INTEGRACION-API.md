# Khrónos-FMO — frontend integrado

## Instalación
Conservar el backend, la base de datos y docker-compose.yml que ya funcionan. Hacer una copia de seguridad de la carpeta Frontend-Khronos-FMO y reemplazarla por la carpeta de este ZIP. Desde Proyecto_final: `docker compose up -d --build frontend`. Abrir http://localhost:4200. No eliminar volúmenes.

## Cambios
- HttpClient centralizado en src/app/api.service.ts, rutas relativas /api y cookies. Nginx conserva el proxy al backend.
- Login por carnet (el DTO no admite correo), cierre de sesión real y guard de roles que consulta auth/me. Los permisos efectivos siguen en C#.
- Administrador: resumen, solicitudes y decisiones, CRUD de espacios y usuarios, asignación y retiro de categorías de espacios, reportes y resolución, historial, CRUD de horarios ordinarios.
- Docente: espacios, reservas propias, solicitud y cancelación, calendario de aprobadas, horarios ordinarios, grupos (creación), importación y retiro de estudiantes, reportes y filtros.
- Excel: Carnet, Nombre, Apellido, Correo electrónico; CódigoCarrera opcional si se selecciona una carrera predeterminada. No se infieren apellidos.
- Reservas: se selecciona asignatura, grupo y motivo existentes. Cantidad de estudiantes proviene del grupo. Equipo requerido no está disponible en el DTO; no se simula su persistencia.
- Reportes: los campos de inspección se incorporan a la descripción porque el DTO no tiene columnas separadas; fechaHora la establece el servidor. Sin carga de archivos adjuntos.

## Pruebas locales sugeridas
1. Ingresar con ADM004 y la contraseña que ya estableció. Revisar espacios, usuarios, resumen e historial.
2. En Usuarios, editar DOC001 y establecer una contraseña nueva de al menos ocho caracteres. Conservar sus demás datos y rol. No se cambia ninguna contraseña automáticamente.
3. Cerrar sesión; ingresar con DOC001. Consultar sus grupos y espacios. Crear una solicitud con fecha futura válida y horario libre. Verificar que aparece en Mis reservas.
4. Volver al administrador; aprobar o rechazar la solicitud. Verificar estado como docente y calendario si fue aprobada.
5. Crear un reporte de prueba y resolverlo como administrador. Probar importación Excel con un grupo de prueba y retirar un estudiante.
6. Probar CRUD con registros de prueba, no borrar datos existentes. Verificar que la base de datos rechaza conflictos y restricciones.
7. Si hay errores: `docker compose logs --tail=100 backend` y consola de red del navegador. HTTP 401 indica sesión ausente o vencida, 403 permisos, 409 conflicto de reglas de BD.

## Verificación y límites
Compilador Angular ngc con --noEmit ejecutado sobre dependencias originales: sin errores. No se ejecutó Docker ni una compilación de empaquetado completa: las dependencias nativas del ZIP original son para Windows. Tampoco se probaron escrituras contra PostgreSQL real. Se conservan los archivos CSS e imágenes originales, con estilos adicionales para el editor. No se implementaron todas las rutas auxiliares del backend como pantallas independientes (catálogos generales, bloqueos temporales, recursos/disponibilidad). No se certifica cumplimiento total de la rúbrica. El backend y la base de datos quedan intactos.
