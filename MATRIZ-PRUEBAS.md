# Matriz de aceptación (documento final, v3)

Todas las filas están pendientes de ejecución en Docker; la columna evidencia indica qué guardar. No significa que hayan pasado. Realizar con fechas futuras no domingo, según el plazo configurado. Usar registros de prueba, no eliminar datos reales. Cerrar sesión entre roles o utilizar ventanas independientes.

| ID | Prueba de aceptación | Resultado esperado / evidencia |
|---|---|---|
| RF-01 | Autenticar cuentas precargadas; intentar carnet inexistente | Acceso válido y 401 para desconocido |
| RF-02 | Cerrar sesión y abrir URL del panel | Regresa a login; API protegida 401 |
| RF-03 | Docente intenta POST de horarios; estudiante Sistemas intenta solicitar; encargado ajeno intenta decisión | 403; datos no cambian |
| RF-04 | Comparar nombre, ubicación, capacidad de dos espacios | Coinciden con catálogo verificado |
| RF-05 | Asignar recurso/software a A y no B; consultar ambos | Solo A muestra el recurso |
| RF-06 | Administrador modifica capacidad y consulta historial | Cambio visible; evento ACTUALIZACION_CATALOGO |
| RF-07 | Docente filtra por franja libre y nombre de recurso | Solo espacios disponibles que tienen ese recurso; sin nombres de solicitantes |
| RF-08 | Encargado crea bloqueo propio con motivo y docente intenta reservarlo | Bloqueo visible; solicitud coincidente rechazada |
| RF-09 | Administrador y encargado cargan horario ordinario con vigencia | Clase aparece en fecha y franja; encargado no modifica espacio ajeno |
| RF-10 | Consultar calendario con clase, reserva y franja libre | Las tres situaciones se distinguen |
| RF-11 | Cancelar aprobada futura y recargar calendario | Ocupación desaparece si no hay otra |
| RF-12 | Docente y PR26002 solicitan para su grupo, fecha, franja, motivo y recursos | Registro pendiente con responsable y grupo; PR26001 no solicita |
| RF-13 | Intentar extraordinaria con justificación vacía y luego válida | La primera se impide, la segunda se registra |
| RF-14 | Consultar solicitudes propias desde dos cuentas | Cada cuenta solo ve las propias; pendiente visible |
| RF-15 | Editar solicitud pendiente, después intentar cambio hacia una franja ocupada | Cambio válido persiste; inválido conserva anterior |
| RF-16 | Cancelar pendiente/aprobada futura; intentar cancelar pasada | Futura cancelada y franja liberada; pasada rechazada |
| RF-17 | Con ocupación 08:00–09:00 pedir 08:30–09:30 y 09:00–10:00 | Conflicto en primera; segunda admisible si no hay otra regla |
| RF-18 | Dos solicitudes pendientes para misma franja; dos sesiones del encargado aprueban simultáneamente | Solo una aprobada; la otra obtiene conflicto |
| RF-19 | Configurar capacidad 25; grupos inscritos de 0, 25 y 26 | Se rechazan 0 y 26; admite 25 si no hay otra restricción |
| RF-20 | Solicitar nombre exacto de recurso inexistente | Advertencia que identifica recurso faltante |
| RF-21 | Dos encargados con espacios distintos consultan bandeja | Solo pendientes de sus espacios |
| RF-22 | Aprobar válida; rechazar sin motivo y después con motivo | Aprobación ocupa; rechazo sin motivo no pasa; rechazo válido libera |
| RF-23 | Crear, aprobar y cancelar una solicitud; consultar Historial | Tres eventos con autor y fecha en orden; una edición agrega evento propio |
| RF-24 | Solicitante revisa rechazo | Mismo motivo registrado por encargado |
| RF-25 | Aprobar dentro/fuera de intervalo; cancelar después una aprobada dentro | Cuenta aprobaciones en intervalo y separa cancelaciones posteriores |
| RF-26 | Configurar 3 días por espacio; si hoy es día 1, probar día 3 y 4 | Rechaza día 3; admite 4 si cumple las demás reglas |
| RF-27 | Encargado no asignado intenta PUT decisión con ID real | 403 y solicitud continúa pendiente |
| RF-28 | Crear clase, extraordinaria aprobada y bloqueo | Etiquetas y colores distintos; clase mantiene su vigencia |
| RF-29 | Aprobar, rechazar y cancelar; mirar Mailpit; detener servicio correo y repetir una decisión | Mensaje con espacio/fecha/hora; ante fallo se conserva decisión y logs registran error |
| RNF-01 | Cargar 100 ocupaciones; 5 sesiones hacen 20 consultas cada una | Registrar tiempos individuales; cada consulta menor de 10 s |
| RNF-02 | Medir validación de solicitud | Hasta 10 s; guardar tiempos |
| RNF-03 | Repetir escenario RF-18 en sesiones simultáneas | Una sola confirmada; guardar respuestas y consulta BD |
| RNF-04 | Verificar hash almacenado sin mostrarlo; probar rol ajeno | No hay contraseña en claro; denegación de permiso |
| RNF-05 | Docente y estudiante habilitado envían sin ayuda | Cada uno dentro de 5 minutos |
| RNF-06 | Chrome Android y escritorio, calendario y estado | Controles visibles; anotar versión y resolución |
| RNF-07 | 20 horas: una consulta autenticada del calendario por minuto | >=1140 respuestas correctas de 1200; guardar registro, no declarar antes de ejecutar |
| RNF-08 | Otro integrante restaura respaldo en otra base y consulta responsable/estado/fecha | Guía y diccionario permiten recuperar la información |

## Datos de preparación
- Usar DOC001 y un grupo con inscritos (por ejemplo, ESD115/01, verificar su matrícula actual). DOC002 es responsable del grupo IND001/01. PR26002 está inscrita en este grupo en el respaldo entregado.
- Encargado ENC001 está asignado a los dos espacios de prueba en el respaldo. Crear un segundo encargado y asignarle otro espacio para probar RF-21 y RF-27.
- Para SMTP fallido: `docker compose stop correo`; al terminar `docker compose up -d correo`. Consultar `docker compose logs --tail=100 backend`.
- No publicar contraseñas, datos personales, ni archivos de respaldo en GitHub. Censurar nombres/carnets/correos cuando se adjunte evidencia.
