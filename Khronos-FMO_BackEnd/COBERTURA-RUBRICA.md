# Cobertura técnica preliminar (no equivale a aprobación)

| Criterio | Evidencia propuesta | Estado |
|---|---|---|
| B1–B3 | Models, AppDbContext y respaldo original | Mapeado; explicar ERD original y validar restauración |
| B4 | Respaldo original y diagnóstico | Datos reales no verificados en ejecución |
| B5–B6 | Controllers, UseNpgsql, pruebas HTTP | Código preparado, ejecución pendiente |
| B7 | Índices originales idx_bloqueo_espacio_fecha, idx_historial_fecha_accion, idx_historial_solicitud, idx_solicitud_espacio_fecha_estado | DDL identificado; evaluar planes |
| B8 | Transacciones explícitas en usuarios, grupos, solicitudes, horarios, bloqueos | Implementadas, prueba rollback pendiente |
| B9 | AsNoTracking, proyecciones, filtros, Sql/analisis.sql | EXPLAIN preparado, costos no medidos |
| B10 | CALL registrar_solicitud_reserva, aprobar_rechazar_solicitud, cancelar_solicitud, cargar_horario_ordinario, bloquear_espacio; vista v_solicitudes_detalle; triggers de BD | Usados desde API, verificar resultados |
| B11–B12 | Verbos HTTP, múltiples modelos/controladores | Código generado, prueba pendiente |
| P7–P9 | INTEGRACION.md | Pendiente conectar frontend y verificar CRUD y errores |
| P12 | README | Incluido; Git/despliegue del equipo pendiente |
| INR I1–I10 | Matriz real del equipo y demostración | No se suministró especificación formal de Khronos; no se inventan identificadores de requisito |

Fuentes de diseño: Guía API REST con C# (.NET 10) y PostgreSQL en Docker — CRUD de productos; Guía 2 Relaciones, DTOs y SQL directo; transcripción de Base de Datos II; Documento-Defensa-Rubrica; frontend y respaldo entregados.
