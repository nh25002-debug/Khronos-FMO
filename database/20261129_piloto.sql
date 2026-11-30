BEGIN;
ALTER TABLE public.tbl_espacios ADD COLUMN IF NOT EXISTS dias_anticipacion integer NOT NULL DEFAULT 0 CHECK (dias_anticipacion >= 0);
ALTER TABLE public.tbl_solicitud_reserva ADD COLUMN IF NOT EXISTS recursos_requeridos text;
CREATE OR REPLACE FUNCTION public.fn_validacion_piloto() RETURNS trigger LANGUAGE plpgsql SET search_path=public AS $$
DECLARE n integer; cap integer; plazo integer; rol_usuario text;
BEGIN
 IF NEW.estado NOT IN ('PENDIENTE','APROBADA') THEN RETURN NEW; END IF;
 SELECT capacidad,dias_anticipacion INTO cap,plazo FROM tbl_espacios WHERE id_espacio=NEW.id_espacio;
 SELECT count(*) INTO n FROM tbl_estudiante_grupo WHERE id_grupo=NEW.id_grupo;
 IF n<=0 OR cap IS NULL OR n>cap THEN RAISE EXCEPTION 'La cantidad de asistentes debe ser positiva y no superar la capacidad del espacio'; END IF;
 IF TG_OP='INSERT' THEN
  NEW.recursos_requeridos=COALESCE(NEW.recursos_requeridos,NULLIF(current_setting('khronos.recursos_requeridos',true),''));
  IF NEW.fecha-CURRENT_DATE<plazo THEN RAISE EXCEPTION 'No cumple el plazo de anticipación de % días',plazo; END IF;
 ELSIF ROW(NEW.fecha,NEW.hora_inicio,NEW.hora_fin,NEW.id_espacio,NEW.id_grupo,NEW.id_motivo,NEW.justificacion,NEW.recursos_requeridos) IS DISTINCT FROM ROW(OLD.fecha,OLD.hora_inicio,OLD.hora_fin,OLD.id_espacio,OLD.id_grupo,OLD.id_motivo,OLD.justificacion,OLD.recursos_requeridos) THEN
  IF OLD.estado<>'PENDIENTE' OR NEW.estado<>'PENDIENTE' OR OLD.fecha+OLD.hora_inicio<=LOCALTIMESTAMP THEN RAISE EXCEPTION 'Solo se pueden editar solicitudes pendientes antes del inicio'; END IF;
  IF NEW.fecha-CURRENT_DATE<plazo THEN RAISE EXCEPTION 'No cumple el plazo de anticipación de % días',plazo; END IF;
 END IF;
 SELECT r.rol INTO rol_usuario FROM tbl_usuarios u JOIN tbl_rol r ON r.id_rol=u.id_rol WHERE u.carnet_usuario=NEW.carnet_usuario;
 IF rol_usuario='Estudiante' AND NOT EXISTS(SELECT 1 FROM tbl_espacios e JOIN tbl_ubicacion u ON u.id_ubicacion=e.id_ubicacion WHERE e.id_espacio=NEW.id_espacio AND lower(u.nombre) LIKE '%industrial%') THEN RAISE EXCEPTION 'La reserva estudiantil se limita a espacios de Ingeniería Industrial'; END IF;
 RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS trg_validacion_piloto ON public.tbl_solicitud_reserva;
CREATE TRIGGER trg_validacion_piloto BEFORE INSERT OR UPDATE ON public.tbl_solicitud_reserva FOR EACH ROW EXECUTE FUNCTION public.fn_validacion_piloto();
CREATE OR REPLACE FUNCTION public.fn_auditar_solicitud_piloto() RETURNS trigger LANGUAGE plpgsql SET search_path=public AS $$
BEGIN
 IF TG_OP='INSERT' THEN
 INSERT INTO tbl_historial(fecha,fecha_hora,donde,modificacion,carnet_usuario,id_solicitud) VALUES(CURRENT_DATE,CURRENT_TIMESTAMP,'tbl_solicitud_reserva','CREADA',NEW.carnet_usuario,NEW.id_solicitud);
 ELSIF OLD.estado=NEW.estado AND ROW(OLD.fecha,OLD.hora_inicio,OLD.hora_fin,OLD.id_espacio,OLD.id_grupo,OLD.id_motivo,OLD.justificacion,OLD.recursos_requeridos) IS DISTINCT FROM ROW(NEW.fecha,NEW.hora_inicio,NEW.hora_fin,NEW.id_espacio,NEW.id_grupo,NEW.id_motivo,NEW.justificacion,NEW.recursos_requeridos) THEN
 INSERT INTO tbl_historial(fecha,fecha_hora,donde,modificacion,carnet_usuario,id_solicitud) VALUES(CURRENT_DATE,CURRENT_TIMESTAMP,'tbl_solicitud_reserva','EDITADA',NEW.carnet_usuario,NEW.id_solicitud);
 END IF; RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS trg_auditar_solicitud_piloto ON public.tbl_solicitud_reserva;
CREATE TRIGGER trg_auditar_solicitud_piloto AFTER INSERT OR UPDATE ON public.tbl_solicitud_reserva FOR EACH ROW EXECUTE FUNCTION public.fn_auditar_solicitud_piloto();

-- Pendientes no ocupan una franja; cada decisión revalida la ocupación confirmada.
CREATE OR REPLACE FUNCTION public.fn_validar_reservas() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_conflictos INTEGER;
BEGIN
    SELECT COUNT(*)::INTEGER
    INTO v_conflictos
    FROM tbl_solicitud_reserva r
    WHERE r.id_espacio = NEW.id_espacio
      AND r.fecha = NEW.fecha
      AND r.id_solicitud IS DISTINCT FROM NEW.id_solicitud
      AND r.estado = 'APROBADA'
      AND NEW.hora_inicio < r.hora_fin
      AND NEW.hora_fin > r.hora_inicio;

    IF v_conflictos > 0
       AND NEW.estado IN ('PENDIENTE', 'APROBADA') THEN
        RAISE EXCEPTION
            'El espacio ya tiene una solicitud o reserva en ese horario.';
    END IF;

    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.fn_validar_horario_grupo() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_dia tipo_dia_semana;
    v_conflictos INTEGER;
BEGIN
    v_dia := CASE EXTRACT(ISODOW FROM NEW.fecha)
        WHEN 1 THEN 'Lunes'::tipo_dia_semana
        WHEN 2 THEN 'Martes'::tipo_dia_semana
        WHEN 3 THEN 'Miercoles'::tipo_dia_semana
        WHEN 4 THEN 'Jueves'::tipo_dia_semana
        WHEN 5 THEN 'Viernes'::tipo_dia_semana
        WHEN 6 THEN 'Sabado'::tipo_dia_semana
        ELSE NULL
    END;

    SELECT COUNT(*)::INTEGER
    INTO v_conflictos
    FROM tbl_solicitud_reserva r
    WHERE r.id_grupo = NEW.id_grupo
      AND r.fecha = NEW.fecha
      AND r.id_solicitud IS DISTINCT FROM NEW.id_solicitud
      AND r.estado = 'APROBADA'
      AND NEW.hora_inicio < r.hora_fin
      AND NEW.hora_fin > r.hora_inicio;

    IF v_dia IS NOT NULL THEN
        SELECT v_conflictos + COUNT(*)::INTEGER
        INTO v_conflictos
        FROM tbl_horario_ordinario h
        WHERE h.id_grupo = NEW.id_grupo
          AND h.dia_semana = v_dia
          AND NEW.fecha BETWEEN h.fecha_inicio_vigencia
                            AND h.fecha_fin_vigencia
          AND NEW.hora_inicio < h.hora_finalizacion
          AND NEW.hora_fin > h.hora_inicio;
    END IF;

    IF v_conflictos > 0 THEN
        RAISE EXCEPTION
            'El grupo ya tiene otra actividad en ese horario.';
    END IF;

    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.fn_horario_khronos() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
 IF EXISTS(SELECT 1 FROM tbl_espacios WHERE id_espacio=NEW.id_espacio AND estado='En_mantenimiento') THEN RAISE EXCEPTION 'Espacio en mantenimiento'; END IF;
 IF EXISTS(SELECT 1 FROM tbl_horario_ordinario h WHERE h.id_grupo=NEW.id_grupo AND h.id_horario IS DISTINCT FROM NEW.id_horario AND h.dia_semana=NEW.dia_semana AND h.fecha_inicio_vigencia<=NEW.fecha_fin_vigencia AND h.fecha_fin_vigencia>=NEW.fecha_inicio_vigencia AND h.hora_inicio<NEW.hora_finalizacion AND h.hora_finalizacion>NEW.hora_inicio) THEN RAISE EXCEPTION 'Grupo con horario simultáneo'; END IF;
 IF EXISTS(SELECT 1 FROM tbl_solicitud_reserva s WHERE (s.id_espacio=NEW.id_espacio OR s.id_grupo=NEW.id_grupo) AND s.estado = 'APROBADA' AND s.fecha BETWEEN NEW.fecha_inicio_vigencia AND NEW.fecha_fin_vigencia AND extract(isodow FROM s.fecha)=array_position(ARRAY['Lunes','Martes','Miercoles','Jueves','Viernes','Sabado'],NEW.dia_semana::text) AND s.hora_inicio<NEW.hora_finalizacion AND s.hora_fin>NEW.hora_inicio) THEN RAISE EXCEPTION 'Horario coincide con reserva activa'; END IF;
 IF EXISTS(SELECT 1 FROM tbl_bloqueo_temporal b WHERE b.id_espacio=NEW.id_espacio AND b.fecha BETWEEN NEW.fecha_inicio_vigencia AND NEW.fecha_fin_vigencia AND extract(isodow FROM b.fecha)=array_position(ARRAY['Lunes','Martes','Miercoles','Jueves','Viernes','Sabado'],NEW.dia_semana::text) AND b.hora_inicio<NEW.hora_finalizacion AND b.hora_fin>NEW.hora_inicio) THEN RAISE EXCEPTION 'Horario coincide con bloqueo'; END IF;
 RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION public.fn_validar_traslape_bloqueo() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_estado estado_espacio;
    v_dia tipo_dia_semana;
BEGIN
    -- 1. Bloquear la fila del espacio para sincronizar
    -- operaciones de reservas y bloqueos.
    SELECT estado
    INTO v_estado
    FROM tbl_espacios
    WHERE id_espacio = NEW.id_espacio
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'El espacio indicado no existe.';
    END IF;

    -- 2. Impedir bloqueos en mantenimiento.
    IF v_estado = 'En_mantenimiento' THEN
        RAISE EXCEPTION
            'No se puede registrar un bloqueo temporal: el espacio está en mantenimiento.';
    END IF;

    -- 3. Determinar el día de la semana.
    v_dia := CASE EXTRACT(ISODOW FROM NEW.fecha)
        WHEN 1 THEN 'Lunes'::tipo_dia_semana
        WHEN 2 THEN 'Martes'::tipo_dia_semana
        WHEN 3 THEN 'Miercoles'::tipo_dia_semana
        WHEN 4 THEN 'Jueves'::tipo_dia_semana
        WHEN 5 THEN 'Viernes'::tipo_dia_semana
        WHEN 6 THEN 'Sabado'::tipo_dia_semana
        ELSE NULL
    END;

    -- 4. Evitar coincidencias con solicitudes
    -- pendientes o reservas aprobadas.
    IF EXISTS (
        SELECT 1
        FROM tbl_solicitud_reserva r
        WHERE r.id_espacio = NEW.id_espacio
          AND r.fecha = NEW.fecha
          AND r.estado = 'APROBADA'
          AND NEW.hora_inicio < r.hora_fin
          AND NEW.hora_fin > r.hora_inicio
    ) THEN
        RAISE EXCEPTION
            'No se puede registrar el bloqueo: existe una solicitud o reserva en ese horario.';
    END IF;

    -- 5. Evitar coincidencias con otros bloqueos.
    IF EXISTS (
        SELECT 1
        FROM tbl_bloqueo_temporal b
        WHERE b.id_espacio = NEW.id_espacio
          AND b.fecha = NEW.fecha
          AND b.id_bloqueo IS DISTINCT FROM NEW.id_bloqueo
          AND NEW.hora_inicio < b.hora_fin
          AND NEW.hora_fin > b.hora_inicio
    ) THEN
        RAISE EXCEPTION
            'Ya existe otro bloqueo temporal en ese horario.';
    END IF;

    -- 6. Evitar coincidencias con horarios ordinarios.
    IF v_dia IS NOT NULL AND EXISTS (
        SELECT 1
        FROM tbl_horario_ordinario h
        WHERE h.id_espacio = NEW.id_espacio
          AND h.dia_semana = v_dia
          AND NEW.fecha BETWEEN h.fecha_inicio_vigencia
                            AND h.fecha_fin_vigencia
          AND NEW.hora_inicio < h.hora_finalizacion
          AND NEW.hora_fin > h.hora_inicio
    ) THEN
        RAISE EXCEPTION
            'No se puede registrar el bloqueo: existe un horario ordinario en ese período.';
    END IF;

    RETURN NEW;
END;
$$;
CREATE EXTENSION IF NOT EXISTS btree_gist;
DO $$ BEGIN
 IF NOT EXISTS(SELECT 1 FROM pg_constraint WHERE conname='ex_reserva_aprobada_espacio_piloto' AND conrelid='public.tbl_solicitud_reserva'::regclass) THEN
  ALTER TABLE public.tbl_solicitud_reserva ADD CONSTRAINT ex_reserva_aprobada_espacio_piloto EXCLUDE USING gist (id_espacio WITH =, tsrange(fecha+hora_inicio,fecha+hora_fin,'[)') WITH &&) WHERE (estado='APROBADA');
 END IF;
END $$;
COMMIT;
