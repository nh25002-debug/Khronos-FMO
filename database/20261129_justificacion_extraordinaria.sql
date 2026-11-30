BEGIN;
SET LOCAL search_path TO public;
-- Mantiene los procedimientos originales y sus validaciones.
CREATE OR REPLACE PROCEDURE public.registrar_solicitud_reserva(IN p_carnet_usuario character varying, IN p_fecha date, IN p_hora_inicio time without time zone, IN p_hora_fin time without time zone, IN p_id_espacio integer, IN p_id_motivo integer, IN p_id_grupo integer, IN p_codigo_asignatura character varying, IN p_tipo_solicitud character varying, IN p_justificacion text, OUT p_resultado text)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_capacidad          INTEGER;
    v_cantidad_est       INTEGER;
    v_codigo_asignatura  VARCHAR(100);
BEGIN
    IF p_tipo_solicitud IS NULL OR p_tipo_solicitud NOT IN ('Ordinaria','Extraordinaria') THEN
        RAISE EXCEPTION 'Debe indicar un tipo de solicitud válido';
    END IF;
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
        estado,
        tipo_solicitud,
        justificacion
    )
    VALUES (
        p_carnet_usuario,
        p_fecha,
        p_hora_inicio,
        p_hora_fin,
        p_id_espacio,
        p_id_motivo,
        p_id_grupo,
        'PENDIENTE',
        p_tipo_solicitud,
        p_justificacion
    );

    p_resultado := 'SOLICITUD_REGISTRADA';

END;
$$;

CREATE OR REPLACE FUNCTION public.fn_exigir_justificacion_extraordinaria() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'INSERT' AND NEW.tipo_solicitud IS NULL THEN
        RAISE EXCEPTION 'Debe indicar el tipo de solicitud';
    END IF;
    IF NEW.tipo_solicitud = 'Extraordinaria' AND (NEW.justificacion IS NULL OR NEW.justificacion !~ '[^[:space:]]') AND (TG_OP = 'INSERT' OR NEW.estado IN ('PENDIENTE','APROBADA')) THEN
        RAISE EXCEPTION 'Debe indicar la justificación de la reserva extraordinaria';
    END IF;
    RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_exigir_justificacion_extraordinaria ON public.tbl_solicitud_reserva;
CREATE TRIGGER trg_exigir_justificacion_extraordinaria BEFORE INSERT OR UPDATE OF tipo_solicitud, justificacion, estado ON public.tbl_solicitud_reserva
FOR EACH ROW EXECUTE FUNCTION public.fn_exigir_justificacion_extraordinaria();
COMMIT;
-- Auditoría: no se inventan tipos ni motivos de registros anteriores.
SELECT id_solicitud, estado, tipo_solicitud, justificacion FROM public.tbl_solicitud_reserva
WHERE tipo_solicitud IS NULL OR (tipo_solicitud = 'Extraordinaria' AND (justificacion IS NULL OR justificacion !~ '[^[:space:]]'));
