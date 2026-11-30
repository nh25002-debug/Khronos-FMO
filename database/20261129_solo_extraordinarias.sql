BEGIN;
CREATE OR REPLACE FUNCTION public.fn_solo_solicitudes_extraordinarias() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        IF NEW.tipo_solicitud IS DISTINCT FROM 'Extraordinaria' THEN
            RAISE EXCEPTION 'Las solicitudes deben ser extraordinarias; el horario ordinario se registra por separado';
        END IF;
    ELSIF NEW.tipo_solicitud IS DISTINCT FROM OLD.tipo_solicitud AND NEW.tipo_solicitud IS DISTINCT FROM 'Extraordinaria' THEN
        RAISE EXCEPTION 'No se permite cambiar una solicitud a horario ordinario';
    END IF;
    IF NEW.tipo_solicitud = 'Extraordinaria' AND (NEW.justificacion IS NULL OR NEW.justificacion !~ '[^[:space:]]') THEN
        RAISE EXCEPTION 'Debe indicar la justificación de la reserva extraordinaria';
    END IF;
    RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_solo_solicitudes_extraordinarias ON public.tbl_solicitud_reserva;
CREATE TRIGGER trg_solo_solicitudes_extraordinarias BEFORE INSERT OR UPDATE OF tipo_solicitud, justificacion ON public.tbl_solicitud_reserva FOR EACH ROW EXECUTE FUNCTION public.fn_solo_solicitudes_extraordinarias();
COMMIT;
