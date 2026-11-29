-- Khronos-FMO actualizado: exportación del respaldo PostgreSQL 17.11.
-- Restaurar exclusivamente en una base vacía. Conserva datos y definiciones del respaldo.
-- Ejecutar con psql -v ON_ERROR_STOP=1. No crea ni elimina bases.

BEGIN;
SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET check_function_bodies = false;
SET row_security = off;
SET client_min_messages = warning;
SET default_tablespace = '';
SET default_table_access_method = heap;

-- ENCODING: ENCODING

SET client_encoding = 'UTF8';

-- STDSTRINGS: STDSTRINGS

SET standard_conforming_strings = 'on';

-- SEARCHPATH: SEARCHPATH

SELECT pg_catalog.set_config('search_path', '', false);

-- TYPE: espacio_categoria

CREATE TYPE public.espacio_categoria AS ENUM (
    'Aula_de_computo',
    'Laboratorio_de_Quimica',
    'Laboratorio_de_Fisica',
    'Laboratorio_de_Biologia',
    'Laboratorio_de_Medicina'
);

-- TYPE: estado_espacio

CREATE TYPE public.estado_espacio AS ENUM (
    'Disponible',
    'Reservado',
    'En_mantenimiento'
);

-- TYPE: tipo_dia_semana

CREATE TYPE public.tipo_dia_semana AS ENUM (
    'Lunes',
    'Martes',
    'Miercoles',
    'Jueves',
    'Viernes',
    'Sabado'
);

-- TYPE: tipo_estado_historial

CREATE TYPE public.tipo_estado_historial AS ENUM (
    'APROBADA',
    'RECHAZADA',
    'CANCELADA',
    'NO_ASISTIO'
);

-- TYPE: tipo_estado_solicitud

CREATE TYPE public.tipo_estado_solicitud AS ENUM (
    'PENDIENTE',
    'APROBADA',
    'RECHAZADA',
    'CANCELADA'
);

-- PROCEDURE: aprobar_rechazar_solicitud(character varying, integer, public.tipo_estado_solicitud, text)

CREATE PROCEDURE public.aprobar_rechazar_solicitud(IN p_carnet_usuario character varying, IN p_id_solicitud integer, IN p_decision public.tipo_estado_solicitud, IN p_motivo_rechazo text, OUT p_resultado text)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_id_espacio INTEGER;
    v_estado_actual tipo_estado_solicitud;
BEGIN
    SELECT id_espacio, estado
    INTO v_id_espacio, v_estado_actual
    FROM tbl_solicitud_reserva
    WHERE id_solicitud = p_id_solicitud
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'La solicitud con id % no existe.', p_id_solicitud;
    END IF;

    IF v_estado_actual <> 'PENDIENTE' THEN
        RAISE EXCEPTION
            'La solicitud % no está pendiente. Estado actual: %.',
            p_id_solicitud, v_estado_actual;
    END IF;

    PERFORM 1
    FROM tbl_espacios
    WHERE id_espacio = v_id_espacio
      AND carnet_usuario = p_carnet_usuario;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'El usuario % no es el encargado del espacio %.',
            p_carnet_usuario, v_id_espacio;
    END IF;

    IF p_decision NOT IN ('APROBADA', 'RECHAZADA') THEN
        RAISE EXCEPTION
            'La decisión debe ser APROBADA o RECHAZADA.';
    END IF;

    IF p_decision = 'RECHAZADA'
       AND (p_motivo_rechazo IS NULL
            OR LENGTH(TRIM(p_motivo_rechazo)) = 0) THEN
        RAISE EXCEPTION
            'Debe indicar el motivo del rechazo.';
    END IF;

    PERFORM fn_actualizar_estado_solicitud(
        p_id_solicitud,
        p_decision
    );

    INSERT INTO tbl_historial (
        fecha,
        fecha_hora,
        donde,
        modificacion,
        motivo,
        carnet_usuario,
        id_solicitud
    )
    VALUES (
        CURRENT_DATE,
        CURRENT_TIMESTAMP,
        'tbl_solicitud_reserva',
        p_decision::TEXT,
        NULLIF(TRIM(p_motivo_rechazo), ''),
        p_carnet_usuario,
        p_id_solicitud
    );

    p_resultado := 'SOLICITUD_' || p_decision::TEXT;
END;
$$;

-- PROCEDURE: bloquear_espacio(character varying, integer, character varying)

CREATE PROCEDURE public.bloquear_espacio(IN p_carnet_usuario character varying, IN p_id_espacio integer, IN p_motivo character varying, OUT p_resultado text)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_estado_actual estado_espacio;
BEGIN
    SELECT estado
    INTO v_estado_actual
    FROM tbl_espacios
    WHERE id_espacio = p_id_espacio
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El espacio con id % no existe.', p_id_espacio;
    END IF;

    PERFORM 1
    FROM tbl_espacios
    WHERE id_espacio = p_id_espacio
      AND carnet_usuario = p_carnet_usuario;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'El usuario % no es el encargado del espacio %.',
            p_carnet_usuario, p_id_espacio;
    END IF;

    IF v_estado_actual = 'En_mantenimiento' THEN
        RAISE EXCEPTION 'El espacio ya se encuentra en mantenimiento.';
    END IF;

    IF p_motivo IS NULL OR LENGTH(TRIM(p_motivo)) = 0 THEN
        RAISE EXCEPTION 'Debe indicar el motivo del bloqueo.';
    END IF;

    UPDATE tbl_espacios
    SET estado = 'En_mantenimiento'
    WHERE id_espacio = p_id_espacio;

    INSERT INTO tbl_historial (
        fecha,
        fecha_hora,
        donde,
        modificacion,
        motivo,
        carnet_usuario
    )
    VALUES (
        CURRENT_DATE,
        CURRENT_TIMESTAMP,
        'tbl_espacios',
        'BLOQUEO',
        p_motivo,
        p_carnet_usuario
    );

    p_resultado := 'ESPACIO_BLOQUEADO';
END;
$$;

-- PROCEDURE: cancelar_solicitud(character varying, integer)

CREATE PROCEDURE public.cancelar_solicitud(IN p_carnet_usuario character varying, IN p_id_solicitud integer, OUT p_resultado text)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_estado_actual tipo_estado_solicitud;
    v_carnet_duenio VARCHAR(15);
    v_fecha DATE;
BEGIN
    SELECT estado, carnet_usuario, fecha
    INTO v_estado_actual, v_carnet_duenio, v_fecha
    FROM tbl_solicitud_reserva
    WHERE id_solicitud = p_id_solicitud
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'La solicitud con id % no existe.', p_id_solicitud;
    END IF;

    IF v_carnet_duenio <> p_carnet_usuario THEN
        RAISE EXCEPTION
            'El usuario % no es el propietario de la solicitud %.',
            p_carnet_usuario, p_id_solicitud;
    END IF;

    IF v_estado_actual NOT IN ('PENDIENTE', 'APROBADA') THEN
        RAISE EXCEPTION
            'La solicitud % no puede cancelarse. Estado actual: %.',
            p_id_solicitud, v_estado_actual;
    END IF;

    IF v_fecha < CURRENT_DATE THEN
        RAISE EXCEPTION
            'No se puede cancelar la solicitud porque su fecha ya pasó.';
    END IF;

    PERFORM fn_actualizar_estado_solicitud(
        p_id_solicitud,
        'CANCELADA'
    );

    INSERT INTO tbl_historial (
        fecha,
        fecha_hora,
        donde,
        modificacion,
        motivo,
        carnet_usuario,
        id_solicitud
    )
    VALUES (
        CURRENT_DATE,
        CURRENT_TIMESTAMP,
        'tbl_solicitud_reserva',
        'CANCELADA',
        'Cancelación realizada por el solicitante',
        p_carnet_usuario,
        p_id_solicitud
    );

    p_resultado := 'SOLICITUD_CANCELADA';
END;
$$;

-- PROCEDURE: cargar_horario_ordinario(integer, integer, public.tipo_dia_semana, time without time zone, time without time zone, date, date)

CREATE PROCEDURE public.cargar_horario_ordinario(IN p_id_espacio integer, IN p_id_grupo integer, IN p_dia_semana public.tipo_dia_semana, IN p_hora_inicio time without time zone, IN p_hora_finalizacion time without time zone, IN p_fecha_inicio_vigencia date, IN p_fecha_fin_vigencia date, OUT p_resultado text)
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF p_hora_inicio IS NULL
       OR p_hora_finalizacion IS NULL
       OR p_hora_finalizacion <= p_hora_inicio THEN
        RAISE EXCEPTION
            'La hora de fin debe ser mayor que la hora de inicio.';
    END IF;

    IF p_fecha_inicio_vigencia IS NULL
       OR p_fecha_fin_vigencia IS NULL
       OR p_fecha_fin_vigencia < p_fecha_inicio_vigencia THEN
        RAISE EXCEPTION
            'La fecha fin debe ser mayor o igual que la fecha inicio.';
    END IF;

    PERFORM 1
    FROM tbl_espacios
    WHERE id_espacio = p_id_espacio;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El espacio con id % no existe.', p_id_espacio;
    END IF;

    PERFORM 1
    FROM tbl_grupos
    WHERE id_grupo = p_id_grupo;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El grupo con id % no existe.', p_id_grupo;
    END IF;

    INSERT INTO tbl_horario_ordinario (
        id_espacio,
        id_grupo,
        dia_semana,
        hora_inicio,
        hora_finalizacion,
        fecha_inicio_vigencia,
        fecha_fin_vigencia
    )
    VALUES (
        p_id_espacio,
        p_id_grupo,
        p_dia_semana,
        p_hora_inicio,
        p_hora_finalizacion,
        p_fecha_inicio_vigencia,
        p_fecha_fin_vigencia
    );

    p_resultado := 'HORARIO_REGISTRADO';
END;
$$;

-- FUNCTION: fn_actualizar_estado_solicitud(integer, public.tipo_estado_solicitud)

CREATE FUNCTION public.fn_actualizar_estado_solicitud(p_id_solicitud integer, p_estado public.tipo_estado_solicitud) RETURNS void
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF p_estado IS NULL THEN
        RAISE EXCEPTION 'El estado de la solicitud es obligatorio.';
    END IF;

    UPDATE tbl_solicitud_reserva
    SET estado = p_estado
    WHERE id_solicitud = p_id_solicitud;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'La solicitud indicada no existe.';
    END IF;
END;
$$;

-- FUNCTION: fn_asignar_encargado(integer, character varying)

CREATE FUNCTION public.fn_asignar_encargado(p_id_espacio integer, p_carnet_usuario character varying) RETURNS void
    LANGUAGE plpgsql
    AS $$
BEGIN
    PERFORM 1
    FROM tbl_usuarios
    WHERE carnet_usuario = p_carnet_usuario;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El usuario indicado no existe.';
    END IF;

    UPDATE tbl_espacios
    SET carnet_usuario = p_carnet_usuario
    WHERE id_espacio = p_id_espacio;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El espacio indicado no existe.';
    END IF;
END;
$$;

-- FUNCTION: fn_control_estado_khronos()

CREATE FUNCTION public.fn_control_estado_khronos() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
 IF TG_OP='INSERT' THEN
  IF NEW.estado <> 'PENDIENTE' THEN RAISE EXCEPTION 'Una solicitud nueva debe ser pendiente'; END IF;
 ELSIF NEW.estado IS DISTINCT FROM OLD.estado THEN
  IF NOT ((OLD.estado='PENDIENTE' AND NEW.estado IN ('APROBADA','RECHAZADA','CANCELADA')) OR (OLD.estado='APROBADA' AND NEW.estado='CANCELADA')) THEN RAISE EXCEPTION 'Transición no permitida'; END IF;
  IF NEW.estado='CANCELADA' AND OLD.fecha+OLD.hora_inicio <= LOCALTIMESTAMP THEN RAISE EXCEPTION 'La reserva ya comenzó'; END IF;
 END IF;
 RETURN NEW;
END $$;

-- FUNCTION: fn_historial_khronos()

CREATE FUNCTION public.fn_historial_khronos() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
 IF NEW.estado <> 'PENDIENTE' AND NEW.estado IS DISTINCT FROM OLD.estado THEN
 INSERT INTO tbl_historial_reserva(id_solicitud,carnet_usuario,id_grupo,fecha,hora_inicio,hora_fin,id_espacio,estado)
 VALUES(NEW.id_solicitud,NEW.carnet_usuario,NEW.id_grupo,NEW.fecha,NEW.hora_inicio,NEW.hora_fin,NEW.id_espacio,NEW.estado::text::tipo_estado_historial)
 ON CONFLICT(id_solicitud) DO UPDATE SET estado=EXCLUDED.estado,asistencia_solicitante=NULL,fecha_resolucion=CURRENT_TIMESTAMP;
 END IF;
 RETURN NEW;
END $$;

-- FUNCTION: fn_horario_khronos()

CREATE FUNCTION public.fn_horario_khronos() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
 IF EXISTS(SELECT 1 FROM tbl_espacios WHERE id_espacio=NEW.id_espacio AND estado='En_mantenimiento') THEN RAISE EXCEPTION 'Espacio en mantenimiento'; END IF;
 IF EXISTS(SELECT 1 FROM tbl_horario_ordinario h WHERE h.id_grupo=NEW.id_grupo AND h.id_horario IS DISTINCT FROM NEW.id_horario AND h.dia_semana=NEW.dia_semana AND h.fecha_inicio_vigencia<=NEW.fecha_fin_vigencia AND h.fecha_fin_vigencia>=NEW.fecha_inicio_vigencia AND h.hora_inicio<NEW.hora_finalizacion AND h.hora_finalizacion>NEW.hora_inicio) THEN RAISE EXCEPTION 'Grupo con horario simultáneo'; END IF;
 IF EXISTS(SELECT 1 FROM tbl_solicitud_reserva s WHERE (s.id_espacio=NEW.id_espacio OR s.id_grupo=NEW.id_grupo) AND s.estado IN ('PENDIENTE','APROBADA') AND s.fecha BETWEEN NEW.fecha_inicio_vigencia AND NEW.fecha_fin_vigencia AND extract(isodow FROM s.fecha)=array_position(ARRAY['Lunes','Martes','Miercoles','Jueves','Viernes','Sabado'],NEW.dia_semana::text) AND s.hora_inicio<NEW.hora_finalizacion AND s.hora_fin>NEW.hora_inicio) THEN RAISE EXCEPTION 'Horario coincide con reserva activa'; END IF;
 IF EXISTS(SELECT 1 FROM tbl_bloqueo_temporal b WHERE b.id_espacio=NEW.id_espacio AND b.fecha BETWEEN NEW.fecha_inicio_vigencia AND NEW.fecha_fin_vigencia AND extract(isodow FROM b.fecha)=array_position(ARRAY['Lunes','Martes','Miercoles','Jueves','Viernes','Sabado'],NEW.dia_semana::text) AND b.hora_inicio<NEW.hora_finalizacion AND b.hora_fin>NEW.hora_inicio) THEN RAISE EXCEPTION 'Horario coincide con bloqueo'; END IF;
 RETURN NEW;
END $$;

-- FUNCTION: fn_khronos_notificar_horario()

CREATE FUNCTION public.fn_khronos_notificar_horario() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE v_anterior integer; v_nuevo integer;
BEGIN
    IF TG_OP = 'UPDATE' THEN IF NEW IS NOT DISTINCT FROM OLD THEN RETURN NEW; END IF; END IF;
    IF TG_OP <> 'INSERT' THEN v_anterior := OLD.id_grupo; END IF;
    IF TG_OP <> 'DELETE' THEN v_nuevo := NEW.id_grupo; END IF;
    INSERT INTO tbl_notificacion_estudiante (id_carnet_estudiante,tipo,mensaje)
    SELECT DISTINCT eg.id_carnet_estudiante, 'CAMBIO_HORARIO',
           'Se actualizo un horario ordinario de tu grupo. Consulta tus horarios.'
    FROM tbl_estudiante_grupo eg WHERE eg.id_grupo IN (v_anterior,v_nuevo);
    RETURN NULL;
END; $$;

-- FUNCTION: fn_khronos_notificar_reserva()

CREATE FUNCTION public.fn_khronos_notificar_reserva() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.estado IS NOT DISTINCT FROM OLD.estado THEN RETURN NEW; END IF;
    INSERT INTO tbl_notificacion_estudiante (id_carnet_estudiante,id_solicitud,tipo,mensaje)
    SELECT u.carnet_estudiante_vinculado, NEW.id_solicitud, 'DECISION_SOLICITUD',
           format('La solicitud %s cambio a %s', NEW.id_solicitud, NEW.estado)
    FROM tbl_usuarios u WHERE u.carnet_usuario = NEW.carnet_usuario AND u.carnet_estudiante_vinculado IS NOT NULL;
    IF NEW.estado = 'APROBADA' OR (OLD.estado = 'APROBADA' AND NEW.estado = 'CANCELADA') THEN
        INSERT INTO tbl_notificacion_estudiante (id_carnet_estudiante,id_solicitud,tipo,mensaje)
        SELECT DISTINCT eg.id_carnet_estudiante, NEW.id_solicitud, 'CAMBIO_ACADEMICO',
               format('La reserva %s de tu grupo cambio a %s', NEW.id_solicitud, NEW.estado)
        FROM tbl_estudiante_grupo eg WHERE eg.id_grupo = NEW.id_grupo
        AND NOT EXISTS (SELECT 1 FROM tbl_usuarios u WHERE u.carnet_usuario = NEW.carnet_usuario AND u.carnet_estudiante_vinculado = eg.id_carnet_estudiante);
    END IF;
    RETURN NEW;
END; $$;

-- FUNCTION: fn_khronos_registrar_solicitud_estudiante(character varying, date, time without time zone, time without time zone, integer, integer, integer, character varying, character varying, text)

CREATE FUNCTION public.fn_khronos_registrar_solicitud_estudiante(p_carnet character varying, p_fecha date, p_hora_inicio time without time zone, p_hora_fin time without time zone, p_id_espacio integer, p_id_motivo integer, p_id_grupo integer, p_codigo_asignatura character varying, p_tipo character varying, p_justificacion text) RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE v_id integer;
BEGIN
    PERFORM pg_advisory_xact_lock(4102026);
    IF NOT EXISTS (SELECT 1 FROM tbl_usuarios WHERE carnet_usuario = p_carnet AND carnet_estudiante_vinculado IS NOT NULL) THEN
        RAISE EXCEPTION 'La cuenta no corresponde a un estudiante';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM tbl_grupos WHERE id_grupo = p_id_grupo AND codigo_asignatura = p_codigo_asignatura) THEN
        RAISE EXCEPTION 'La asignatura no corresponde al grupo';
    END IF;
    INSERT INTO tbl_solicitud_reserva(carnet_usuario,fecha,hora_inicio,hora_fin,id_espacio,id_motivo,id_grupo,estado,tipo_solicitud,justificacion)
    VALUES (p_carnet,p_fecha,p_hora_inicio,p_hora_fin,p_id_espacio,p_id_motivo,p_id_grupo,'PENDIENTE',p_tipo,p_justificacion)
    RETURNING id_solicitud INTO v_id;
    RETURN v_id;
END; $$;

-- FUNCTION: fn_khronos_validar_solicitud_estudiante()

CREATE FUNCTION public.fn_khronos_validar_solicitud_estudiante() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE v_carnet varchar;
BEGIN
    SELECT carnet_estudiante_vinculado INTO v_carnet
    FROM tbl_usuarios WHERE carnet_usuario = NEW.carnet_usuario;
    IF TG_OP = 'UPDATE' THEN
        IF NEW.carnet_usuario IS DISTINCT FROM OLD.carnet_usuario AND
           (v_carnet IS NOT NULL OR EXISTS (SELECT 1 FROM tbl_usuarios WHERE carnet_usuario = OLD.carnet_usuario AND carnet_estudiante_vinculado IS NOT NULL)) THEN
            RAISE EXCEPTION 'No se puede cambiar el solicitante de una solicitud estudiantil';
        END IF;
    END IF;
    IF v_carnet IS NULL THEN RETURN NEW; END IF;
    IF TG_OP = 'UPDATE' THEN
        IF (NEW.fecha, NEW.hora_inicio, NEW.hora_fin, NEW.id_espacio, NEW.id_grupo, NEW.id_motivo, NEW.tipo_solicitud, NEW.justificacion)
           IS DISTINCT FROM (OLD.fecha, OLD.hora_inicio, OLD.hora_fin, OLD.id_espacio, OLD.id_grupo, OLD.id_motivo, OLD.tipo_solicitud, OLD.justificacion) THEN
            IF OLD.estado <> 'PENDIENTE' OR NEW.estado <> 'PENDIENTE' OR OLD.fecha + OLD.hora_inicio <= LOCALTIMESTAMP THEN
                RAISE EXCEPTION 'Solo se pueden editar solicitudes pendientes antes de su inicio';
            END IF;
        END IF;
    END IF;
    IF NEW.estado NOT IN ('PENDIENTE','APROBADA') THEN RETURN NEW; END IF;
    IF NOT EXISTS (SELECT 1 FROM tbl_estudiante_grupo WHERE id_grupo = NEW.id_grupo AND id_carnet_estudiante = v_carnet) THEN
        RAISE EXCEPTION 'El estudiante no pertenece al grupo indicado';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM tbl_estudiantes est JOIN tbl_carrera_espacio ce USING (codigo_carrera)
                   WHERE est.id_carnet_estudiante = v_carnet AND ce.id_espacio = NEW.id_espacio) THEN
        RAISE EXCEPTION 'La carrera no tiene autorizado el espacio indicado';
    END IF;
    IF EXISTS (SELECT 1 FROM tbl_grupos g JOIN tbl_espacios e ON e.id_espacio = NEW.id_espacio
               WHERE g.id_grupo = NEW.id_grupo AND greatest(coalesce(g.cantidad_estudiantes,0),
               (SELECT count(*) FROM tbl_estudiante_grupo eg WHERE eg.id_grupo = g.id_grupo)) > e.capacidad) THEN
        RAISE EXCEPTION 'La capacidad del espacio es insuficiente para el grupo';
    END IF;
    IF NEW.tipo_solicitud IS NULL OR NULLIF(btrim(NEW.justificacion), '') IS NULL THEN
        RAISE EXCEPTION 'El tipo y la justificacion son obligatorios para estudiantes';
    END IF;
    RETURN NEW;
END; $$;

-- FUNCTION: fn_mantenimiento_khronos()

CREATE FUNCTION public.fn_mantenimiento_khronos() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
 IF NEW.estado='En_mantenimiento' AND OLD.estado IS DISTINCT FROM NEW.estado AND EXISTS(SELECT 1 FROM tbl_solicitud_reserva s WHERE s.id_espacio=NEW.id_espacio AND s.estado IN ('PENDIENTE','APROBADA') AND s.fecha+s.hora_fin > LOCALTIMESTAMP) THEN RAISE EXCEPTION 'Existen solicitudes o reservas activas futuras'; END IF;
 IF NEW.capacidad IS NULL OR NEW.capacidad<=0 THEN RAISE EXCEPTION 'Capacidad inválida'; END IF;
 IF EXISTS(SELECT 1 FROM tbl_solicitud_reserva s JOIN tbl_grupos g USING(id_grupo) WHERE s.id_espacio=NEW.id_espacio AND s.estado IN ('PENDIENTE','APROBADA') AND s.fecha+s.hora_fin>LOCALTIMESTAMP AND greatest(coalesce(g.cantidad_estudiantes,0),(SELECT count(*) FROM tbl_estudiante_grupo eg WHERE eg.id_grupo=g.id_grupo))>NEW.capacidad) THEN RAISE EXCEPTION 'La capacidad afecta reservas activas'; END IF;
 RETURN NEW;
END $$;

-- FUNCTION: fn_notificar_horario_estudiante()

CREATE FUNCTION public.fn_notificar_horario_estudiante() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_grupo INTEGER;
    v_mensaje TEXT;
BEGIN
    IF TG_OP = 'INSERT' THEN
        v_grupo := NEW.id_grupo;
        v_mensaje := 'Se ha registrado un nuevo horario para tu grupo';
    ELSIF TG_OP = 'UPDATE' THEN
        IF NEW IS NOT DISTINCT FROM OLD THEN
            RETURN NEW;
        END IF;
        v_grupo := NEW.id_grupo;
        v_mensaje := 'Se ha modificado un horario de tu grupo';
    ELSE
        v_grupo := OLD.id_grupo;
        v_mensaje := 'Se ha eliminado un horario de tu grupo';
    END IF;
    INSERT INTO tbl_notificacion_estudiante (
        id_carnet_estudiante,
        tipo,
        mensaje
    )
    SELECT DISTINCT
        id_carnet_estudiante,
        'CAMBIO_HORARIO',
        v_mensaje
    FROM tbl_estudiante_grupo
    WHERE id_grupo = v_grupo;
    -- notificar al grupo anterior si cambio la asignacion
    IF TG_OP = 'UPDATE' THEN
        IF OLD.id_grupo IS DISTINCT FROM NEW.id_grupo THEN
            INSERT INTO tbl_notificacion_estudiante (
                id_carnet_estudiante,
                tipo,
                mensaje
            )
            SELECT DISTINCT
                id_carnet_estudiante,
                'CAMBIO_HORARIO',
                'Un horario ha sido retirado de tu grupo'
            FROM tbl_estudiante_grupo
            WHERE id_grupo = OLD.id_grupo;
        END IF;
    END IF;
    RETURN NULL;
END;
$$;

-- FUNCTION: fn_notificar_reserva_grupo()

CREATE FUNCTION public.fn_notificar_reserva_grupo() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_mensaje TEXT;
    v_espacio VARCHAR(200);
    v_solicitante VARCHAR(15);
BEGIN
    IF NEW.estado IS NOT DISTINCT FROM OLD.estado THEN
        RETURN NEW;
    END IF;
    SELECT nombre_espacio
    INTO v_espacio
    FROM tbl_espacios
    WHERE id_espacio = NEW.id_espacio;
    SELECT carnet_estudiante_vinculado
    INTO v_solicitante
    FROM tbl_usuarios
    WHERE carnet_usuario = NEW.carnet_usuario;
    IF NEW.estado = 'APROBADA' THEN
        v_mensaje := 'Se ha aprobado una reserva para tu grupo';
    ELSIF NEW.estado = 'CANCELADA'
          AND OLD.estado = 'APROBADA' THEN
        v_mensaje := 'Se ha cancelado una reserva de tu grupo';
    ELSE
        RETURN NEW;
    END IF;
    v_mensaje := concat(
        v_mensaje,
        '. Espacio: ', v_espacio,
        '. Fecha: ', NEW.fecha,
        '. Horario: ', NEW.hora_inicio,
        ' - ', NEW.hora_fin
    );
    INSERT INTO tbl_notificacion_estudiante (
        id_carnet_estudiante,
        id_solicitud,
        tipo,
        mensaje
    )
    SELECT DISTINCT
        eg.id_carnet_estudiante,
        NEW.id_solicitud,
        'RESERVA_GRUPO',
        v_mensaje
    FROM tbl_estudiante_grupo eg
    WHERE eg.id_grupo = NEW.id_grupo
    AND eg.id_carnet_estudiante
        IS DISTINCT FROM v_solicitante;
    RETURN NEW;
END;
$$;

-- FUNCTION: fn_notificar_solicitud_estudiante()

CREATE FUNCTION public.fn_notificar_solicitud_estudiante() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_carnet VARCHAR(15);
    v_mensaje TEXT;
BEGIN
    IF NEW.estado IS NOT DISTINCT FROM OLD.estado THEN
        RETURN NEW;
    END IF;
    SELECT carnet_estudiante_vinculado
    INTO v_carnet
    FROM tbl_usuarios
    WHERE carnet_usuario = NEW.carnet_usuario;
    IF v_carnet IS NULL THEN
        RETURN NEW;
    END IF;
    CASE NEW.estado
        WHEN 'APROBADA' THEN
            v_mensaje := 'Tu solicitud de reserva ha sido aprobada';
        WHEN 'RECHAZADA' THEN
            v_mensaje := 'Tu solicitud de reserva ha sido rechazada';
        WHEN 'CANCELADA' THEN
            v_mensaje := 'Tu solicitud de reserva ha sido cancelada';
        ELSE
            RETURN NEW;
    END CASE;
    INSERT INTO tbl_notificacion_estudiante (
        id_carnet_estudiante,
        id_solicitud,
        tipo,
        mensaje
    )
    VALUES (
        v_carnet,
        NEW.id_solicitud,
        'SOLICITUD_' || NEW.estado::TEXT,
        v_mensaje
    );
    RETURN NEW;
END;
$$;

-- FUNCTION: fn_validar_bloqueo_reserva()

CREATE FUNCTION public.fn_validar_bloqueo_reserva() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Sincronizar las operaciones sobre el mismo espacio.
    PERFORM 1
    FROM tbl_espacios
    WHERE id_espacio = NEW.id_espacio
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'El espacio indicado no existe.';
    END IF;

    IF NEW.estado IN ('PENDIENTE', 'APROBADA')
       AND EXISTS (
            SELECT 1
            FROM tbl_bloqueo_temporal b
            WHERE b.id_espacio = NEW.id_espacio
              AND b.fecha = NEW.fecha
              AND NEW.hora_inicio < b.hora_fin
              AND NEW.hora_fin > b.hora_inicio
       ) THEN

        RAISE EXCEPTION
            'El espacio tiene un bloqueo temporal en ese horario.';
    END IF;

    RETURN NEW;
END;
$$;

-- FUNCTION: fn_validar_capacidad()

CREATE FUNCTION public.fn_validar_capacidad() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_cantidad INTEGER;
    v_capacidad INTEGER;
BEGIN
    SELECT capacidad
    INTO v_capacidad
    FROM tbl_espacios
    WHERE id_espacio = NEW.id_espacio;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El espacio indicado no existe.';
    END IF;

    IF v_capacidad IS NULL OR v_capacidad <= 0 THEN
        RAISE EXCEPTION 'El espacio no tiene una capacidad válida definida.';
    END IF;

    SELECT COUNT(*)::INTEGER
    INTO v_cantidad
    FROM tbl_estudiante_grupo
    WHERE id_grupo = NEW.id_grupo;

    IF v_cantidad > v_capacidad THEN
        RAISE EXCEPTION
            'El grupo tiene % estudiantes inscritos, pero el espacio solo tiene capacidad para %.',
            v_cantidad, v_capacidad;
    END IF;

    RETURN NEW;
END;
$$;

-- FUNCTION: fn_validar_estado_espacio()

CREATE FUNCTION public.fn_validar_estado_espacio() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_estado estado_espacio;
BEGIN
    SELECT estado
    INTO v_estado
    FROM tbl_espacios
    WHERE id_espacio = NEW.id_espacio;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El espacio indicado no existe.';
    END IF;

    IF v_estado = 'En_mantenimiento' THEN
        RAISE EXCEPTION
            'No se puede reservar un espacio en mantenimiento.';
    END IF;

    RETURN NEW;
END;
$$;

-- FUNCTION: fn_validar_fecha_reserva()

CREATE FUNCTION public.fn_validar_fecha_reserva() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.fecha < CURRENT_DATE THEN
        RAISE EXCEPTION 'No se permiten reservas en fechas pasadas.';
    END IF;

    IF EXTRACT(DOW FROM NEW.fecha) = 0 THEN
        RAISE EXCEPTION 'No se permiten reservas los domingos.';
    END IF;

    IF NEW.fecha = CURRENT_DATE
       AND NEW.hora_inicio <= LOCALTIME THEN
        RAISE EXCEPTION 'La hora de inicio ya ha pasado.';
    END IF;

    RETURN NEW;
END;
$$;

-- FUNCTION: fn_validar_horario_grupo()

CREATE FUNCTION public.fn_validar_horario_grupo() RETURNS trigger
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
      AND r.estado IN ('PENDIENTE', 'APROBADA')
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

-- FUNCTION: fn_validar_horario_ordinario()

CREATE FUNCTION public.fn_validar_horario_ordinario() RETURNS trigger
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

    IF v_dia IS NULL THEN
        RETURN NEW;
    END IF;

    SELECT COUNT(*)::INTEGER
    INTO v_conflictos
    FROM tbl_horario_ordinario h
    WHERE h.id_espacio = NEW.id_espacio
      AND h.dia_semana = v_dia
      AND NEW.fecha BETWEEN h.fecha_inicio_vigencia
                        AND h.fecha_fin_vigencia
      AND NEW.hora_inicio < h.hora_finalizacion
      AND NEW.hora_fin > h.hora_inicio;

    IF v_conflictos > 0 THEN
        RAISE EXCEPTION
            'El espacio tiene una clase programada en ese horario.';
    END IF;

    RETURN NEW;
END;
$$;

-- FUNCTION: fn_validar_perfil_usuario()

CREATE FUNCTION public.fn_validar_perfil_usuario() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_rol VARCHAR(100);
BEGIN
    SELECT rol INTO v_rol
    FROM tbl_rol
    WHERE id_rol = NEW.id_rol;
    IF v_rol = 'Estudiante' THEN
        IF NEW.id_perfil IS NOT NULL THEN
            RAISE EXCEPTION 'Los estudiantes no deben tener perfil';
        END IF;
        IF NEW.carnet_estudiante_vinculado IS NULL THEN
            RAISE EXCEPTION 'Debe vincular la cuenta con un estudiante';
        END IF;
        IF NEW.carnet_usuario <> NEW.carnet_estudiante_vinculado THEN
            RAISE EXCEPTION 'Los carnets deben coincidir';
        END IF;
    ELSE
        IF NEW.id_perfil IS NULL THEN
            RAISE EXCEPTION 'El personal universitario debe tener perfil';
        END IF;
        IF NEW.carnet_estudiante_vinculado IS NOT NULL THEN
            RAISE EXCEPTION 'El usuario no debe estar vinculado como estudiante';
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

-- FUNCTION: fn_validar_reservas()

CREATE FUNCTION public.fn_validar_reservas() RETURNS trigger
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
      AND r.estado IN ('PENDIENTE', 'APROBADA')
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

-- FUNCTION: fn_validar_solicitud_estudiante()

CREATE FUNCTION public.fn_validar_solicitud_estudiante() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_rol VARCHAR(100);
    v_carrera VARCHAR(100);
    v_carnet VARCHAR(15);
BEGIN
    SELECT r.rol, e.codigo_carrera, e.id_carnet_estudiante
    INTO v_rol, v_carrera, v_carnet
    FROM tbl_usuarios u
    JOIN tbl_rol r ON r.id_rol = u.id_rol
    LEFT JOIN tbl_estudiantes e
        ON e.id_carnet_estudiante = u.carnet_estudiante_vinculado
    WHERE u.carnet_usuario = NEW.carnet_usuario;
    -- impedir cambios de solicitante en reservas estudiantiles
    IF TG_OP = 'UPDATE' THEN
        IF NEW.carnet_usuario IS DISTINCT FROM OLD.carnet_usuario
        AND (
            v_rol = 'Estudiante'
            OR EXISTS (
                SELECT 1
                FROM tbl_usuarios u
                JOIN tbl_rol r ON r.id_rol = u.id_rol
                WHERE u.carnet_usuario = OLD.carnet_usuario
                AND r.rol = 'Estudiante'
            )
        ) THEN
            RAISE EXCEPTION 'No se puede cambiar el solicitante';
        END IF;
    END IF;
    -- conservar el funcionamiento del personal universitario
    IF v_rol IS DISTINCT FROM 'Estudiante' THEN
        RETURN NEW;
    END IF;
    -- validar las modificaciones de solicitudes
    IF TG_OP = 'UPDATE' THEN
        IF ROW(
            NEW.fecha, NEW.hora_inicio, NEW.hora_fin,
            NEW.id_espacio, NEW.id_grupo, NEW.id_motivo,
            NEW.tipo_solicitud, NEW.justificacion
        ) IS DISTINCT FROM ROW(
            OLD.fecha, OLD.hora_inicio, OLD.hora_fin,
            OLD.id_espacio, OLD.id_grupo, OLD.id_motivo,
            OLD.tipo_solicitud, OLD.justificacion
        ) THEN
            IF OLD.estado <> 'PENDIENTE'
            OR NEW.estado <> 'PENDIENTE'
            OR OLD.fecha + OLD.hora_inicio <= LOCALTIMESTAMP THEN
                RAISE EXCEPTION 'La solicitud ya no puede modificarse';
            END IF;
        END IF;
    END IF;
    -- permitir rechazos y cancelaciones
    IF NEW.estado NOT IN ('PENDIENTE', 'APROBADA') THEN
        RETURN NEW;
    END IF;
    -- permitir reservas exclusivamente a industrial
    IF v_carrera IS DISTINCT FROM 'I505502' THEN
        RAISE EXCEPTION 'Solo los estudiantes de Ingenieria Industrial pueden solicitar reservas';
    END IF;
    -- comprobar la inscripcion al grupo
    IF NOT EXISTS (
        SELECT 1
        FROM tbl_estudiante_grupo
        WHERE id_grupo = NEW.id_grupo
        AND id_carnet_estudiante = v_carnet
    ) THEN
        RAISE EXCEPTION 'El estudiante no pertenece al grupo seleccionado';
    END IF;
    -- comprobar la capacidad del espacio
    IF EXISTS (
        SELECT 1
        FROM tbl_grupos g
        JOIN tbl_espacios e
            ON e.id_espacio = NEW.id_espacio
        WHERE g.id_grupo = NEW.id_grupo
        AND GREATEST(
            COALESCE(g.cantidad_estudiantes, 0),
            (
                SELECT COUNT(*)
                FROM tbl_estudiante_grupo eg
                WHERE eg.id_grupo = g.id_grupo
            )
        ) > e.capacidad
    ) THEN
        RAISE EXCEPTION 'La capacidad del espacio es insuficiente';
    END IF;
    -- validar el tipo de solicitud
    IF NEW.tipo_solicitud IS NULL
    OR NEW.tipo_solicitud NOT IN (
        'Ordinaria', 'Extraordinaria'
    ) THEN
        RAISE EXCEPTION 'Debe indicar un tipo de solicitud valido';
    END IF;
    -- validar la justificacion
    IF NEW.justificacion IS NULL
    OR BTRIM(NEW.justificacion) = '' THEN
        RAISE EXCEPTION 'Debe justificar la solicitud';
    END IF;
    RETURN NEW;
END;
$$;

-- FUNCTION: fn_validar_traslape_bloqueo()

CREATE FUNCTION public.fn_validar_traslape_bloqueo() RETURNS trigger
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
          AND r.estado IN ('PENDIENTE', 'APROBADA')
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

-- FUNCTION: fn_validar_traslape_horario()

CREATE FUNCTION public.fn_validar_traslape_horario() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM tbl_horario_ordinario h
        WHERE h.id_espacio = NEW.id_espacio
          AND h.dia_semana = NEW.dia_semana
          AND h.fecha_inicio_vigencia <= NEW.fecha_fin_vigencia
          AND h.fecha_fin_vigencia >= NEW.fecha_inicio_vigencia
          AND NEW.hora_inicio < h.hora_finalizacion
          AND NEW.hora_finalizacion > h.hora_inicio
          AND h.id_horario IS DISTINCT FROM NEW.id_horario
    ) THEN
        RAISE EXCEPTION
            'El espacio ya tiene un horario asignado que se traslapa.';
    END IF;

    RETURN NEW;
END;
$$;

-- PROCEDURE: registrar_solicitud_estudiante(character varying, date, time without time zone, time without time zone, integer, integer, integer, character varying, text)

CREATE PROCEDURE public.registrar_solicitud_estudiante(IN p_carnet_usuario character varying, IN p_fecha date, IN p_hora_inicio time without time zone, IN p_hora_fin time without time zone, IN p_id_espacio integer, IN p_id_motivo integer, IN p_id_grupo integer, IN p_tipo_solicitud character varying, IN p_justificacion text, OUT p_resultado text)
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- comprobar que el usuario sea estudiante
    IF NOT EXISTS (
        SELECT 1
        FROM tbl_usuarios u
        JOIN tbl_rol r ON r.id_rol = u.id_rol
        WHERE u.carnet_usuario = p_carnet_usuario
        AND r.rol = 'Estudiante'
    ) THEN
        RAISE EXCEPTION 'El usuario no es estudiante';
    END IF;
    -- registrar la solicitud pendiente
    INSERT INTO tbl_solicitud_reserva (
        carnet_usuario,
        fecha,
        hora_inicio,
        hora_fin,
        id_espacio,
        id_motivo,
        id_grupo,
        tipo_solicitud,
        justificacion,
        estado
    )
    VALUES (
        p_carnet_usuario,
        p_fecha,
        p_hora_inicio,
        p_hora_fin,
        p_id_espacio,
        p_id_motivo,
        p_id_grupo,
        p_tipo_solicitud,
        p_justificacion,
        'PENDIENTE'
    );
    p_resultado := 'SOLICITUD_REGISTRADA';
END;
$$;

-- PROCEDURE: registrar_solicitud_reserva(character varying, date, time without time zone, time without time zone, integer, integer, integer)

CREATE PROCEDURE public.registrar_solicitud_reserva(IN p_carnet_usuario character varying, IN p_fecha date, IN p_hora_inicio time without time zone, IN p_hora_fin time without time zone, IN p_id_espacio integer, IN p_id_motivo integer, IN p_id_grupo integer, OUT p_resultado text)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_capacidad INTEGER;
    v_cantidad_est INTEGER;
BEGIN
    IF p_hora_inicio IS NULL OR p_hora_fin IS NULL
       OR p_hora_fin <= p_hora_inicio THEN
        RAISE EXCEPTION
            'La hora de fin debe ser mayor que la hora de inicio.';
    END IF;

    PERFORM 1
    FROM tbl_usuarios
    WHERE carnet_usuario = p_carnet_usuario;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El usuario % no existe en el sistema.',
            p_carnet_usuario;
    END IF;

    SELECT capacidad
    INTO v_capacidad
    FROM tbl_espacios
    WHERE id_espacio = p_id_espacio;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El espacio con id % no existe.', p_id_espacio;
    END IF;

    IF v_capacidad IS NULL OR v_capacidad <= 0 THEN
        RAISE EXCEPTION 'El espacio no tiene una capacidad válida definida.';
    END IF;

    PERFORM 1
    FROM tbl_grupos
    WHERE id_grupo = p_id_grupo;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El grupo con id % no existe.', p_id_grupo;
    END IF;

    SELECT COUNT(*)::INTEGER
    INTO v_cantidad_est
    FROM tbl_estudiante_grupo
    WHERE id_grupo = p_id_grupo;

    IF v_cantidad_est > v_capacidad THEN
        RAISE EXCEPTION
            'El grupo tiene % estudiantes inscritos, pero el espacio solo tiene capacidad para %.',
            v_cantidad_est, v_capacidad;
    END IF;

    INSERT INTO tbl_solicitud_reserva (
        carnet_usuario,
        fecha,
        hora_inicio,
        hora_fin,
        id_espacio,
        id_motivo,
        id_grupo,
        estado
    )
    VALUES (
        p_carnet_usuario,
        p_fecha,
        p_hora_inicio,
        p_hora_fin,
        p_id_espacio,
        p_id_motivo,
        p_id_grupo,
        'PENDIENTE'
    );

    p_resultado := 'SOLICITUD_REGISTRADA';
END;
$$;

-- PROCEDURE: registrar_solicitud_reserva(character varying, date, time without time zone, time without time zone, integer, integer, integer, character varying)

CREATE PROCEDURE public.registrar_solicitud_reserva(IN p_carnet_usuario character varying, IN p_fecha date, IN p_hora_inicio time without time zone, IN p_hora_fin time without time zone, IN p_id_espacio integer, IN p_id_motivo integer, IN p_id_grupo integer, IN p_codigo_asignatura character varying, OUT p_resultado text)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_capacidad          INTEGER;
    v_cantidad_est       INTEGER;
    v_codigo_asignatura  VARCHAR(100);
BEGIN
    -- Validar que la hora de inicio sea menor que la hora final
    IF p_hora_fin <= p_hora_inicio THEN
        RAISE EXCEPTION
            'La hora de fin (%) debe ser mayor a la de inicio (%)',
            p_hora_fin, p_hora_inicio;
    END IF;

    -- Verificar que el usuario exista
    PERFORM 1
    FROM tbl_usuarios
    WHERE carnet_usuario = p_carnet_usuario;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'El usuario % no existe en el sistema',
            p_carnet_usuario;
    END IF;

    -- Verificar el espacio y capacidad
    SELECT capacidad INTO v_capacidad
    FROM tbl_espacios
    WHERE id_espacio = p_id_espacio;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'El espacio con id % no existe',
            p_id_espacio;
    END IF;

    -- Verificar que el grupo exista y obtener su materia
    SELECT cantidad_estudiantes, codigo_asignatura
    INTO v_cantidad_est, v_codigo_asignatura
    FROM tbl_grupos
    WHERE id_grupo = p_id_grupo;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'El grupo con id % no existe',
            p_id_grupo;
    END IF;

    -- 👇 NUEVO: validar que la materia indicada coincida con la del grupo
    IF p_codigo_asignatura IS NULL
       OR LENGTH(TRIM(p_codigo_asignatura)) = 0 THEN
        RAISE EXCEPTION
            'Debe indicar el código de la asignatura.';
    END IF;

    IF p_codigo_asignatura <> v_codigo_asignatura THEN
        RAISE EXCEPTION
            'El grupo % pertenece a la materia %, no a %.',
            p_id_grupo, v_codigo_asignatura, p_codigo_asignatura;
    END IF;

    -- Verificar la capacidad del espacio
    IF v_cantidad_est > v_capacidad THEN
        RAISE EXCEPTION
            'El grupo tiene % estudiantes pero el espacio solo tiene capacidad para %',
            v_cantidad_est, v_capacidad;
    END IF;

    -- Registrar solicitud de la reserva
    INSERT INTO tbl_solicitud_reserva(
        carnet_usuario,
        fecha,
        hora_inicio,
        hora_fin,
        id_espacio,
        id_motivo,
        id_grupo,
        estado
    )
    VALUES (
        p_carnet_usuario,
        p_fecha,
        p_hora_inicio,
        p_hora_fin,
        p_id_espacio,
        p_id_motivo,
        p_id_grupo,
        'PENDIENTE'
    );

    p_resultado := 'SOLICITUD_REGISTRADA';

END;
$$;

-- TABLE: tbl_asignatura

CREATE TABLE public.tbl_asignatura (
    codigo_asignatura character varying(100) NOT NULL,
    nombre character varying(100),
    codigo_carrera character varying(100)
);

-- TABLE: tbl_bloqueo_temporal

CREATE TABLE public.tbl_bloqueo_temporal (
    id_bloqueo integer NOT NULL,
    id_espacio integer NOT NULL,
    carnet_usuario character varying(15) NOT NULL,
    fecha date NOT NULL,
    hora_inicio time without time zone NOT NULL,
    hora_fin time without time zone NOT NULL,
    motivo character varying(200) NOT NULL,
    fecha_registro timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_bloqueo_horario CHECK ((hora_fin > hora_inicio)),
    CONSTRAINT chk_bloqueo_motivo CHECK ((length(TRIM(BOTH FROM motivo)) > 0))
);

-- SEQUENCE: tbl_bloqueo_temporal_id_bloqueo_seq

CREATE SEQUENCE public.tbl_bloqueo_temporal_id_bloqueo_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY: tbl_bloqueo_temporal_id_bloqueo_seq

ALTER SEQUENCE public.tbl_bloqueo_temporal_id_bloqueo_seq OWNED BY public.tbl_bloqueo_temporal.id_bloqueo;

-- TABLE: tbl_carrera

CREATE TABLE public.tbl_carrera (
    id_carrera integer NOT NULL,
    codigo_carrera character varying(100) NOT NULL,
    nombre character varying(200)
);

-- SEQUENCE: tbl_carrera_id_carrera_seq

CREATE SEQUENCE public.tbl_carrera_id_carrera_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY: tbl_carrera_id_carrera_seq

ALTER SEQUENCE public.tbl_carrera_id_carrera_seq OWNED BY public.tbl_carrera.id_carrera;

-- TABLE: tbl_categoria

CREATE TABLE public.tbl_categoria (
    id_categoria integer NOT NULL,
    nombre character varying(150),
    descripcion character varying(300)
);

-- TABLE: tbl_categoria_espacio

CREATE TABLE public.tbl_categoria_espacio (
    id_categoria_espacio integer NOT NULL,
    id_categoria integer NOT NULL,
    id_espacio integer NOT NULL,
    categoria public.espacio_categoria NOT NULL
);

-- SEQUENCE: tbl_categoria_espacio_id_categoria_espacio_seq

CREATE SEQUENCE public.tbl_categoria_espacio_id_categoria_espacio_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY: tbl_categoria_espacio_id_categoria_espacio_seq

ALTER SEQUENCE public.tbl_categoria_espacio_id_categoria_espacio_seq OWNED BY public.tbl_categoria_espacio.id_categoria_espacio;

-- SEQUENCE: tbl_categoria_id_categoria_seq

CREATE SEQUENCE public.tbl_categoria_id_categoria_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY: tbl_categoria_id_categoria_seq

ALTER SEQUENCE public.tbl_categoria_id_categoria_seq OWNED BY public.tbl_categoria.id_categoria;

-- TABLE: tbl_disponibilidad_espacio

CREATE TABLE public.tbl_disponibilidad_espacio (
    id_disponibilidad integer NOT NULL,
    id_espacio integer NOT NULL,
    horario character varying(200),
    estado public.estado_espacio NOT NULL
);

-- SEQUENCE: tbl_disponibilidad_espacio_id_disponibilidad_seq

CREATE SEQUENCE public.tbl_disponibilidad_espacio_id_disponibilidad_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY: tbl_disponibilidad_espacio_id_disponibilidad_seq

ALTER SEQUENCE public.tbl_disponibilidad_espacio_id_disponibilidad_seq OWNED BY public.tbl_disponibilidad_espacio.id_disponibilidad;

-- TABLE: tbl_espacio_recurso

CREATE TABLE public.tbl_espacio_recurso (
    id_espacio_recurso integer NOT NULL,
    id_espacio integer NOT NULL,
    id_recurso integer NOT NULL,
    cantidad integer
);

-- SEQUENCE: tbl_espacio_recurso_id_espacio_recurso_seq

CREATE SEQUENCE public.tbl_espacio_recurso_id_espacio_recurso_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY: tbl_espacio_recurso_id_espacio_recurso_seq

ALTER SEQUENCE public.tbl_espacio_recurso_id_espacio_recurso_seq OWNED BY public.tbl_espacio_recurso.id_espacio_recurso;

-- TABLE: tbl_espacios

CREATE TABLE public.tbl_espacios (
    id_espacio integer NOT NULL,
    nombre_espacio character varying(200),
    id_ubicacion integer,
    capacidad integer,
    carnet_usuario character varying(15),
    estado public.estado_espacio
);

-- SEQUENCE: tbl_espacios_id_espacio_seq

CREATE SEQUENCE public.tbl_espacios_id_espacio_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY: tbl_espacios_id_espacio_seq

ALTER SEQUENCE public.tbl_espacios_id_espacio_seq OWNED BY public.tbl_espacios.id_espacio;

-- TABLE: tbl_estudiante_grupo

CREATE TABLE public.tbl_estudiante_grupo (
    id_estudiante_grupo integer NOT NULL,
    id_grupo integer NOT NULL,
    id_carnet_estudiante character varying(15) NOT NULL
);

-- SEQUENCE: tbl_estudiante_grupo_id_estudiante_grupo_seq

CREATE SEQUENCE public.tbl_estudiante_grupo_id_estudiante_grupo_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY: tbl_estudiante_grupo_id_estudiante_grupo_seq

ALTER SEQUENCE public.tbl_estudiante_grupo_id_estudiante_grupo_seq OWNED BY public.tbl_estudiante_grupo.id_estudiante_grupo;

-- TABLE: tbl_estudiantes

CREATE TABLE public.tbl_estudiantes (
    id_carnet_estudiante character varying(15) NOT NULL,
    nombre character varying(100) NOT NULL,
    apellido character varying(100) NOT NULL,
    correo character varying(150) NOT NULL,
    codigo_carrera character varying(100) NOT NULL
);

-- TABLE: tbl_grupos

CREATE TABLE public.tbl_grupos (
    id_grupo integer NOT NULL,
    grupo character varying(100),
    cantidad_estudiantes integer,
    codigo_asignatura character varying(100) NOT NULL,
    carnet_usuario character varying(15) NOT NULL
);

-- SEQUENCE: tbl_grupos_id_grupo_seq

CREATE SEQUENCE public.tbl_grupos_id_grupo_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY: tbl_grupos_id_grupo_seq

ALTER SEQUENCE public.tbl_grupos_id_grupo_seq OWNED BY public.tbl_grupos.id_grupo;

-- TABLE: tbl_historial

CREATE TABLE public.tbl_historial (
    id_historial integer NOT NULL,
    fecha date,
    fecha_hora timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    donde character varying(100),
    modificacion character varying(100),
    motivo character varying(200),
    carnet_usuario character varying(15),
    id_solicitud integer
);

-- SEQUENCE: tbl_historial_id_historial_seq

CREATE SEQUENCE public.tbl_historial_id_historial_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY: tbl_historial_id_historial_seq

ALTER SEQUENCE public.tbl_historial_id_historial_seq OWNED BY public.tbl_historial.id_historial;

-- TABLE: tbl_historial_reserva

CREATE TABLE public.tbl_historial_reserva (
    id_historial integer NOT NULL,
    id_solicitud integer NOT NULL,
    carnet_usuario character varying(15) NOT NULL,
    id_grupo integer NOT NULL,
    fecha date NOT NULL,
    hora_inicio time without time zone NOT NULL,
    asistencia_solicitante boolean,
    hora_fin time without time zone NOT NULL,
    id_espacio integer NOT NULL,
    fecha_resolucion timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    estado public.tipo_estado_historial NOT NULL,
    CONSTRAINT chk_estado_asistencia_historial CHECK ((((estado = 'NO_ASISTIO'::public.tipo_estado_historial) AND (asistencia_solicitante IS FALSE)) OR ((estado = 'APROBADA'::public.tipo_estado_historial) AND (asistencia_solicitante IS NOT FALSE)) OR ((estado = ANY (ARRAY['RECHAZADA'::public.tipo_estado_historial, 'CANCELADA'::public.tipo_estado_historial])) AND (asistencia_solicitante IS NULL)))),
    CONSTRAINT chk_horario_historial CHECK ((hora_fin > hora_inicio))
);

-- SEQUENCE: tbl_historial_reserva_id_historial_seq

CREATE SEQUENCE public.tbl_historial_reserva_id_historial_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY: tbl_historial_reserva_id_historial_seq

ALTER SEQUENCE public.tbl_historial_reserva_id_historial_seq OWNED BY public.tbl_historial_reserva.id_historial;

-- TABLE: tbl_horario_ordinario

CREATE TABLE public.tbl_horario_ordinario (
    id_horario integer NOT NULL,
    id_espacio integer NOT NULL,
    id_grupo integer NOT NULL,
    dia_semana public.tipo_dia_semana NOT NULL,
    hora_inicio time without time zone NOT NULL,
    hora_finalizacion time without time zone NOT NULL,
    fecha_inicio_vigencia date NOT NULL,
    fecha_fin_vigencia date NOT NULL,
    CONSTRAINT chk_horario CHECK ((hora_finalizacion > hora_inicio)),
    CONSTRAINT chk_vigencia CHECK ((fecha_fin_vigencia >= fecha_inicio_vigencia))
);

-- SEQUENCE: tbl_horario_ordinario_id_horario_seq

CREATE SEQUENCE public.tbl_horario_ordinario_id_horario_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY: tbl_horario_ordinario_id_horario_seq

ALTER SEQUENCE public.tbl_horario_ordinario_id_horario_seq OWNED BY public.tbl_horario_ordinario.id_horario;

-- TABLE: tbl_motivo

CREATE TABLE public.tbl_motivo (
    id_motivo integer NOT NULL,
    motivo character varying(150),
    id_prioridad integer NOT NULL
);

-- SEQUENCE: tbl_motivo_id_motivo_seq

CREATE SEQUENCE public.tbl_motivo_id_motivo_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY: tbl_motivo_id_motivo_seq

ALTER SEQUENCE public.tbl_motivo_id_motivo_seq OWNED BY public.tbl_motivo.id_motivo;

-- TABLE: tbl_notificacion_estudiante

CREATE TABLE public.tbl_notificacion_estudiante (
    id_notificacion bigint NOT NULL,
    id_carnet_estudiante character varying(15) NOT NULL,
    id_solicitud integer,
    tipo character varying(30) NOT NULL,
    mensaje text NOT NULL,
    fecha_creacion timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    fecha_lectura timestamp with time zone,
    CONSTRAINT tbl_notificacion_estudiante_mensaje_check CHECK ((btrim(mensaje) <> ''::text))
);

-- SEQUENCE: tbl_notificacion_estudiante_id_notificacion_seq

ALTER TABLE public.tbl_notificacion_estudiante ALTER COLUMN id_notificacion ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.tbl_notificacion_estudiante_id_notificacion_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- TABLE: tbl_perfil

CREATE TABLE public.tbl_perfil (
    id_perfil integer NOT NULL,
    nombre character varying(100) NOT NULL,
    apellido character varying(100) NOT NULL,
    correo character varying(150) NOT NULL,
    telefono character varying(8) NOT NULL
);

-- SEQUENCE: tbl_perfil_id_perfil_seq

CREATE SEQUENCE public.tbl_perfil_id_perfil_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY: tbl_perfil_id_perfil_seq

ALTER SEQUENCE public.tbl_perfil_id_perfil_seq OWNED BY public.tbl_perfil.id_perfil;

-- TABLE: tbl_prioridades

CREATE TABLE public.tbl_prioridades (
    id_prioridad integer NOT NULL,
    nombre character varying(200),
    nivel_de_prioridad character varying(200)
);

-- SEQUENCE: tbl_prioridades_id_prioridad_seq

CREATE SEQUENCE public.tbl_prioridades_id_prioridad_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY: tbl_prioridades_id_prioridad_seq

ALTER SEQUENCE public.tbl_prioridades_id_prioridad_seq OWNED BY public.tbl_prioridades.id_prioridad;

-- TABLE: tbl_recursos

CREATE TABLE public.tbl_recursos (
    id_recurso integer NOT NULL,
    nombre character varying(200),
    id_categoria integer,
    tipo_recurso character varying(200)
);

-- SEQUENCE: tbl_recursos_id_recurso_seq

CREATE SEQUENCE public.tbl_recursos_id_recurso_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY: tbl_recursos_id_recurso_seq

ALTER SEQUENCE public.tbl_recursos_id_recurso_seq OWNED BY public.tbl_recursos.id_recurso;

-- TABLE: tbl_reporte

CREATE TABLE public.tbl_reporte (
    id_reporte integer NOT NULL,
    id_espacio integer NOT NULL,
    fecha_hora timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    carnet_usuario character varying(15) NOT NULL,
    descripcion text NOT NULL,
    evidencia character varying(255),
    estado character varying(20) DEFAULT 'PENDIENTE'::character varying NOT NULL,
    fecha_resolucion timestamp with time zone,
    resolucion text,
    carnet_resolutor character varying(15),
    CONSTRAINT chk_descripcion_reporte CHECK ((length(TRIM(BOTH FROM descripcion)) > 0)),
    CONSTRAINT chk_reporte_estado_khronos CHECK (((estado)::text = ANY (ARRAY[('PENDIENTE'::character varying)::text, ('EN_PROCESO'::character varying)::text, ('RESUELTA'::character varying)::text])))
);

-- SEQUENCE: tbl_reporte_id_reporte_seq

CREATE SEQUENCE public.tbl_reporte_id_reporte_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY: tbl_reporte_id_reporte_seq

ALTER SEQUENCE public.tbl_reporte_id_reporte_seq OWNED BY public.tbl_reporte.id_reporte;

-- TABLE: tbl_rol

CREATE TABLE public.tbl_rol (
    id_rol integer NOT NULL,
    rol character varying(100) NOT NULL,
    nivel_autorizacion character varying(200)
);

-- SEQUENCE: tbl_rol_id_rol_seq

CREATE SEQUENCE public.tbl_rol_id_rol_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY: tbl_rol_id_rol_seq

ALTER SEQUENCE public.tbl_rol_id_rol_seq OWNED BY public.tbl_rol.id_rol;

-- TABLE: tbl_solicitud_reserva

CREATE TABLE public.tbl_solicitud_reserva (
    id_solicitud integer NOT NULL,
    carnet_usuario character varying(15) NOT NULL,
    fecha date NOT NULL,
    hora_inicio time without time zone NOT NULL,
    hora_fin time without time zone NOT NULL,
    id_espacio integer NOT NULL,
    id_motivo integer NOT NULL,
    fecha_solicitud timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    estado public.tipo_estado_solicitud DEFAULT 'PENDIENTE'::public.tipo_estado_solicitud NOT NULL,
    id_grupo integer NOT NULL,
    tipo_solicitud character varying(20),
    justificacion text,
    CONSTRAINT chk_horario_solicitud CHECK ((hora_fin > hora_inicio)),
    CONSTRAINT chk_tipo_solicitud CHECK (((tipo_solicitud)::text = ANY ((ARRAY['Ordinaria'::character varying, 'Extraordinaria'::character varying])::text[])))
);

-- SEQUENCE: tbl_solicitud_reserva_id_solicitud_seq

CREATE SEQUENCE public.tbl_solicitud_reserva_id_solicitud_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY: tbl_solicitud_reserva_id_solicitud_seq

ALTER SEQUENCE public.tbl_solicitud_reserva_id_solicitud_seq OWNED BY public.tbl_solicitud_reserva.id_solicitud;

-- TABLE: tbl_ubicacion

CREATE TABLE public.tbl_ubicacion (
    id_ubicacion integer NOT NULL,
    nombre character varying(200)
);

-- SEQUENCE: tbl_ubicacion_id_ubicacion_seq

CREATE SEQUENCE public.tbl_ubicacion_id_ubicacion_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY: tbl_ubicacion_id_ubicacion_seq

ALTER SEQUENCE public.tbl_ubicacion_id_ubicacion_seq OWNED BY public.tbl_ubicacion.id_ubicacion;

-- TABLE: tbl_usuarios

CREATE TABLE public.tbl_usuarios (
    carnet_usuario character varying(15) NOT NULL,
    id_perfil integer,
    "contraseña" character varying(100) NOT NULL,
    id_rol integer NOT NULL,
    carnet_estudiante_vinculado character varying(15)
);

-- VIEW: v_espacios_detalle

CREATE VIEW public.v_espacios_detalle AS
 SELECT e.id_espacio,
    e.nombre_espacio,
    e.capacidad,
    e.estado,
    ub.id_ubicacion,
    ub.nombre AS ubicacion,
    e.carnet_usuario AS carnet_responsable,
    concat_ws(' '::text, p.nombre, p.apellido) AS responsable,
    COALESCE(( SELECT string_agg(DISTINCT (ce.categoria)::text, ', '::text ORDER BY (ce.categoria)::text) AS string_agg
           FROM public.tbl_categoria_espacio ce
          WHERE (ce.id_espacio = e.id_espacio)), 'Sin categoria'::text) AS categorias
   FROM (((public.tbl_espacios e
     LEFT JOIN public.tbl_ubicacion ub ON ((ub.id_ubicacion = e.id_ubicacion)))
     LEFT JOIN public.tbl_usuarios u ON (((u.carnet_usuario)::text = (e.carnet_usuario)::text)))
     LEFT JOIN public.tbl_perfil p ON ((p.id_perfil = u.id_perfil)));

-- VIEW: v_estudiantes_por_grupo

CREATE VIEW public.v_estudiantes_por_grupo AS
 SELECT eg.id_estudiante_grupo,
    g.id_grupo,
    g.grupo,
    a.codigo_asignatura,
    a.nombre AS asignatura,
    e.id_carnet_estudiante,
    e.nombre,
    e.apellido,
    e.correo,
    e.codigo_carrera,
    c.nombre AS carrera
   FROM ((((public.tbl_estudiante_grupo eg
     JOIN public.tbl_grupos g ON ((g.id_grupo = eg.id_grupo)))
     JOIN public.tbl_asignatura a ON (((a.codigo_asignatura)::text = (g.codigo_asignatura)::text)))
     JOIN public.tbl_estudiantes e ON (((e.id_carnet_estudiante)::text = (eg.id_carnet_estudiante)::text)))
     JOIN public.tbl_carrera c ON (((c.codigo_carrera)::text = (e.codigo_carrera)::text)));

-- VIEW: v_grupos_detalle

CREATE VIEW public.v_grupos_detalle AS
 SELECT g.id_grupo,
    g.grupo,
    g.cantidad_estudiantes AS cantidad_declarada,
    (count(eg.id_estudiante_grupo))::integer AS cantidad_inscrita,
    a.codigo_asignatura,
    a.nombre AS asignatura,
    c.codigo_carrera,
    c.nombre AS carrera,
    g.carnet_usuario AS carnet_docente,
    concat_ws(' '::text, p.nombre, p.apellido) AS docente
   FROM (((((public.tbl_grupos g
     JOIN public.tbl_asignatura a ON (((a.codigo_asignatura)::text = (g.codigo_asignatura)::text)))
     LEFT JOIN public.tbl_carrera c ON (((c.codigo_carrera)::text = (a.codigo_carrera)::text)))
     LEFT JOIN public.tbl_usuarios u ON (((u.carnet_usuario)::text = (g.carnet_usuario)::text)))
     LEFT JOIN public.tbl_perfil p ON ((p.id_perfil = u.id_perfil)))
     LEFT JOIN public.tbl_estudiante_grupo eg ON ((eg.id_grupo = g.id_grupo)))
  GROUP BY g.id_grupo, g.grupo, g.cantidad_estudiantes, a.codigo_asignatura, a.nombre, c.codigo_carrera, c.nombre, g.carnet_usuario, p.nombre, p.apellido;

-- VIEW: v_historial_reservas_detalle

CREATE VIEW public.v_historial_reservas_detalle AS
 SELECT hr.id_historial,
    hr.id_solicitud,
    hr.carnet_usuario,
        CASE
            WHEN (u.carnet_estudiante_vinculado IS NOT NULL) THEN concat_ws(' '::text, est.nombre, est.apellido)
            ELSE concat_ws(' '::text, p.nombre, p.apellido)
        END AS solicitante,
    hr.id_grupo,
    g.grupo,
    a.nombre AS asignatura,
    hr.id_espacio,
    e.nombre_espacio,
    hr.fecha,
    hr.hora_inicio,
    hr.hora_fin,
    hr.fecha_resolucion,
    hr.estado AS estado_historial,
    hr.asistencia_solicitante,
    s.estado AS estado_actual_solicitud
   FROM (((((((public.tbl_historial_reserva hr
     JOIN public.tbl_solicitud_reserva s ON ((s.id_solicitud = hr.id_solicitud)))
     JOIN public.tbl_usuarios u ON (((u.carnet_usuario)::text = (hr.carnet_usuario)::text)))
     LEFT JOIN public.tbl_perfil p ON ((p.id_perfil = u.id_perfil)))
     LEFT JOIN public.tbl_estudiantes est ON (((est.id_carnet_estudiante)::text = (u.carnet_estudiante_vinculado)::text)))
     JOIN public.tbl_grupos g ON ((g.id_grupo = hr.id_grupo)))
     JOIN public.tbl_asignatura a ON (((a.codigo_asignatura)::text = (g.codigo_asignatura)::text)))
     JOIN public.tbl_espacios e ON ((e.id_espacio = hr.id_espacio)));

-- VIEW: v_recursos_por_espacio

CREATE VIEW public.v_recursos_por_espacio AS
 SELECT er.id_espacio_recurso,
    e.id_espacio,
    e.nombre_espacio,
    r.id_recurso,
    r.nombre AS recurso,
    r.tipo_recurso,
    c.id_categoria,
    c.nombre AS categoria_recurso,
    er.cantidad
   FROM (((public.tbl_espacio_recurso er
     JOIN public.tbl_espacios e ON ((e.id_espacio = er.id_espacio)))
     JOIN public.tbl_recursos r ON ((r.id_recurso = er.id_recurso)))
     LEFT JOIN public.tbl_categoria c ON ((c.id_categoria = r.id_categoria)));

-- VIEW: v_reportes_incidencias

CREATE VIEW public.v_reportes_incidencias AS
 SELECT rp.id_reporte,
    rp.id_espacio,
    e.nombre_espacio,
    rp.fecha_hora,
    rp.carnet_usuario,
    concat_ws(' '::text, p.nombre, p.apellido) AS reportado_por,
    rp.descripcion,
    rp.evidencia
   FROM (((public.tbl_reporte rp
     JOIN public.tbl_espacios e ON ((e.id_espacio = rp.id_espacio)))
     JOIN public.tbl_usuarios u ON (((u.carnet_usuario)::text = (rp.carnet_usuario)::text)))
     JOIN public.tbl_perfil p ON ((p.id_perfil = u.id_perfil)));

-- VIEW: v_solicitudes_detalle

CREATE VIEW public.v_solicitudes_detalle AS
 SELECT s.id_solicitud,
    s.carnet_usuario,
        CASE
            WHEN (u.carnet_estudiante_vinculado IS NOT NULL) THEN concat_ws(' '::text, est.nombre, est.apellido)
            ELSE concat_ws(' '::text, p.nombre, p.apellido)
        END AS solicitante,
    s.fecha_solicitud,
    s.fecha,
    s.hora_inicio,
    s.hora_fin,
    (s.hora_fin - s.hora_inicio) AS duracion,
    s.estado,
    s.id_espacio,
    e.nombre_espacio,
    e.capacidad,
    s.id_grupo,
    g.grupo,
    a.codigo_asignatura,
    a.nombre AS asignatura,
    s.id_motivo,
    m.motivo,
    pr.nombre AS prioridad,
    pr.nivel_de_prioridad
   FROM ((((((((public.tbl_solicitud_reserva s
     JOIN public.tbl_usuarios u ON (((u.carnet_usuario)::text = (s.carnet_usuario)::text)))
     LEFT JOIN public.tbl_perfil p ON ((p.id_perfil = u.id_perfil)))
     LEFT JOIN public.tbl_estudiantes est ON (((est.id_carnet_estudiante)::text = (u.carnet_estudiante_vinculado)::text)))
     JOIN public.tbl_espacios e ON ((e.id_espacio = s.id_espacio)))
     JOIN public.tbl_grupos g ON ((g.id_grupo = s.id_grupo)))
     JOIN public.tbl_asignatura a ON (((a.codigo_asignatura)::text = (g.codigo_asignatura)::text)))
     JOIN public.tbl_motivo m ON ((m.id_motivo = s.id_motivo)))
     JOIN public.tbl_prioridades pr ON ((pr.id_prioridad = m.id_prioridad)));

-- VIEW: v_reservas_aprobadas

CREATE VIEW public.v_reservas_aprobadas AS
 SELECT id_solicitud,
    carnet_usuario,
    solicitante,
    fecha_solicitud,
    fecha,
    hora_inicio,
    hora_fin,
    duracion,
    estado,
    id_espacio,
    nombre_espacio,
    capacidad,
    id_grupo,
    grupo,
    codigo_asignatura,
    asignatura,
    id_motivo,
    motivo,
    prioridad,
    nivel_de_prioridad
   FROM public.v_solicitudes_detalle
  WHERE (estado = 'APROBADA'::public.tipo_estado_solicitud);

-- VIEW: v_reservas_rechazadas

CREATE VIEW public.v_reservas_rechazadas AS
 SELECT id_solicitud,
    carnet_usuario,
    solicitante,
    fecha_solicitud,
    fecha,
    hora_inicio,
    hora_fin,
    duracion,
    estado,
    id_espacio,
    nombre_espacio,
    capacidad,
    id_grupo,
    grupo,
    codigo_asignatura,
    asignatura,
    id_motivo,
    motivo,
    prioridad,
    nivel_de_prioridad
   FROM public.v_solicitudes_detalle
  WHERE (estado = 'RECHAZADA'::public.tipo_estado_solicitud);

-- VIEW: v_solicitudes_pendientes

CREATE VIEW public.v_solicitudes_pendientes AS
 SELECT id_solicitud,
    carnet_usuario,
    solicitante,
    fecha_solicitud,
    fecha,
    hora_inicio,
    hora_fin,
    duracion,
    estado,
    id_espacio,
    nombre_espacio,
    capacidad,
    id_grupo,
    grupo,
    codigo_asignatura,
    asignatura,
    id_motivo,
    motivo,
    prioridad,
    nivel_de_prioridad,
    ((EXISTS ( SELECT 1
           FROM public.tbl_solicitud_reserva r
          WHERE ((r.id_espacio = d.id_espacio) AND (r.id_solicitud <> d.id_solicitud) AND (r.estado = 'APROBADA'::public.tipo_estado_solicitud) AND (r.fecha = d.fecha) AND (d.hora_inicio < r.hora_fin) AND (d.hora_fin > r.hora_inicio)))) OR (EXISTS ( SELECT 1
           FROM public.tbl_horario_ordinario h
          WHERE ((h.id_espacio = d.id_espacio) AND ((d.fecha >= h.fecha_inicio_vigencia) AND (d.fecha <= h.fecha_fin_vigencia)) AND ((EXTRACT(isodow FROM d.fecha))::integer =
                CASE (h.dia_semana)::text
                    WHEN 'Lunes'::text THEN 1
                    WHEN 'Martes'::text THEN 2
                    WHEN 'Miercoles'::text THEN 3
                    WHEN 'Jueves'::text THEN 4
                    WHEN 'Viernes'::text THEN 5
                    WHEN 'Sabado'::text THEN 6
                    ELSE NULL::integer
                END) AND (d.hora_inicio < h.hora_finalizacion) AND (d.hora_fin > h.hora_inicio))))) AS tiene_conflicto
   FROM public.v_solicitudes_detalle d
  WHERE (estado = 'PENDIENTE'::public.tipo_estado_solicitud);

-- VIEW: v_uso_por_solicitante

CREATE VIEW public.v_uso_por_solicitante AS
 SELECT u.carnet_usuario,
        CASE
            WHEN (u.carnet_estudiante_vinculado IS NOT NULL) THEN concat_ws(' '::text, est.nombre, est.apellido)
            ELSE concat_ws(' '::text, p.nombre, p.apellido)
        END AS solicitante,
    r.rol,
    count(s.id_solicitud) AS total_solicitudes,
    count(s.id_solicitud) FILTER (WHERE (s.estado = 'APROBADA'::public.tipo_estado_solicitud)) AS aprobadas,
    count(s.id_solicitud) FILTER (WHERE (s.estado = 'PENDIENTE'::public.tipo_estado_solicitud)) AS pendientes,
    count(s.id_solicitud) FILTER (WHERE (s.estado = 'RECHAZADA'::public.tipo_estado_solicitud)) AS rechazadas,
    count(s.id_solicitud) FILTER (WHERE (s.estado = 'CANCELADA'::public.tipo_estado_solicitud)) AS canceladas,
    (COALESCE(sum((EXTRACT(epoch FROM (s.hora_fin - s.hora_inicio)) / 3600.0)) FILTER (WHERE (s.estado = 'APROBADA'::public.tipo_estado_solicitud)), (0)::numeric))::numeric(12,2) AS horas_aprobadas
   FROM ((((public.tbl_usuarios u
     LEFT JOIN public.tbl_perfil p ON ((p.id_perfil = u.id_perfil)))
     LEFT JOIN public.tbl_estudiantes est ON (((est.id_carnet_estudiante)::text = (u.carnet_estudiante_vinculado)::text)))
     JOIN public.tbl_rol r ON ((r.id_rol = u.id_rol)))
     LEFT JOIN public.tbl_solicitud_reserva s ON (((s.carnet_usuario)::text = (u.carnet_usuario)::text)))
  GROUP BY u.carnet_usuario, u.carnet_estudiante_vinculado, p.nombre, p.apellido, est.nombre, est.apellido, r.rol;

-- DEFAULT: tbl_bloqueo_temporal id_bloqueo

ALTER TABLE ONLY public.tbl_bloqueo_temporal ALTER COLUMN id_bloqueo SET DEFAULT nextval('public.tbl_bloqueo_temporal_id_bloqueo_seq'::regclass);

-- DEFAULT: tbl_carrera id_carrera

ALTER TABLE ONLY public.tbl_carrera ALTER COLUMN id_carrera SET DEFAULT nextval('public.tbl_carrera_id_carrera_seq'::regclass);

-- DEFAULT: tbl_categoria id_categoria

ALTER TABLE ONLY public.tbl_categoria ALTER COLUMN id_categoria SET DEFAULT nextval('public.tbl_categoria_id_categoria_seq'::regclass);

-- DEFAULT: tbl_categoria_espacio id_categoria_espacio

ALTER TABLE ONLY public.tbl_categoria_espacio ALTER COLUMN id_categoria_espacio SET DEFAULT nextval('public.tbl_categoria_espacio_id_categoria_espacio_seq'::regclass);

-- DEFAULT: tbl_disponibilidad_espacio id_disponibilidad

ALTER TABLE ONLY public.tbl_disponibilidad_espacio ALTER COLUMN id_disponibilidad SET DEFAULT nextval('public.tbl_disponibilidad_espacio_id_disponibilidad_seq'::regclass);

-- DEFAULT: tbl_espacio_recurso id_espacio_recurso

ALTER TABLE ONLY public.tbl_espacio_recurso ALTER COLUMN id_espacio_recurso SET DEFAULT nextval('public.tbl_espacio_recurso_id_espacio_recurso_seq'::regclass);

-- DEFAULT: tbl_espacios id_espacio

ALTER TABLE ONLY public.tbl_espacios ALTER COLUMN id_espacio SET DEFAULT nextval('public.tbl_espacios_id_espacio_seq'::regclass);

-- DEFAULT: tbl_estudiante_grupo id_estudiante_grupo

ALTER TABLE ONLY public.tbl_estudiante_grupo ALTER COLUMN id_estudiante_grupo SET DEFAULT nextval('public.tbl_estudiante_grupo_id_estudiante_grupo_seq'::regclass);

-- DEFAULT: tbl_grupos id_grupo

ALTER TABLE ONLY public.tbl_grupos ALTER COLUMN id_grupo SET DEFAULT nextval('public.tbl_grupos_id_grupo_seq'::regclass);

-- DEFAULT: tbl_historial id_historial

ALTER TABLE ONLY public.tbl_historial ALTER COLUMN id_historial SET DEFAULT nextval('public.tbl_historial_id_historial_seq'::regclass);

-- DEFAULT: tbl_historial_reserva id_historial

ALTER TABLE ONLY public.tbl_historial_reserva ALTER COLUMN id_historial SET DEFAULT nextval('public.tbl_historial_reserva_id_historial_seq'::regclass);

-- DEFAULT: tbl_horario_ordinario id_horario

ALTER TABLE ONLY public.tbl_horario_ordinario ALTER COLUMN id_horario SET DEFAULT nextval('public.tbl_horario_ordinario_id_horario_seq'::regclass);

-- DEFAULT: tbl_motivo id_motivo

ALTER TABLE ONLY public.tbl_motivo ALTER COLUMN id_motivo SET DEFAULT nextval('public.tbl_motivo_id_motivo_seq'::regclass);

-- DEFAULT: tbl_perfil id_perfil

ALTER TABLE ONLY public.tbl_perfil ALTER COLUMN id_perfil SET DEFAULT nextval('public.tbl_perfil_id_perfil_seq'::regclass);

-- DEFAULT: tbl_prioridades id_prioridad

ALTER TABLE ONLY public.tbl_prioridades ALTER COLUMN id_prioridad SET DEFAULT nextval('public.tbl_prioridades_id_prioridad_seq'::regclass);

-- DEFAULT: tbl_recursos id_recurso

ALTER TABLE ONLY public.tbl_recursos ALTER COLUMN id_recurso SET DEFAULT nextval('public.tbl_recursos_id_recurso_seq'::regclass);

-- DEFAULT: tbl_reporte id_reporte

ALTER TABLE ONLY public.tbl_reporte ALTER COLUMN id_reporte SET DEFAULT nextval('public.tbl_reporte_id_reporte_seq'::regclass);

-- DEFAULT: tbl_rol id_rol

ALTER TABLE ONLY public.tbl_rol ALTER COLUMN id_rol SET DEFAULT nextval('public.tbl_rol_id_rol_seq'::regclass);

-- DEFAULT: tbl_solicitud_reserva id_solicitud

ALTER TABLE ONLY public.tbl_solicitud_reserva ALTER COLUMN id_solicitud SET DEFAULT nextval('public.tbl_solicitud_reserva_id_solicitud_seq'::regclass);

-- DEFAULT: tbl_ubicacion id_ubicacion

ALTER TABLE ONLY public.tbl_ubicacion ALTER COLUMN id_ubicacion SET DEFAULT nextval('public.tbl_ubicacion_id_ubicacion_seq'::regclass);

-- TABLE DATA: tbl_asignatura

COPY public.tbl_asignatura (codigo_asignatura, nombre, codigo_carrera) FROM stdin;
FPC115	Fundamentos de Programación	I00515
ISS115	Ingeniería de Sistemas y Sociedad	I00515
ESD115	Estructura de Datos I	I00515
POO115	Programación Orientada a Objetos	I00515
TSI115	Teoría de Sistemas	I00515
APE115	Aplicaciones de Escritorio	I00515
BAD115	Base de Datos I	I00515
ESD215	Estructuras de Datos II	I00515
SCO115	Sistemas Contables	I00515
BAD215	Base de Datos II	I00515
INR115	Ingeniería de Requerimientos	I00515
PPI115	Programación para Internet	I00515
IND001	Asignatura Industrial de prueba	I505502
\.



-- TABLE DATA: tbl_bloqueo_temporal

COPY public.tbl_bloqueo_temporal (id_bloqueo, id_espacio, carnet_usuario, fecha, hora_inicio, hora_fin, motivo, fecha_registro) FROM stdin;
\.



-- TABLE DATA: tbl_carrera

COPY public.tbl_carrera (id_carrera, codigo_carrera, nombre) FROM stdin;
1	I00515	Ingeniería de Sistemas Informáticos
2	I505502	Ingeniería Industrial
\.



-- TABLE DATA: tbl_categoria

COPY public.tbl_categoria (id_categoria, nombre, descripcion) FROM stdin;
1	Equipo informatico	Equipos tecnologicos utilizados en las actividades academicas
2	Mobiliario	Muebles utilizados dentro de los espacios academicos
3	Equipo de laboratorio	Instrumentos y equipos para practicas de laboratorio
\.



-- TABLE DATA: tbl_categoria_espacio

COPY public.tbl_categoria_espacio (id_categoria_espacio, id_categoria, id_espacio, categoria) FROM stdin;
1	1	1	Aula_de_computo
2	3	2	Laboratorio_de_Fisica
\.



-- TABLE DATA: tbl_disponibilidad_espacio

COPY public.tbl_disponibilidad_espacio (id_disponibilidad, id_espacio, horario, estado) FROM stdin;
1	1	Lunes a viernes, 07:00 - 18:00	Disponible
2	2	Lunes a viernes, 07:00 - 18:00	Disponible
\.



-- TABLE DATA: tbl_espacio_recurso

COPY public.tbl_espacio_recurso (id_espacio_recurso, id_espacio, id_recurso, cantidad) FROM stdin;
1	1	1	15
2	1	2	1
3	2	3	8
4	2	4	5
\.



-- TABLE DATA: tbl_espacios

COPY public.tbl_espacios (id_espacio, nombre_espacio, id_ubicacion, capacidad, carnet_usuario, estado) FROM stdin;
1	Aula de prueba 1	1	30	ENC001	Disponible
2	Laboratorio de prueba 1	2	20	ENC001	Disponible
\.



-- TABLE DATA: tbl_estudiante_grupo

COPY public.tbl_estudiante_grupo (id_estudiante_grupo, id_grupo, id_carnet_estudiante) FROM stdin;
1	1	AF25009
2	1	AR24061
3	1	AG25023
4	1	aa18065
5	1	BA24004
6	1	BA25019
7	1	ca23055
8	1	CB25026
9	1	CG25010
10	1	CE25002
11	1	CC25001
12	1	cc23050
13	2	DZ24001
14	2	ER25002
15	2	GR24017
16	2	GM25010
17	2	LM24030
18	2	LA24010
19	2	lb23008
20	2	MC24012
21	2	MV24041
22	2	NH25002
23	2	OI25002
24	2	PO24009
25	2	rr23028
26	2	RC25011
27	3	RA24045
28	3	RC24011
29	3	RH24037
30	3	RP25017
31	3	RR25019
32	3	ss24024
33	3	VC25011
34	3	AR24027
35	3	br24016
36	3	CR24023
37	3	gg23095
38	3	RG25010
39	3	SN25002
40	3	uv25002
41	3	vb23016
42	3	mh23005
43	4	AF25009
44	4	AR24061
45	4	AG25023
46	4	aa18065
47	4	BA24004
48	4	BA25019
49	4	ca23055
50	4	CB25026
51	4	CG25010
52	4	CE25002
53	5	CC25001
54	5	cc23050
55	5	DZ24001
56	5	ER25002
57	5	GR24017
58	5	GM25010
59	5	LM24030
60	5	LA24010
61	5	lb23008
62	5	MC24012
63	5	MV24041
64	5	NH25002
65	5	OI25002
66	5	PO24009
67	5	rr23028
68	6	RC25011
69	6	RA24045
70	6	RC24011
71	6	RH24037
72	6	RP25017
73	6	RR25019
74	6	ss24024
75	6	VC25011
76	6	AR24027
77	6	br24016
78	6	CR24023
79	6	gg23095
80	6	RG25010
81	6	SN25002
82	6	uv25002
83	6	vb23016
84	6	mh23005
85	7	AF25009
86	7	AR24061
87	7	AG25023
88	7	aa18065
89	7	BA24004
90	7	BA25019
91	7	ca23055
92	7	CB25026
93	7	CG25010
94	7	CE25002
95	7	CC25001
96	7	cc23050
97	7	DZ24001
98	8	ER25002
99	8	GR24017
100	8	GM25010
101	8	LM24030
102	8	LA24010
103	8	lb23008
104	8	MC24012
105	8	MV24041
106	8	NH25002
107	8	OI25002
108	8	PO24009
109	8	rr23028
110	8	RC25011
111	9	RA24045
112	9	RC24011
113	9	RH24037
114	9	RP25017
115	9	RR25019
116	9	ss24024
117	9	VC25011
118	9	AR24027
119	9	br24016
120	9	CR24023
121	9	gg23095
122	9	RG25010
123	9	SN25002
124	9	uv25002
125	9	vb23016
126	9	mh23005
127	1	PR26001
128	10	PR26002
\.



-- TABLE DATA: tbl_estudiantes

COPY public.tbl_estudiantes (id_carnet_estudiante, nombre, apellido, correo, codigo_carrera) FROM stdin;
AF25009	Luis Enrique	Aguilera Fuentes	AF25009@ues.edu.sv	I00515
AR24061	Douglas Orlando	Aguillón Rosa	AR24061@ues.edu.sv	I00515
AG25023	Benjamin Exequiel	Alemán Gómez	AG25023@ues.edu.sv	I00515
aa18065	Fátima Cristina	Avilés Ayala	aa18065@ues.edu.sv	I00515
BA24004	Karen Marjorie	Beltrami Amaya	BA24004@ues.edu.sv	I00515
BA25019	Daniel Alexander	Benítez Álvarez	BA25019@ues.edu.sv	I00515
ca23055	Francisco Adonay	Cabrera Álvarez	ca23055@ues.edu.sv	I00515
CB25026	Karina Elizabeth	Cardona Benítez	CB25026@ues.edu.sv	I00515
CG25010	Digna Elizabeth	Castro Gómez	CG25010@ues.edu.sv	I00515
CE25002	Alexandra Amparo	Chicas Esquivel	CE25002@ues.edu.sv	I00515
CC25001	Manfredy Daniel	Coreas Castillo	CC25001@ues.edu.sv	I00515
cc23050	Haydee Alexandra	Cruz Cruz	cc23050@ues.edu.sv	I00515
DZ24001	Oscar Jose	Del Cid Zavala	DZ24001@ues.edu.sv	I00515
ER25002	Ana Sofia	Escobar Ruiz	ER25002@ues.edu.sv	I00515
GR24017	Katherin Vanessa	Gonzalez Ramirez	GR24017@ues.edu.sv	I00515
GM25010	Lisbeth Berenice	Guerrero Moya	GM25010@ues.edu.sv	I00515
LM24030	Carlos Elias	Linares Melgar	LM24030@ues.edu.sv	I00515
LA24010	Engelbert Alighieri	Lobos Alfaro	LA24010@ues.edu.sv	I00515
lb23008	Oscar Rene	Lovo Bautista	lb23008@ues.edu.sv	I00515
MC24012	Carlos Mario	Martinez Carbajal	MC24012@ues.edu.sv	I00515
MV24041	Brandon Daniel	Medrano Velasquez	MV24041@ues.edu.sv	I00515
NH25002	Laura Cecilia	Navarro Hernández	NH25002@ues.edu.sv	I00515
OI25002	Jefferson Asael	Osorio Iglesias	OI25002@ues.edu.sv	I00515
PO24009	Francisco Emanuel	Pérez Ordoñez	PO24009@ues.edu.sv	I00515
rr23028	Jaqueline Lisseth	Ramírez Ramos	rr23028@ues.edu.sv	I00515
RC25011	Brian Wilfredo	Ramos Cruz	RC25011@ues.edu.sv	I00515
RA24045	Edwin Samuel	Rodríguez Argueta	RA24045@ues.edu.sv	I00515
RC24011	Hernán Isaí	Romero Chávez	RC24011@ues.edu.sv	I00515
RH24037	Ángel Richard	Romero Hernández	RH24037@ues.edu.sv	I00515
RP25017	Jonathan Alexander	Romero Palacios	RP25017@ues.edu.sv	I00515
RR25019	Moises Antonio	Rosales Ramos	RR25019@ues.edu.sv	I00515
ss24024	Benjamin Daniel	Sánchez Sorto	ss24024@ues.edu.sv	I00515
VC25011	Elvis Jeremías	Viera Chavarría	VC25011@ues.edu.sv	I00515
AR24027	Lenny Rutilio	Alvarado Rivas	AR24027@ues.edu.sv	I00515
br24016	Diego José	Beltrán Rodríguez	br24016@ues.edu.sv	I00515
CR24023	Roberto Alexander	Calderón Reyes	CR24023@ues.edu.sv	I00515
gg23095	Cesar Orlando	Gomez Guevara	gg23095@ues.edu.sv	I00515
RG25010	Amilcar Josué	Rivas Gómez	RG25010@ues.edu.sv	I00515
SN25002	Steven Leonel	Serrano Nolasco	SN25002@ues.edu.sv	I00515
uv25002	Antonio Isaac	Umanzor Vilorio	uv25002@ues.edu.sv	I00515
vb23016	Juan Natanael	Velázquez Bonilla	vb23016@ues.edu.sv	I00515
mh23005	Josue Stanly	Martinez Hernandez	mh23005@ues.edu.sv	I00515
PR26001	Carlos	Martinez	pr26001@example.com	I00515
PR26002	Maria	Hernandez	pr26002@example.com	I505502
\.



-- TABLE DATA: tbl_grupos

COPY public.tbl_grupos (id_grupo, grupo, cantidad_estudiantes, codigo_asignatura, carnet_usuario) FROM stdin;
1	01	12	FPC115	DOC001
2	02	14	FPC115	DOC001
3	03	16	FPC115	DOC001
4	01	10	ISS115	DOC001
5	02	15	ISS115	DOC001
6	03	17	ISS115	DOC001
7	01	13	ESD115	DOC001
8	02	13	ESD115	DOC001
9	03	16	ESD115	DOC001
10	01	1	IND001	DOC002
\.



-- TABLE DATA: tbl_historial

COPY public.tbl_historial (id_historial, fecha, fecha_hora, donde, modificacion, motivo, carnet_usuario, id_solicitud) FROM stdin;
\.



-- TABLE DATA: tbl_historial_reserva

COPY public.tbl_historial_reserva (id_historial, id_solicitud, carnet_usuario, id_grupo, fecha, hora_inicio, asistencia_solicitante, hora_fin, id_espacio, fecha_resolucion, estado) FROM stdin;
\.



-- TABLE DATA: tbl_horario_ordinario

COPY public.tbl_horario_ordinario (id_horario, id_espacio, id_grupo, dia_semana, hora_inicio, hora_finalizacion, fecha_inicio_vigencia, fecha_fin_vigencia) FROM stdin;
1	1	1	Miercoles	08:00:00	10:00:00	2026-11-30	2027-06-30
\.



-- TABLE DATA: tbl_motivo

COPY public.tbl_motivo (id_motivo, motivo, id_prioridad) FROM stdin;
1	Practica academica	1
2	Clase teorica	1
3	Actividad administrativa	2
4	Proyecto de investigacion	3
5	Actividad personal autorizada	4
\.



-- TABLE DATA: tbl_notificacion_estudiante

COPY public.tbl_notificacion_estudiante (id_notificacion, id_carnet_estudiante, id_solicitud, tipo, mensaje, fecha_creacion, fecha_lectura) FROM stdin;
\.



-- TABLE DATA: tbl_perfil

COPY public.tbl_perfil (id_perfil, nombre, apellido, correo, telefono) FROM stdin;
1	Carlos	Martínez	carlos.martinez@ues.edu.sv	70000001
2	Ana	López	ana.lopez@ues.edu.sv	70000002
3	María	Hernández	maria.hernandez@ues.edu.sv	70000003
\.



-- TABLE DATA: tbl_prioridades

COPY public.tbl_prioridades (id_prioridad, nombre, nivel_de_prioridad) FROM stdin;
1	Academica	Alta
2	Administrativa	Media
3	Investigacion	Alta
4	Personal	Baja
\.



-- TABLE DATA: tbl_recursos

COPY public.tbl_recursos (id_recurso, nombre, id_categoria, tipo_recurso) FROM stdin;
1	Computadora de prueba	1	Equipo informatico
2	Proyector de prueba	1	Equipo audiovisual
3	Mesa de laboratorio	2	Mobiliario
4	Microscopio de prueba	3	Equipo de laboratorio
\.



-- TABLE DATA: tbl_reporte

COPY public.tbl_reporte (id_reporte, id_espacio, fecha_hora, carnet_usuario, descripcion, evidencia, estado, fecha_resolucion, resolucion, carnet_resolutor) FROM stdin;
\.



-- TABLE DATA: tbl_rol

COPY public.tbl_rol (id_rol, rol, nivel_autorizacion) FROM stdin;
1	Docente	Puede solicitar reservas
2	Encargado	Puede administrar espacios y solicitudes
3	Administrador	Acceso completo al sistema
4	Estudiante	Puede consultar espacios y solicitar reservas segun su carrera
\.



-- TABLE DATA: tbl_solicitud_reserva

COPY public.tbl_solicitud_reserva (id_solicitud, carnet_usuario, fecha, hora_inicio, hora_fin, id_espacio, id_motivo, fecha_solicitud, estado, id_grupo, tipo_solicitud, justificacion) FROM stdin;
\.



-- TABLE DATA: tbl_ubicacion

COPY public.tbl_ubicacion (id_ubicacion, nombre) FROM stdin;
1	Centros de cómputo
2	Laboratorios de química
3	Laboratorios de física
4	Laboratorios de ingeniería industrial
\.



-- TABLE DATA: tbl_usuarios

COPY public.tbl_usuarios (carnet_usuario, id_perfil, "contraseña", id_rol, carnet_estudiante_vinculado) FROM stdin;
DOC001	1	hash_demo_docente	1	\N
ENC001	2	hash_demo_encargado	2	\N
ADM004	3	AQAAAAIAAYagAAAAENmYA9E2dZWFTvcXAlGBCFa0IgRt5PIhZoxI5MIA5l4k/RzjIhZKpydo9H3XtD0yVA==	3	\N
DOC002	1	AQAAAAIAAYagAAAAEGdUh8y0dRu6PEJEy9R3q4zHh+x6/YheF4CcMKwrBJEfP3w59DenEcSvAAf25Cp+QQ==	1	\N
PR26001	\N	!PENDIENTE_DE_CONFIGURAR!	4	PR26001
PR26002	\N	!PENDIENTE_DE_CONFIGURAR!	4	PR26002
\.



-- SEQUENCE SET: tbl_bloqueo_temporal_id_bloqueo_seq

SELECT pg_catalog.setval('public.tbl_bloqueo_temporal_id_bloqueo_seq', 1, false);

-- SEQUENCE SET: tbl_carrera_id_carrera_seq

SELECT pg_catalog.setval('public.tbl_carrera_id_carrera_seq', 2, true);

-- SEQUENCE SET: tbl_categoria_espacio_id_categoria_espacio_seq

SELECT pg_catalog.setval('public.tbl_categoria_espacio_id_categoria_espacio_seq', 3, true);

-- SEQUENCE SET: tbl_categoria_id_categoria_seq

SELECT pg_catalog.setval('public.tbl_categoria_id_categoria_seq', 3, true);

-- SEQUENCE SET: tbl_disponibilidad_espacio_id_disponibilidad_seq

SELECT pg_catalog.setval('public.tbl_disponibilidad_espacio_id_disponibilidad_seq', 2, true);

-- SEQUENCE SET: tbl_espacio_recurso_id_espacio_recurso_seq

SELECT pg_catalog.setval('public.tbl_espacio_recurso_id_espacio_recurso_seq', 4, true);

-- SEQUENCE SET: tbl_espacios_id_espacio_seq

SELECT pg_catalog.setval('public.tbl_espacios_id_espacio_seq', 2, true);

-- SEQUENCE SET: tbl_estudiante_grupo_id_estudiante_grupo_seq

SELECT pg_catalog.setval('public.tbl_estudiante_grupo_id_estudiante_grupo_seq', 128, true);

-- SEQUENCE SET: tbl_grupos_id_grupo_seq

SELECT pg_catalog.setval('public.tbl_grupos_id_grupo_seq', 10, true);

-- SEQUENCE SET: tbl_historial_id_historial_seq

SELECT pg_catalog.setval('public.tbl_historial_id_historial_seq', 1, false);

-- SEQUENCE SET: tbl_historial_reserva_id_historial_seq

SELECT pg_catalog.setval('public.tbl_historial_reserva_id_historial_seq', 4, true);

-- SEQUENCE SET: tbl_horario_ordinario_id_horario_seq

SELECT pg_catalog.setval('public.tbl_horario_ordinario_id_horario_seq', 3, true);

-- SEQUENCE SET: tbl_motivo_id_motivo_seq

SELECT pg_catalog.setval('public.tbl_motivo_id_motivo_seq', 5, true);

-- SEQUENCE SET: tbl_notificacion_estudiante_id_notificacion_seq

SELECT pg_catalog.setval('public.tbl_notificacion_estudiante_id_notificacion_seq', 6, true);

-- SEQUENCE SET: tbl_perfil_id_perfil_seq

SELECT pg_catalog.setval('public.tbl_perfil_id_perfil_seq', 3, true);

-- SEQUENCE SET: tbl_prioridades_id_prioridad_seq

SELECT pg_catalog.setval('public.tbl_prioridades_id_prioridad_seq', 4, true);

-- SEQUENCE SET: tbl_recursos_id_recurso_seq

SELECT pg_catalog.setval('public.tbl_recursos_id_recurso_seq', 4, true);

-- SEQUENCE SET: tbl_reporte_id_reporte_seq

SELECT pg_catalog.setval('public.tbl_reporte_id_reporte_seq', 1, false);

-- SEQUENCE SET: tbl_rol_id_rol_seq

SELECT pg_catalog.setval('public.tbl_rol_id_rol_seq', 4, true);

-- SEQUENCE SET: tbl_solicitud_reserva_id_solicitud_seq

SELECT pg_catalog.setval('public.tbl_solicitud_reserva_id_solicitud_seq', 10, true);

-- SEQUENCE SET: tbl_ubicacion_id_ubicacion_seq

SELECT pg_catalog.setval('public.tbl_ubicacion_id_ubicacion_seq', 4, true);

-- CONSTRAINT: tbl_asignatura tbl_asignatura_nombre_key

ALTER TABLE ONLY public.tbl_asignatura
    ADD CONSTRAINT tbl_asignatura_nombre_key UNIQUE (nombre);

-- CONSTRAINT: tbl_asignatura tbl_asignatura_pkey

ALTER TABLE ONLY public.tbl_asignatura
    ADD CONSTRAINT tbl_asignatura_pkey PRIMARY KEY (codigo_asignatura);

-- CONSTRAINT: tbl_bloqueo_temporal tbl_bloqueo_temporal_pkey

ALTER TABLE ONLY public.tbl_bloqueo_temporal
    ADD CONSTRAINT tbl_bloqueo_temporal_pkey PRIMARY KEY (id_bloqueo);

-- CONSTRAINT: tbl_carrera tbl_carrera_codigo_carrera_key

ALTER TABLE ONLY public.tbl_carrera
    ADD CONSTRAINT tbl_carrera_codigo_carrera_key UNIQUE (codigo_carrera);

-- CONSTRAINT: tbl_carrera tbl_carrera_pkey

ALTER TABLE ONLY public.tbl_carrera
    ADD CONSTRAINT tbl_carrera_pkey PRIMARY KEY (id_carrera);

-- CONSTRAINT: tbl_categoria_espacio tbl_categoria_espacio_pkey

ALTER TABLE ONLY public.tbl_categoria_espacio
    ADD CONSTRAINT tbl_categoria_espacio_pkey PRIMARY KEY (id_categoria_espacio);

-- CONSTRAINT: tbl_categoria tbl_categoria_pkey

ALTER TABLE ONLY public.tbl_categoria
    ADD CONSTRAINT tbl_categoria_pkey PRIMARY KEY (id_categoria);

-- CONSTRAINT: tbl_disponibilidad_espacio tbl_disponibilidad_espacio_pkey

ALTER TABLE ONLY public.tbl_disponibilidad_espacio
    ADD CONSTRAINT tbl_disponibilidad_espacio_pkey PRIMARY KEY (id_disponibilidad);

-- CONSTRAINT: tbl_espacio_recurso tbl_espacio_recurso_pkey

ALTER TABLE ONLY public.tbl_espacio_recurso
    ADD CONSTRAINT tbl_espacio_recurso_pkey PRIMARY KEY (id_espacio_recurso);

-- CONSTRAINT: tbl_espacios tbl_espacios_nombre_espacio_key

ALTER TABLE ONLY public.tbl_espacios
    ADD CONSTRAINT tbl_espacios_nombre_espacio_key UNIQUE (nombre_espacio);

-- CONSTRAINT: tbl_espacios tbl_espacios_pkey

ALTER TABLE ONLY public.tbl_espacios
    ADD CONSTRAINT tbl_espacios_pkey PRIMARY KEY (id_espacio);

-- CONSTRAINT: tbl_estudiante_grupo tbl_estudiante_grupo_pkey

ALTER TABLE ONLY public.tbl_estudiante_grupo
    ADD CONSTRAINT tbl_estudiante_grupo_pkey PRIMARY KEY (id_estudiante_grupo);

-- CONSTRAINT: tbl_estudiantes tbl_estudiantes_pkey

ALTER TABLE ONLY public.tbl_estudiantes
    ADD CONSTRAINT tbl_estudiantes_pkey PRIMARY KEY (id_carnet_estudiante);

-- CONSTRAINT: tbl_grupos tbl_grupos_pkey

ALTER TABLE ONLY public.tbl_grupos
    ADD CONSTRAINT tbl_grupos_pkey PRIMARY KEY (id_grupo);

-- CONSTRAINT: tbl_historial tbl_historial_pkey

ALTER TABLE ONLY public.tbl_historial
    ADD CONSTRAINT tbl_historial_pkey PRIMARY KEY (id_historial);

-- CONSTRAINT: tbl_historial_reserva tbl_historial_reserva_pkey

ALTER TABLE ONLY public.tbl_historial_reserva
    ADD CONSTRAINT tbl_historial_reserva_pkey PRIMARY KEY (id_historial);

-- CONSTRAINT: tbl_horario_ordinario tbl_horario_ordinario_pkey

ALTER TABLE ONLY public.tbl_horario_ordinario
    ADD CONSTRAINT tbl_horario_ordinario_pkey PRIMARY KEY (id_horario);

-- CONSTRAINT: tbl_motivo tbl_motivo_pkey

ALTER TABLE ONLY public.tbl_motivo
    ADD CONSTRAINT tbl_motivo_pkey PRIMARY KEY (id_motivo);

-- CONSTRAINT: tbl_notificacion_estudiante tbl_notificacion_estudiante_pkey

ALTER TABLE ONLY public.tbl_notificacion_estudiante
    ADD CONSTRAINT tbl_notificacion_estudiante_pkey PRIMARY KEY (id_notificacion);

-- CONSTRAINT: tbl_perfil tbl_perfil_correo_key

ALTER TABLE ONLY public.tbl_perfil
    ADD CONSTRAINT tbl_perfil_correo_key UNIQUE (correo);

-- CONSTRAINT: tbl_perfil tbl_perfil_pkey

ALTER TABLE ONLY public.tbl_perfil
    ADD CONSTRAINT tbl_perfil_pkey PRIMARY KEY (id_perfil);

-- CONSTRAINT: tbl_perfil tbl_perfil_telefono_key

ALTER TABLE ONLY public.tbl_perfil
    ADD CONSTRAINT tbl_perfil_telefono_key UNIQUE (telefono);

-- CONSTRAINT: tbl_prioridades tbl_prioridades_pkey

ALTER TABLE ONLY public.tbl_prioridades
    ADD CONSTRAINT tbl_prioridades_pkey PRIMARY KEY (id_prioridad);

-- CONSTRAINT: tbl_recursos tbl_recursos_nombre_key

ALTER TABLE ONLY public.tbl_recursos
    ADD CONSTRAINT tbl_recursos_nombre_key UNIQUE (nombre);

-- CONSTRAINT: tbl_recursos tbl_recursos_pkey

ALTER TABLE ONLY public.tbl_recursos
    ADD CONSTRAINT tbl_recursos_pkey PRIMARY KEY (id_recurso);

-- CONSTRAINT: tbl_reporte tbl_reporte_pkey

ALTER TABLE ONLY public.tbl_reporte
    ADD CONSTRAINT tbl_reporte_pkey PRIMARY KEY (id_reporte);

-- CONSTRAINT: tbl_rol tbl_rol_pkey

ALTER TABLE ONLY public.tbl_rol
    ADD CONSTRAINT tbl_rol_pkey PRIMARY KEY (id_rol);

-- CONSTRAINT: tbl_rol tbl_rol_rol_key

ALTER TABLE ONLY public.tbl_rol
    ADD CONSTRAINT tbl_rol_rol_key UNIQUE (rol);

-- CONSTRAINT: tbl_solicitud_reserva tbl_solicitud_reserva_pkey

ALTER TABLE ONLY public.tbl_solicitud_reserva
    ADD CONSTRAINT tbl_solicitud_reserva_pkey PRIMARY KEY (id_solicitud);

-- CONSTRAINT: tbl_ubicacion tbl_ubicacion_nombre_key

ALTER TABLE ONLY public.tbl_ubicacion
    ADD CONSTRAINT tbl_ubicacion_nombre_key UNIQUE (nombre);

-- CONSTRAINT: tbl_ubicacion tbl_ubicacion_pkey

ALTER TABLE ONLY public.tbl_ubicacion
    ADD CONSTRAINT tbl_ubicacion_pkey PRIMARY KEY (id_ubicacion);

-- CONSTRAINT: tbl_usuarios tbl_usuarios_pkey

ALTER TABLE ONLY public.tbl_usuarios
    ADD CONSTRAINT tbl_usuarios_pkey PRIMARY KEY (carnet_usuario);

-- CONSTRAINT: tbl_estudiante_grupo uq_estudiante_grupo

ALTER TABLE ONLY public.tbl_estudiante_grupo
    ADD CONSTRAINT uq_estudiante_grupo UNIQUE (id_grupo, id_carnet_estudiante);

-- CONSTRAINT: tbl_grupos uq_grupo_asignatura

ALTER TABLE ONLY public.tbl_grupos
    ADD CONSTRAINT uq_grupo_asignatura UNIQUE (codigo_asignatura, grupo);

-- CONSTRAINT: tbl_historial_reserva uq_historial_solicitud

ALTER TABLE ONLY public.tbl_historial_reserva
    ADD CONSTRAINT uq_historial_solicitud UNIQUE (id_solicitud);

-- CONSTRAINT: tbl_solicitud_reserva uq_solicitud_datos

ALTER TABLE ONLY public.tbl_solicitud_reserva
    ADD CONSTRAINT uq_solicitud_datos UNIQUE (id_solicitud, carnet_usuario, id_grupo, fecha, hora_inicio, hora_fin, id_espacio);

-- INDEX: idx_bloqueo_espacio_fecha

CREATE INDEX idx_bloqueo_espacio_fecha ON public.tbl_bloqueo_temporal USING btree (id_espacio, fecha);

-- INDEX: idx_historial_fecha_accion

CREATE INDEX idx_historial_fecha_accion ON public.tbl_historial USING btree (fecha_hora, modificacion);

-- INDEX: idx_historial_solicitud

CREATE INDEX idx_historial_solicitud ON public.tbl_historial USING btree (id_solicitud);

-- INDEX: idx_solicitud_espacio_fecha_estado

CREATE INDEX idx_solicitud_espacio_fecha_estado ON public.tbl_solicitud_reserva USING btree (id_espacio, fecha, estado);

-- INDEX: ix_khronos_notificacion_estudiante

CREATE INDEX ix_khronos_notificacion_estudiante ON public.tbl_notificacion_estudiante USING btree (id_carnet_estudiante, fecha_creacion DESC);

-- TRIGGER: tbl_solicitud_reserva trg_control_estado_khronos

CREATE TRIGGER trg_control_estado_khronos BEFORE INSERT OR UPDATE ON public.tbl_solicitud_reserva FOR EACH ROW EXECUTE FUNCTION public.fn_control_estado_khronos();

-- TRIGGER: tbl_solicitud_reserva trg_historial_khronos

CREATE TRIGGER trg_historial_khronos AFTER UPDATE OF estado ON public.tbl_solicitud_reserva FOR EACH ROW EXECUTE FUNCTION public.fn_historial_khronos();

-- TRIGGER: tbl_horario_ordinario trg_horario_khronos

CREATE TRIGGER trg_horario_khronos BEFORE INSERT OR UPDATE ON public.tbl_horario_ordinario FOR EACH ROW EXECUTE FUNCTION public.fn_horario_khronos();

-- TRIGGER: tbl_espacios trg_mantenimiento_khronos

CREATE TRIGGER trg_mantenimiento_khronos BEFORE UPDATE ON public.tbl_espacios FOR EACH ROW EXECUTE FUNCTION public.fn_mantenimiento_khronos();

-- TRIGGER: tbl_horario_ordinario trg_notificar_horario_estudiante

CREATE TRIGGER trg_notificar_horario_estudiante AFTER INSERT OR DELETE OR UPDATE ON public.tbl_horario_ordinario FOR EACH ROW EXECUTE FUNCTION public.fn_notificar_horario_estudiante();

-- TRIGGER: tbl_solicitud_reserva trg_notificar_reserva_grupo

CREATE TRIGGER trg_notificar_reserva_grupo AFTER UPDATE OF estado ON public.tbl_solicitud_reserva FOR EACH ROW EXECUTE FUNCTION public.fn_notificar_reserva_grupo();

-- TRIGGER: tbl_solicitud_reserva trg_notificar_solicitud_estudiante

CREATE TRIGGER trg_notificar_solicitud_estudiante AFTER UPDATE OF estado ON public.tbl_solicitud_reserva FOR EACH ROW EXECUTE FUNCTION public.fn_notificar_solicitud_estudiante();

-- TRIGGER: tbl_solicitud_reserva trg_validar_bloqueo_reserva

CREATE TRIGGER trg_validar_bloqueo_reserva BEFORE INSERT OR UPDATE ON public.tbl_solicitud_reserva FOR EACH ROW WHEN ((new.estado = ANY (ARRAY['PENDIENTE'::public.tipo_estado_solicitud, 'APROBADA'::public.tipo_estado_solicitud]))) EXECUTE FUNCTION public.fn_validar_bloqueo_reserva();

-- TRIGGER: tbl_solicitud_reserva trg_validar_capacidad

CREATE TRIGGER trg_validar_capacidad BEFORE INSERT OR UPDATE ON public.tbl_solicitud_reserva FOR EACH ROW WHEN ((new.estado = ANY (ARRAY['PENDIENTE'::public.tipo_estado_solicitud, 'APROBADA'::public.tipo_estado_solicitud]))) EXECUTE FUNCTION public.fn_validar_capacidad();

-- TRIGGER: tbl_solicitud_reserva trg_validar_estado_espacio

CREATE TRIGGER trg_validar_estado_espacio BEFORE INSERT OR UPDATE ON public.tbl_solicitud_reserva FOR EACH ROW WHEN ((new.estado = ANY (ARRAY['PENDIENTE'::public.tipo_estado_solicitud, 'APROBADA'::public.tipo_estado_solicitud]))) EXECUTE FUNCTION public.fn_validar_estado_espacio();

-- TRIGGER: tbl_solicitud_reserva trg_validar_fecha_reserva

CREATE TRIGGER trg_validar_fecha_reserva BEFORE INSERT OR UPDATE ON public.tbl_solicitud_reserva FOR EACH ROW WHEN ((new.estado = ANY (ARRAY['PENDIENTE'::public.tipo_estado_solicitud, 'APROBADA'::public.tipo_estado_solicitud]))) EXECUTE FUNCTION public.fn_validar_fecha_reserva();

-- TRIGGER: tbl_solicitud_reserva trg_validar_horario_grupo

CREATE TRIGGER trg_validar_horario_grupo BEFORE INSERT OR UPDATE ON public.tbl_solicitud_reserva FOR EACH ROW WHEN ((new.estado = ANY (ARRAY['PENDIENTE'::public.tipo_estado_solicitud, 'APROBADA'::public.tipo_estado_solicitud]))) EXECUTE FUNCTION public.fn_validar_horario_grupo();

-- TRIGGER: tbl_solicitud_reserva trg_validar_horario_ordinario

CREATE TRIGGER trg_validar_horario_ordinario BEFORE INSERT OR UPDATE ON public.tbl_solicitud_reserva FOR EACH ROW WHEN ((new.estado = ANY (ARRAY['PENDIENTE'::public.tipo_estado_solicitud, 'APROBADA'::public.tipo_estado_solicitud]))) EXECUTE FUNCTION public.fn_validar_horario_ordinario();

-- TRIGGER: tbl_usuarios trg_validar_perfil_usuario

CREATE TRIGGER trg_validar_perfil_usuario BEFORE INSERT OR UPDATE ON public.tbl_usuarios FOR EACH ROW EXECUTE FUNCTION public.fn_validar_perfil_usuario();

-- TRIGGER: tbl_solicitud_reserva trg_validar_reservas

CREATE TRIGGER trg_validar_reservas BEFORE INSERT OR UPDATE ON public.tbl_solicitud_reserva FOR EACH ROW WHEN ((new.estado = ANY (ARRAY['PENDIENTE'::public.tipo_estado_solicitud, 'APROBADA'::public.tipo_estado_solicitud]))) EXECUTE FUNCTION public.fn_validar_reservas();

-- TRIGGER: tbl_solicitud_reserva trg_validar_solicitud_estudiante

CREATE TRIGGER trg_validar_solicitud_estudiante BEFORE INSERT OR UPDATE ON public.tbl_solicitud_reserva FOR EACH ROW EXECUTE FUNCTION public.fn_validar_solicitud_estudiante();

-- TRIGGER: tbl_bloqueo_temporal trg_validar_traslape_bloqueo

CREATE TRIGGER trg_validar_traslape_bloqueo BEFORE INSERT OR UPDATE ON public.tbl_bloqueo_temporal FOR EACH ROW EXECUTE FUNCTION public.fn_validar_traslape_bloqueo();

-- TRIGGER: tbl_horario_ordinario trg_validar_traslape_horario

CREATE TRIGGER trg_validar_traslape_horario BEFORE INSERT OR UPDATE ON public.tbl_horario_ordinario FOR EACH ROW EXECUTE FUNCTION public.fn_validar_traslape_horario();

-- FK CONSTRAINT: tbl_asignatura fk_asignatura_carrera

ALTER TABLE ONLY public.tbl_asignatura
    ADD CONSTRAINT fk_asignatura_carrera FOREIGN KEY (codigo_carrera) REFERENCES public.tbl_carrera(codigo_carrera);

-- FK CONSTRAINT: tbl_bloqueo_temporal fk_bloqueo_espacio

ALTER TABLE ONLY public.tbl_bloqueo_temporal
    ADD CONSTRAINT fk_bloqueo_espacio FOREIGN KEY (id_espacio) REFERENCES public.tbl_espacios(id_espacio);

-- FK CONSTRAINT: tbl_bloqueo_temporal fk_bloqueo_usuario

ALTER TABLE ONLY public.tbl_bloqueo_temporal
    ADD CONSTRAINT fk_bloqueo_usuario FOREIGN KEY (carnet_usuario) REFERENCES public.tbl_usuarios(carnet_usuario);

-- FK CONSTRAINT: tbl_categoria_espacio fk_catespacio_categoria

ALTER TABLE ONLY public.tbl_categoria_espacio
    ADD CONSTRAINT fk_catespacio_categoria FOREIGN KEY (id_categoria) REFERENCES public.tbl_categoria(id_categoria);

-- FK CONSTRAINT: tbl_categoria_espacio fk_catespacio_espacio

ALTER TABLE ONLY public.tbl_categoria_espacio
    ADD CONSTRAINT fk_catespacio_espacio FOREIGN KEY (id_espacio) REFERENCES public.tbl_espacios(id_espacio);

-- FK CONSTRAINT: tbl_disponibilidad_espacio fk_disponibilidad_espacio

ALTER TABLE ONLY public.tbl_disponibilidad_espacio
    ADD CONSTRAINT fk_disponibilidad_espacio FOREIGN KEY (id_espacio) REFERENCES public.tbl_espacios(id_espacio);

-- FK CONSTRAINT: tbl_espacio_recurso fk_espaciorecurso_espacio

ALTER TABLE ONLY public.tbl_espacio_recurso
    ADD CONSTRAINT fk_espaciorecurso_espacio FOREIGN KEY (id_espacio) REFERENCES public.tbl_espacios(id_espacio);

-- FK CONSTRAINT: tbl_espacio_recurso fk_espaciorecurso_recurso

ALTER TABLE ONLY public.tbl_espacio_recurso
    ADD CONSTRAINT fk_espaciorecurso_recurso FOREIGN KEY (id_recurso) REFERENCES public.tbl_recursos(id_recurso);

-- FK CONSTRAINT: tbl_espacios fk_espacios_ubicacion

ALTER TABLE ONLY public.tbl_espacios
    ADD CONSTRAINT fk_espacios_ubicacion FOREIGN KEY (id_ubicacion) REFERENCES public.tbl_ubicacion(id_ubicacion);

-- FK CONSTRAINT: tbl_espacios fk_espacios_usuario

ALTER TABLE ONLY public.tbl_espacios
    ADD CONSTRAINT fk_espacios_usuario FOREIGN KEY (carnet_usuario) REFERENCES public.tbl_usuarios(carnet_usuario);

-- FK CONSTRAINT: tbl_estudiante_grupo fk_estgrupo_estudiante

ALTER TABLE ONLY public.tbl_estudiante_grupo
    ADD CONSTRAINT fk_estgrupo_estudiante FOREIGN KEY (id_carnet_estudiante) REFERENCES public.tbl_estudiantes(id_carnet_estudiante);

-- FK CONSTRAINT: tbl_estudiante_grupo fk_estgrupo_grupo

ALTER TABLE ONLY public.tbl_estudiante_grupo
    ADD CONSTRAINT fk_estgrupo_grupo FOREIGN KEY (id_grupo) REFERENCES public.tbl_grupos(id_grupo);

-- FK CONSTRAINT: tbl_estudiantes fk_estudiantes_carrera

ALTER TABLE ONLY public.tbl_estudiantes
    ADD CONSTRAINT fk_estudiantes_carrera FOREIGN KEY (codigo_carrera) REFERENCES public.tbl_carrera(codigo_carrera);

-- FK CONSTRAINT: tbl_grupos fk_grupos_asignatura

ALTER TABLE ONLY public.tbl_grupos
    ADD CONSTRAINT fk_grupos_asignatura FOREIGN KEY (codigo_asignatura) REFERENCES public.tbl_asignatura(codigo_asignatura);

-- FK CONSTRAINT: tbl_grupos fk_grupos_docente

ALTER TABLE ONLY public.tbl_grupos
    ADD CONSTRAINT fk_grupos_docente FOREIGN KEY (carnet_usuario) REFERENCES public.tbl_usuarios(carnet_usuario);

-- FK CONSTRAINT: tbl_historial fk_historial_solicitud

ALTER TABLE ONLY public.tbl_historial
    ADD CONSTRAINT fk_historial_solicitud FOREIGN KEY (id_solicitud) REFERENCES public.tbl_solicitud_reserva(id_solicitud);

-- FK CONSTRAINT: tbl_historial_reserva fk_historial_solicitud

ALTER TABLE ONLY public.tbl_historial_reserva
    ADD CONSTRAINT fk_historial_solicitud FOREIGN KEY (id_solicitud, carnet_usuario, id_grupo, fecha, hora_inicio, hora_fin, id_espacio) REFERENCES public.tbl_solicitud_reserva(id_solicitud, carnet_usuario, id_grupo, fecha, hora_inicio, hora_fin, id_espacio);

-- FK CONSTRAINT: tbl_historial fk_historial_usuario

ALTER TABLE ONLY public.tbl_historial
    ADD CONSTRAINT fk_historial_usuario FOREIGN KEY (carnet_usuario) REFERENCES public.tbl_usuarios(carnet_usuario);

-- FK CONSTRAINT: tbl_horario_ordinario fk_horario_espacio

ALTER TABLE ONLY public.tbl_horario_ordinario
    ADD CONSTRAINT fk_horario_espacio FOREIGN KEY (id_espacio) REFERENCES public.tbl_espacios(id_espacio);

-- FK CONSTRAINT: tbl_horario_ordinario fk_horario_grupo

ALTER TABLE ONLY public.tbl_horario_ordinario
    ADD CONSTRAINT fk_horario_grupo FOREIGN KEY (id_grupo) REFERENCES public.tbl_grupos(id_grupo);

-- FK CONSTRAINT: tbl_motivo fk_motivo_prioridad

ALTER TABLE ONLY public.tbl_motivo
    ADD CONSTRAINT fk_motivo_prioridad FOREIGN KEY (id_prioridad) REFERENCES public.tbl_prioridades(id_prioridad);

-- FK CONSTRAINT: tbl_recursos fk_recursos_categoria

ALTER TABLE ONLY public.tbl_recursos
    ADD CONSTRAINT fk_recursos_categoria FOREIGN KEY (id_categoria) REFERENCES public.tbl_categoria(id_categoria);

-- FK CONSTRAINT: tbl_reporte fk_reporte_espacio

ALTER TABLE ONLY public.tbl_reporte
    ADD CONSTRAINT fk_reporte_espacio FOREIGN KEY (id_espacio) REFERENCES public.tbl_espacios(id_espacio);

-- FK CONSTRAINT: tbl_reporte fk_reporte_usuario

ALTER TABLE ONLY public.tbl_reporte
    ADD CONSTRAINT fk_reporte_usuario FOREIGN KEY (carnet_usuario) REFERENCES public.tbl_usuarios(carnet_usuario);

-- FK CONSTRAINT: tbl_solicitud_reserva fk_solicitud_espacio

ALTER TABLE ONLY public.tbl_solicitud_reserva
    ADD CONSTRAINT fk_solicitud_espacio FOREIGN KEY (id_espacio) REFERENCES public.tbl_espacios(id_espacio);

-- FK CONSTRAINT: tbl_solicitud_reserva fk_solicitud_grupo

ALTER TABLE ONLY public.tbl_solicitud_reserva
    ADD CONSTRAINT fk_solicitud_grupo FOREIGN KEY (id_grupo) REFERENCES public.tbl_grupos(id_grupo);

-- FK CONSTRAINT: tbl_solicitud_reserva fk_solicitud_motivo

ALTER TABLE ONLY public.tbl_solicitud_reserva
    ADD CONSTRAINT fk_solicitud_motivo FOREIGN KEY (id_motivo) REFERENCES public.tbl_motivo(id_motivo);

-- FK CONSTRAINT: tbl_solicitud_reserva fk_solicitud_usuario

ALTER TABLE ONLY public.tbl_solicitud_reserva
    ADD CONSTRAINT fk_solicitud_usuario FOREIGN KEY (carnet_usuario) REFERENCES public.tbl_usuarios(carnet_usuario);

-- FK CONSTRAINT: tbl_usuarios fk_usuarios_estudiante

ALTER TABLE ONLY public.tbl_usuarios
    ADD CONSTRAINT fk_usuarios_estudiante FOREIGN KEY (carnet_estudiante_vinculado) REFERENCES public.tbl_estudiantes(id_carnet_estudiante);

-- FK CONSTRAINT: tbl_usuarios fk_usuarios_perfil

ALTER TABLE ONLY public.tbl_usuarios
    ADD CONSTRAINT fk_usuarios_perfil FOREIGN KEY (id_perfil) REFERENCES public.tbl_perfil(id_perfil);

-- FK CONSTRAINT: tbl_usuarios fk_usuarios_rol

ALTER TABLE ONLY public.tbl_usuarios
    ADD CONSTRAINT fk_usuarios_rol FOREIGN KEY (id_rol) REFERENCES public.tbl_rol(id_rol);

-- FK CONSTRAINT: tbl_notificacion_estudiante tbl_notificacion_estudiante_id_carnet_estudiante_fkey

ALTER TABLE ONLY public.tbl_notificacion_estudiante
    ADD CONSTRAINT tbl_notificacion_estudiante_id_carnet_estudiante_fkey FOREIGN KEY (id_carnet_estudiante) REFERENCES public.tbl_estudiantes(id_carnet_estudiante) ON DELETE CASCADE;

-- FK CONSTRAINT: tbl_notificacion_estudiante tbl_notificacion_estudiante_id_solicitud_fkey

ALTER TABLE ONLY public.tbl_notificacion_estudiante
    ADD CONSTRAINT tbl_notificacion_estudiante_id_solicitud_fkey FOREIGN KEY (id_solicitud) REFERENCES public.tbl_solicitud_reserva(id_solicitud) ON DELETE SET NULL;

-- FK CONSTRAINT: tbl_reporte tbl_reporte_carnet_resolutor_fkey

ALTER TABLE ONLY public.tbl_reporte
    ADD CONSTRAINT tbl_reporte_carnet_resolutor_fkey FOREIGN KEY (carnet_resolutor) REFERENCES public.tbl_usuarios(carnet_usuario);

COMMIT;
