-- No imprime contraseñas ni datos personales.
SELECT id_rol, rol, nivel_autorizacion FROM public.tbl_rol;
SELECT count(*) AS usuarios, count(*) FILTER (WHERE "contraseña" ~ '^\$2[aby]\$') AS usuarios_bcrypt FROM public.tbl_usuarios;
SELECT count(*) AS espacios FROM public.tbl_espacios;
SELECT count(*) AS solicitudes FROM public.tbl_solicitud_reserva;
SELECT count(*) AS grupos FROM public.tbl_grupos;
