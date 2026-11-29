# Plan de pruebas — pendiente de ejecución

| Caso | Acción | Resultado esperado |
|---|---|---|
| P01 | Login válido con cuenta BCrypt | 200, cookie, rol |
| P02 | Clave incorrecta | 401 |
| P03 | GET privado sin cookie | 401 |
| P04 | Docente intenta crear espacio | 403 |
| P05 | Admin crea/consulta/edita/elimina catálogo sin dependencias | 201/200/204/204 |
| P06 | Reserva válida con grupo propio | 201 y fila pendiente |
| P07 | Hora final menor | 400 |
| P08 | Grupo ajeno | 403 |
| P09 | Reserva que incumple trigger de horario o capacidad | 409 |
| P10 | Encargado aprueba pendiente | 200 y registro de historial |
| P11 | Admin no encargado intenta aprobar | 409 por procedimiento |
| P12 | Rechazo sin motivo | 400 |
| P13 | Importación con FK inválida a mitad de lista | 409, rollback de todas las filas |
| P14 | Docente lista reportes | Solo propios |
| P15 | Consulta calendario | Solo aprobadas dentro del intervalo |
| P16 | Ejecución de Sql/analisis.sql | Planes y costos reales para defensa |

Registrar captura de Postman, consulta pgAdmin antes/después y resultado real; no marcar aprobado sin ejecución.
