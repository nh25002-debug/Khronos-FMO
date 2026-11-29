> Documento histórico de la versión anterior. Para la instalación actual consulte LEEME-ACTUALIZACION.md.

# Khrónos-FMO — ampliación del panel del encargado

Este parche se aplica **después de Khronos_Parche_Encargado.zip**, que ya instalaste y probaste. No sustituye los controladores de autenticación ni solicitudes del parche anterior. No contiene cambios de SQL, datos, contraseñas, Docker Compose ni paneles de administrador/docente.

## Instalar
1. Cierra sesión en el navegador. Haz una copia de los archivos que se reemplazarán.
2. Extrae el ZIP en `Proyecto_final`, combinando las carpetas. Reemplaza los tres archivos `encargado.component.*`. El archivo `EncargadoController.cs` es nuevo. Si la carpeta del backend tiene otro nombre, colócalo en el directorio `Controllers` donde está `SolicitudesController.cs`.
3. Desde PowerShell en `Proyecto_final`:
   ```powershell
   Test-Path .\Khronos-FMO_BackEnd\Controllers\EncargadoController.cs
   Test-Path .\Frontend-Khronos-FMO\src\app\encargado\encargado.component.ts
   docker compose up -d --build
   docker compose ps
   ```
   Ambos Test-Path deben devolver True (ajusta el nombre del backend si es necesario). No usar `down -v`.
4. Abrir http://localhost:4200/login, recargar la página sin caché o usar ventana privada e ingresar con ENC001 y la contraseña ya configurada.

## Alcance
- Inicio: estadísticas de espacios asignados, solicitudes pendientes y aprobadas.
- Solicitudes: conserva aprobación/rechazo y filtros de espacios/estado, utilizando el endpoint probado anteriormente.
- Mis laboratorios: consulta de nombre, estado, ubicación y capacidad.
- Calendario: vista semanal FullCalendar reutilizando la dependencia del docente, agenda por fecha y espacio, consulta de horarios ordinarios (solo lectura).
- Disponibilidad: CRUD del horario textual y estado informativo de `tbl_disponibilidad_espacio`. La base actual no usa esa tabla para validar las reservas; los bloqueos y horarios ordinarios sí tienen reglas de validación. No se altera esta política en el parche.
- Bloqueos: crear y quitar bloqueos temporales. PostgreSQL mantiene sus triggers para evitar traslapes.
- Mantenimiento: iniciar mediante `bloquear_espacio`, finalizar cambiando el estado a Disponible con registro en `tbl_historial` dentro de una transacción. El trigger existente impide bloquear espacios con reservas activas futuras.
- Recursos: asignar un elemento del catálogo existente a un espacio, cambiar cantidad, quitar la asociación. No crear ni eliminar elementos del catálogo global.
- Incidencias: consultar y actualizar el estado de los reportes de espacios propios; al resolver se registra el encargado, fecha y descripción de la solución.
- Historial: últimos 500 registros de `tbl_historial_reserva` de los espacios asignados (no historial global de administración).

## Seguridad y enfoque técnico
El nuevo `EncargadoController` está protegido con `[Authorize(Roles="Encargado")]`. Obtiene el carnet desde los claims de la sesión, filtra consultas LINQ mediante las asignaciones de `tbl_espacios` y verifica cada escritura dentro de una transacción Serializable con bloqueo de la fila del espacio y parámetros de EF Core. Las operaciones de aprobación/rechazo siguen utilizando el controlador del parche anterior y su procedimiento de PostgreSQL. No se cambian las restricciones originales, ni se modifican los demás endpoints preexistentes.

Se amplían las operaciones del encargado en disponibilidad, recursos, mantenimiento e incidencias conforme al alcance acordado en el chat. Revisar estos permisos con la matriz de requisitos del equipo. El administrador conserva los permisos existentes. Los mensajes de error genéricos del middleware original siguen presentes para excepciones de PostgreSQL.

## Pruebas de aceptación pendientes
1. Verificar que Inicio muestra 2 espacios y la reserva aprobada previamente (si los datos no han cambiado).
2. Abrir Mis laboratorios y Calendario; localizar la reserva del 30/11/2026, de 10 a 12.
3. Crear/editar/quitar una disponibilidad de prueba; comprobar persistencia tras recargar.
4. Crear un bloqueo en el Aula de prueba 1 para el 30/11/2026 de 10 a 11: debe ser rechazado por la reserva aprobada. Crear uno en horario libre y quitarlo tras verificarlo.
5. Probar mantenimiento en un espacio sin reservas activas, y finalizarlo. No alterar el espacio de una reserva vigente.
6. Asignar un recurso de prueba, editar cantidad y quitar la asociación de prueba sin afectar inventario original.
7. Crear un reporte con el docente y resolverlo con el encargado. Verificar historial.
8. Con otro encargado sin espacios asignados, verificar que no devuelve registros ajenos y que POST/PUT/DELETE sobre espacios ajenos responden 403. Verificar que Docente y Administrador no pueden acceder a `/api/encargado`.
9. Confirmar que los otros paneles siguen funcionando. Revisar requisitos de adjuntos y equipo requerido, que no forman parte de este parche.

## Estado de verificación
Se revisó el código contra los ZIP del backend, frontend integrado, parche previo y el SQL de PostgreSQL. Se verificó la sintaxis de TypeScript mediante el compilador disponible en el entorno, sin ejecutar Angular completo. El SDK .NET y Docker no están disponibles aquí. Se necesita compilar y ejecutar el parche en el equipo del proyecto antes de considerarlo validado.
