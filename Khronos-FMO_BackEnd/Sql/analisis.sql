-- Ejecutar en la base restaurada, pgAdmin Query Tool. No altera datos.
SELECT schemaname, tablename, indexname, indexdef FROM pg_indexes WHERE schemaname='public' ORDER BY tablename,indexname;
SELECT routine_name,routine_type FROM information_schema.routines WHERE routine_schema='public' ORDER BY routine_name;
SELECT table_name FROM information_schema.views WHERE table_schema='public';
SELECT event_object_table, trigger_name, event_manipulation FROM information_schema.triggers WHERE trigger_schema='public' ORDER BY event_object_table,trigger_name;
-- Ajustar espacio y fecha a datos de prueba reales.
EXPLAIN (ANALYZE, BUFFERS) SELECT id_solicitud, fecha, hora_inicio, hora_fin FROM public.tbl_solicitud_reserva WHERE id_espacio=1 AND fecha=DATE '2026-12-02' AND estado='APROBADA';
EXPLAIN (ANALYZE, BUFFERS) SELECT id_bloqueo,hora_inicio,hora_fin FROM public.tbl_bloqueo_temporal WHERE id_espacio=1 AND fecha=DATE '2026-12-02';
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM public.v_solicitudes_detalle WHERE id_espacio=1 AND fecha=DATE '2026-12-02';
-- Comparar costo estimado, filas reales, tiempo y buffers. Un Sequential Scan puede ser mejor en tablas pequeñas.
