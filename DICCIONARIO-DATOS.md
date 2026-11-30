# Diccionario técnico del piloto

Fuente: DDL de la base actualizada. Se listan los campos y tipos/restricciones declarados; las relaciones se detallan al final. Las dos columnas nuevas proceden de la migración piloto.

## tbl_asignatura

| Campo | Tipo / restricciones |
|---|---|
| codigo_asignatura | character varying(100) NOT NULL |
| nombre | character varying(100) |
| codigo_carrera | character varying(100) |

## tbl_bloqueo_temporal

| Campo | Tipo / restricciones |
|---|---|
| id_bloqueo | integer NOT NULL |
| id_espacio | integer NOT NULL |
| carnet_usuario | character varying(15) NOT NULL |
| fecha | date NOT NULL |
| hora_inicio | time without time zone NOT NULL |
| hora_fin | time without time zone NOT NULL |
| motivo | character varying(200) NOT NULL |
| fecha_registro | timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL |
| CONSTRAINT | chk_bloqueo_horario CHECK ((hora_fin > hora_inicio)) |
| CONSTRAINT | chk_bloqueo_motivo CHECK ((length(TRIM(BOTH FROM motivo)) > 0)) |

## tbl_carrera

| Campo | Tipo / restricciones |
|---|---|
| id_carrera | integer NOT NULL |
| codigo_carrera | character varying(100) NOT NULL |
| nombre | character varying(200) |

## tbl_categoria

| Campo | Tipo / restricciones |
|---|---|
| id_categoria | integer NOT NULL |
| nombre | character varying(150) |
| descripcion | character varying(300) |

## tbl_categoria_espacio

| Campo | Tipo / restricciones |
|---|---|
| id_categoria_espacio | integer NOT NULL |
| id_categoria | integer NOT NULL |
| id_espacio | integer NOT NULL |
| categoria | public.espacio_categoria NOT NULL |

## tbl_disponibilidad_espacio

| Campo | Tipo / restricciones |
|---|---|
| id_disponibilidad | integer NOT NULL |
| id_espacio | integer NOT NULL |
| horario | character varying(200) |
| estado | public.estado_espacio NOT NULL |

## tbl_espacio_recurso

| Campo | Tipo / restricciones |
|---|---|
| id_espacio_recurso | integer NOT NULL |
| id_espacio | integer NOT NULL |
| id_recurso | integer NOT NULL |
| cantidad | integer |

## tbl_espacios

| Campo | Tipo / restricciones |
|---|---|
| id_espacio | integer NOT NULL |
| nombre_espacio | character varying(200) |
| id_ubicacion | integer |
| capacidad | integer |
| carnet_usuario | character varying(15) |
| estado | public.estado_espacio |
| dias_anticipacion | integer NOT NULL DEFAULT 0; mínimo configurable por espacio |

## tbl_estudiante_grupo

| Campo | Tipo / restricciones |
|---|---|
| id_estudiante_grupo | integer NOT NULL |
| id_grupo | integer NOT NULL |
| id_carnet_estudiante | character varying(15) NOT NULL |

## tbl_estudiantes

| Campo | Tipo / restricciones |
|---|---|
| id_carnet_estudiante | character varying(15) NOT NULL |
| nombre | character varying(100) NOT NULL |
| apellido | character varying(100) NOT NULL |
| correo | character varying(150) NOT NULL |
| codigo_carrera | character varying(100) NOT NULL |

## tbl_grupos

| Campo | Tipo / restricciones |
|---|---|
| id_grupo | integer NOT NULL |
| grupo | character varying(100) |
| cantidad_estudiantes | integer |
| codigo_asignatura | character varying(100) NOT NULL |
| carnet_usuario | character varying(15) NOT NULL |

## tbl_historial

| Campo | Tipo / restricciones |
|---|---|
| id_historial | integer NOT NULL |
| fecha | date |
| fecha_hora | timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL |
| donde | character varying(100) |
| modificacion | character varying(100) |
| motivo | character varying(200) |
| carnet_usuario | character varying(15) |
| id_solicitud | integer |

## tbl_historial_reserva

| Campo | Tipo / restricciones |
|---|---|
| id_historial | integer NOT NULL |
| id_solicitud | integer NOT NULL |
| carnet_usuario | character varying(15) NOT NULL |
| id_grupo | integer NOT NULL |
| fecha | date NOT NULL |
| hora_inicio | time without time zone NOT NULL |
| asistencia_solicitante | boolean |
| hora_fin | time without time zone NOT NULL |
| id_espacio | integer NOT NULL |
| fecha_resolucion | timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL |
| estado | public.tipo_estado_historial NOT NULL |
| CONSTRAINT | chk_estado_asistencia_historial CHECK ((((estado = 'NO_ASISTIO'::public.tipo_estado_historial) AND (asistencia_solicitante IS FALSE)) OR ((estado = 'APROBADA'::public.tipo_estado_historial) AND (asistencia_solicitante IS NOT FALSE)) OR ((estado = ANY (ARRAY['RECHAZADA'::public.tipo_estado_historial, 'CANCELADA'::public.tipo_estado_historial])) AND (asistencia_solicitante IS NULL)))) |
| CONSTRAINT | chk_horario_historial CHECK ((hora_fin > hora_inicio)) |

## tbl_horario_ordinario

| Campo | Tipo / restricciones |
|---|---|
| id_horario | integer NOT NULL |
| id_espacio | integer NOT NULL |
| id_grupo | integer NOT NULL |
| dia_semana | public.tipo_dia_semana NOT NULL |
| hora_inicio | time without time zone NOT NULL |
| hora_finalizacion | time without time zone NOT NULL |
| fecha_inicio_vigencia | date NOT NULL |
| fecha_fin_vigencia | date NOT NULL |
| CONSTRAINT | chk_horario CHECK ((hora_finalizacion > hora_inicio)) |
| CONSTRAINT | chk_vigencia CHECK ((fecha_fin_vigencia >= fecha_inicio_vigencia)) |

## tbl_motivo

| Campo | Tipo / restricciones |
|---|---|
| id_motivo | integer NOT NULL |
| motivo | character varying(150) |
| id_prioridad | integer NOT NULL |

## tbl_notificacion_estudiante

| Campo | Tipo / restricciones |
|---|---|
| id_notificacion | bigint NOT NULL |
| id_carnet_estudiante | character varying(15) NOT NULL |
| id_solicitud | integer |
| tipo | character varying(30) NOT NULL |
| mensaje | text NOT NULL |
| fecha_creacion | timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL |
| fecha_lectura | timestamp with time zone |
| CONSTRAINT | tbl_notificacion_estudiante_mensaje_check CHECK ((btrim(mensaje) <> ''::text)) |

## tbl_perfil

| Campo | Tipo / restricciones |
|---|---|
| id_perfil | integer NOT NULL |
| nombre | character varying(100) NOT NULL |
| apellido | character varying(100) NOT NULL |
| correo | character varying(150) NOT NULL |
| telefono | character varying(8) NOT NULL |

## tbl_prioridades

| Campo | Tipo / restricciones |
|---|---|
| id_prioridad | integer NOT NULL |
| nombre | character varying(200) |
| nivel_de_prioridad | character varying(200) |

## tbl_recursos

| Campo | Tipo / restricciones |
|---|---|
| id_recurso | integer NOT NULL |
| nombre | character varying(200) |
| id_categoria | integer |
| tipo_recurso | character varying(200) |

## tbl_reporte

| Campo | Tipo / restricciones |
|---|---|
| id_reporte | integer NOT NULL |
| id_espacio | integer NOT NULL |
| fecha_hora | timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL |
| carnet_usuario | character varying(15) NOT NULL |
| descripcion | text NOT NULL |
| evidencia | character varying(255) |
| estado | character varying(20) DEFAULT 'PENDIENTE'::character varying NOT NULL |
| fecha_resolucion | timestamp with time zone |
| resolucion | text |
| carnet_resolutor | character varying(15) |
| CONSTRAINT | chk_descripcion_reporte CHECK ((length(TRIM(BOTH FROM descripcion)) > 0)) |
| CONSTRAINT | chk_reporte_estado_khronos CHECK (((estado)::text = ANY (ARRAY[('PENDIENTE'::character varying)::text, ('EN_PROCESO'::character varying)::text, ('RESUELTA'::character varying)::text]))) |

## tbl_rol

| Campo | Tipo / restricciones |
|---|---|
| id_rol | integer NOT NULL |
| rol | character varying(100) NOT NULL |
| nivel_autorizacion | character varying(200) |

## tbl_solicitud_reserva

| Campo | Tipo / restricciones |
|---|---|
| id_solicitud | integer NOT NULL |
| carnet_usuario | character varying(15) NOT NULL |
| fecha | date NOT NULL |
| hora_inicio | time without time zone NOT NULL |
| hora_fin | time without time zone NOT NULL |
| id_espacio | integer NOT NULL |
| id_motivo | integer NOT NULL |
| fecha_solicitud | timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL |
| estado | public.tipo_estado_solicitud DEFAULT 'PENDIENTE'::public.tipo_estado_solicitud NOT NULL |
| id_grupo | integer NOT NULL |
| tipo_solicitud | character varying(20) |
| justificacion | text |
| CONSTRAINT | chk_horario_solicitud CHECK ((hora_fin > hora_inicio)) |
| CONSTRAINT | chk_tipo_solicitud CHECK (((tipo_solicitud)::text = ANY ((ARRAY['Ordinaria'::character varying, 'Extraordinaria'::character varying])::text[]))) |
| recursos_requeridos | text; nombres de recursos solicitados |

## tbl_ubicacion

| Campo | Tipo / restricciones |
|---|---|
| id_ubicacion | integer NOT NULL |
| nombre | character varying(200) |

## tbl_usuarios

| Campo | Tipo / restricciones |
|---|---|
| carnet_usuario | character varying(15) NOT NULL |
| id_perfil | integer |
| "contraseña" | character varying(100) NOT NULL |
| id_rol | integer NOT NULL |
| carnet_estudiante_vinculado | character varying(15) |

## Claves y relaciones (DDL original)

```sql
ALTER TABLE ONLY public.tbl_asignatura
    ADD CONSTRAINT tbl_asignatura_nombre_key UNIQUE (nombre);
ALTER TABLE ONLY public.tbl_asignatura
    ADD CONSTRAINT tbl_asignatura_pkey PRIMARY KEY (codigo_asignatura);
ALTER TABLE ONLY public.tbl_bloqueo_temporal
    ADD CONSTRAINT tbl_bloqueo_temporal_pkey PRIMARY KEY (id_bloqueo);
ALTER TABLE ONLY public.tbl_carrera
    ADD CONSTRAINT tbl_carrera_codigo_carrera_key UNIQUE (codigo_carrera);
ALTER TABLE ONLY public.tbl_carrera
    ADD CONSTRAINT tbl_carrera_pkey PRIMARY KEY (id_carrera);
ALTER TABLE ONLY public.tbl_categoria_espacio
    ADD CONSTRAINT tbl_categoria_espacio_pkey PRIMARY KEY (id_categoria_espacio);
ALTER TABLE ONLY public.tbl_categoria
    ADD CONSTRAINT tbl_categoria_pkey PRIMARY KEY (id_categoria);
ALTER TABLE ONLY public.tbl_disponibilidad_espacio
    ADD CONSTRAINT tbl_disponibilidad_espacio_pkey PRIMARY KEY (id_disponibilidad);
ALTER TABLE ONLY public.tbl_espacio_recurso
    ADD CONSTRAINT tbl_espacio_recurso_pkey PRIMARY KEY (id_espacio_recurso);
ALTER TABLE ONLY public.tbl_espacios
    ADD CONSTRAINT tbl_espacios_nombre_espacio_key UNIQUE (nombre_espacio);
ALTER TABLE ONLY public.tbl_espacios
    ADD CONSTRAINT tbl_espacios_pkey PRIMARY KEY (id_espacio);
ALTER TABLE ONLY public.tbl_estudiante_grupo
    ADD CONSTRAINT tbl_estudiante_grupo_pkey PRIMARY KEY (id_estudiante_grupo);
ALTER TABLE ONLY public.tbl_estudiantes
    ADD CONSTRAINT tbl_estudiantes_pkey PRIMARY KEY (id_carnet_estudiante);
ALTER TABLE ONLY public.tbl_grupos
    ADD CONSTRAINT tbl_grupos_pkey PRIMARY KEY (id_grupo);
ALTER TABLE ONLY public.tbl_historial
    ADD CONSTRAINT tbl_historial_pkey PRIMARY KEY (id_historial);
ALTER TABLE ONLY public.tbl_historial_reserva
    ADD CONSTRAINT tbl_historial_reserva_pkey PRIMARY KEY (id_historial);
ALTER TABLE ONLY public.tbl_horario_ordinario
    ADD CONSTRAINT tbl_horario_ordinario_pkey PRIMARY KEY (id_horario);
ALTER TABLE ONLY public.tbl_motivo
    ADD CONSTRAINT tbl_motivo_pkey PRIMARY KEY (id_motivo);
ALTER TABLE ONLY public.tbl_notificacion_estudiante
    ADD CONSTRAINT tbl_notificacion_estudiante_pkey PRIMARY KEY (id_notificacion);
ALTER TABLE ONLY public.tbl_perfil
    ADD CONSTRAINT tbl_perfil_correo_key UNIQUE (correo);
ALTER TABLE ONLY public.tbl_perfil
    ADD CONSTRAINT tbl_perfil_pkey PRIMARY KEY (id_perfil);
ALTER TABLE ONLY public.tbl_perfil
    ADD CONSTRAINT tbl_perfil_telefono_key UNIQUE (telefono);
ALTER TABLE ONLY public.tbl_prioridades
    ADD CONSTRAINT tbl_prioridades_pkey PRIMARY KEY (id_prioridad);
ALTER TABLE ONLY public.tbl_recursos
    ADD CONSTRAINT tbl_recursos_nombre_key UNIQUE (nombre);
ALTER TABLE ONLY public.tbl_recursos
    ADD CONSTRAINT tbl_recursos_pkey PRIMARY KEY (id_recurso);
ALTER TABLE ONLY public.tbl_reporte
    ADD CONSTRAINT tbl_reporte_pkey PRIMARY KEY (id_reporte);
ALTER TABLE ONLY public.tbl_rol
    ADD CONSTRAINT tbl_rol_pkey PRIMARY KEY (id_rol);
ALTER TABLE ONLY public.tbl_rol
    ADD CONSTRAINT tbl_rol_rol_key UNIQUE (rol);
ALTER TABLE ONLY public.tbl_solicitud_reserva
    ADD CONSTRAINT tbl_solicitud_reserva_pkey PRIMARY KEY (id_solicitud);
ALTER TABLE ONLY public.tbl_ubicacion
    ADD CONSTRAINT tbl_ubicacion_nombre_key UNIQUE (nombre);
ALTER TABLE ONLY public.tbl_ubicacion
    ADD CONSTRAINT tbl_ubicacion_pkey PRIMARY KEY (id_ubicacion);
ALTER TABLE ONLY public.tbl_usuarios
    ADD CONSTRAINT tbl_usuarios_pkey PRIMARY KEY (carnet_usuario);
ALTER TABLE ONLY public.tbl_estudiante_grupo
    ADD CONSTRAINT uq_estudiante_grupo UNIQUE (id_grupo, id_carnet_estudiante);
ALTER TABLE ONLY public.tbl_grupos
    ADD CONSTRAINT uq_grupo_asignatura UNIQUE (codigo_asignatura, grupo);
ALTER TABLE ONLY public.tbl_historial_reserva
    ADD CONSTRAINT uq_historial_solicitud UNIQUE (id_solicitud);
ALTER TABLE ONLY public.tbl_solicitud_reserva
    ADD CONSTRAINT uq_solicitud_datos UNIQUE (id_solicitud, carnet_usuario, id_grupo, fecha, hora_inicio, hora_fin, id_espacio);
ALTER TABLE ONLY public.tbl_asignatura
    ADD CONSTRAINT fk_asignatura_carrera FOREIGN KEY (codigo_carrera) REFERENCES public.tbl_carrera(codigo_carrera);
ALTER TABLE ONLY public.tbl_bloqueo_temporal
    ADD CONSTRAINT fk_bloqueo_espacio FOREIGN KEY (id_espacio) REFERENCES public.tbl_espacios(id_espacio);
ALTER TABLE ONLY public.tbl_bloqueo_temporal
    ADD CONSTRAINT fk_bloqueo_usuario FOREIGN KEY (carnet_usuario) REFERENCES public.tbl_usuarios(carnet_usuario);
ALTER TABLE ONLY public.tbl_categoria_espacio
    ADD CONSTRAINT fk_catespacio_categoria FOREIGN KEY (id_categoria) REFERENCES public.tbl_categoria(id_categoria);
ALTER TABLE ONLY public.tbl_categoria_espacio
    ADD CONSTRAINT fk_catespacio_espacio FOREIGN KEY (id_espacio) REFERENCES public.tbl_espacios(id_espacio);
ALTER TABLE ONLY public.tbl_disponibilidad_espacio
    ADD CONSTRAINT fk_disponibilidad_espacio FOREIGN KEY (id_espacio) REFERENCES public.tbl_espacios(id_espacio);
ALTER TABLE ONLY public.tbl_espacio_recurso
    ADD CONSTRAINT fk_espaciorecurso_espacio FOREIGN KEY (id_espacio) REFERENCES public.tbl_espacios(id_espacio);
ALTER TABLE ONLY public.tbl_espacio_recurso
    ADD CONSTRAINT fk_espaciorecurso_recurso FOREIGN KEY (id_recurso) REFERENCES public.tbl_recursos(id_recurso);
ALTER TABLE ONLY public.tbl_espacios
    ADD CONSTRAINT fk_espacios_ubicacion FOREIGN KEY (id_ubicacion) REFERENCES public.tbl_ubicacion(id_ubicacion);
ALTER TABLE ONLY public.tbl_espacios
    ADD CONSTRAINT fk_espacios_usuario FOREIGN KEY (carnet_usuario) REFERENCES public.tbl_usuarios(carnet_usuario);
ALTER TABLE ONLY public.tbl_estudiante_grupo
    ADD CONSTRAINT fk_estgrupo_estudiante FOREIGN KEY (id_carnet_estudiante) REFERENCES public.tbl_estudiantes(id_carnet_estudiante);
ALTER TABLE ONLY public.tbl_estudiante_grupo
    ADD CONSTRAINT fk_estgrupo_grupo FOREIGN KEY (id_grupo) REFERENCES public.tbl_grupos(id_grupo);
ALTER TABLE ONLY public.tbl_estudiantes
    ADD CONSTRAINT fk_estudiantes_carrera FOREIGN KEY (codigo_carrera) REFERENCES public.tbl_carrera(codigo_carrera);
ALTER TABLE ONLY public.tbl_grupos
    ADD CONSTRAINT fk_grupos_asignatura FOREIGN KEY (codigo_asignatura) REFERENCES public.tbl_asignatura(codigo_asignatura);
ALTER TABLE ONLY public.tbl_grupos
    ADD CONSTRAINT fk_grupos_docente FOREIGN KEY (carnet_usuario) REFERENCES public.tbl_usuarios(carnet_usuario);
ALTER TABLE ONLY public.tbl_historial
    ADD CONSTRAINT fk_historial_solicitud FOREIGN KEY (id_solicitud) REFERENCES public.tbl_solicitud_reserva(id_solicitud);
ALTER TABLE ONLY public.tbl_historial_reserva
    ADD CONSTRAINT fk_historial_solicitud FOREIGN KEY (id_solicitud, carnet_usuario, id_grupo, fecha, hora_inicio, hora_fin, id_espacio) REFERENCES public.tbl_solicitud_reserva(id_solicitud, carnet_usuario, id_grupo, fecha, hora_inicio, hora_fin, id_espacio);
ALTER TABLE ONLY public.tbl_historial
    ADD CONSTRAINT fk_historial_usuario FOREIGN KEY (carnet_usuario) REFERENCES public.tbl_usuarios(carnet_usuario);
ALTER TABLE ONLY public.tbl_horario_ordinario
    ADD CONSTRAINT fk_horario_espacio FOREIGN KEY (id_espacio) REFERENCES public.tbl_espacios(id_espacio);
ALTER TABLE ONLY public.tbl_horario_ordinario
    ADD CONSTRAINT fk_horario_grupo FOREIGN KEY (id_grupo) REFERENCES public.tbl_grupos(id_grupo);
ALTER TABLE ONLY public.tbl_motivo
    ADD CONSTRAINT fk_motivo_prioridad FOREIGN KEY (id_prioridad) REFERENCES public.tbl_prioridades(id_prioridad);
ALTER TABLE ONLY public.tbl_recursos
    ADD CONSTRAINT fk_recursos_categoria FOREIGN KEY (id_categoria) REFERENCES public.tbl_categoria(id_categoria);
ALTER TABLE ONLY public.tbl_reporte
    ADD CONSTRAINT fk_reporte_espacio FOREIGN KEY (id_espacio) REFERENCES public.tbl_espacios(id_espacio);
ALTER TABLE ONLY public.tbl_reporte
    ADD CONSTRAINT fk_reporte_usuario FOREIGN KEY (carnet_usuario) REFERENCES public.tbl_usuarios(carnet_usuario);
ALTER TABLE ONLY public.tbl_solicitud_reserva
    ADD CONSTRAINT fk_solicitud_espacio FOREIGN KEY (id_espacio) REFERENCES public.tbl_espacios(id_espacio);
ALTER TABLE ONLY public.tbl_solicitud_reserva
    ADD CONSTRAINT fk_solicitud_grupo FOREIGN KEY (id_grupo) REFERENCES public.tbl_grupos(id_grupo);
ALTER TABLE ONLY public.tbl_solicitud_reserva
    ADD CONSTRAINT fk_solicitud_motivo FOREIGN KEY (id_motivo) REFERENCES public.tbl_motivo(id_motivo);
ALTER TABLE ONLY public.tbl_solicitud_reserva
    ADD CONSTRAINT fk_solicitud_usuario FOREIGN KEY (carnet_usuario) REFERENCES public.tbl_usuarios(carnet_usuario);
ALTER TABLE ONLY public.tbl_usuarios
    ADD CONSTRAINT fk_usuarios_estudiante FOREIGN KEY (carnet_estudiante_vinculado) REFERENCES public.tbl_estudiantes(id_carnet_estudiante);
ALTER TABLE ONLY public.tbl_usuarios
    ADD CONSTRAINT fk_usuarios_perfil FOREIGN KEY (id_perfil) REFERENCES public.tbl_perfil(id_perfil);
ALTER TABLE ONLY public.tbl_usuarios
    ADD CONSTRAINT fk_usuarios_rol FOREIGN KEY (id_rol) REFERENCES public.tbl_rol(id_rol);
ALTER TABLE ONLY public.tbl_notificacion_estudiante
    ADD CONSTRAINT tbl_notificacion_estudiante_id_carnet_estudiante_fkey FOREIGN KEY (id_carnet_estudiante) REFERENCES public.tbl_estudiantes(id_carnet_estudiante) ON DELETE CASCADE;
ALTER TABLE ONLY public.tbl_notificacion_estudiante
    ADD CONSTRAINT tbl_notificacion_estudiante_id_solicitud_fkey FOREIGN KEY (id_solicitud) REFERENCES public.tbl_solicitud_reserva(id_solicitud) ON DELETE SET NULL;
ALTER TABLE ONLY public.tbl_reporte
    ADD CONSTRAINT tbl_reporte_carnet_resolutor_fkey FOREIGN KEY (carnet_resolutor) REFERENCES public.tbl_usuarios(carnet_usuario);
```

## Localización de información
- Responsable de solicitud: tbl_solicitud_reserva.carnet_usuario. Encargado asignado: tbl_espacios.carnet_usuario. Autor de acción: tbl_historial.carnet_usuario.
- Estado y fecha de práctica: tbl_solicitud_reserva.estado y fecha. Fecha de acción: tbl_historial.fecha_hora.
- La restricción ex_reserva_aprobada_espacio_piloto evita intervalos aprobados superpuestos por espacio.
- Consultar `v_solicitudes_detalle` para los datos asociados. No consultar ni exponer credenciales en pruebas.