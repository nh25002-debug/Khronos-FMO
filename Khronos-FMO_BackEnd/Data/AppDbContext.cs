using Microsoft.EntityFrameworkCore;
using Khronos.Models;
namespace Khronos.Data;
public class AppDbContext(DbContextOptions<AppDbContext> options) : DbContext(options)
{
    public DbSet<AsignaturaModel> Asignatura => Set<AsignaturaModel>();
    public DbSet<BloqueoTemporalModel> BloqueoTemporal => Set<BloqueoTemporalModel>();
    public DbSet<CarreraModel> Carrera => Set<CarreraModel>();
    public DbSet<CategoriaModel> Categoria => Set<CategoriaModel>();
    public DbSet<CategoriaEspacioModel> CategoriaEspacio => Set<CategoriaEspacioModel>();
    public DbSet<DisponibilidadEspacioModel> DisponibilidadEspacio => Set<DisponibilidadEspacioModel>();
    public DbSet<EspacioRecursoModel> EspacioRecurso => Set<EspacioRecursoModel>();
    public DbSet<EspaciosModel> Espacios => Set<EspaciosModel>();
    public DbSet<EstudianteGrupoModel> EstudianteGrupo => Set<EstudianteGrupoModel>();
    public DbSet<EstudiantesModel> Estudiantes => Set<EstudiantesModel>();
    public DbSet<GruposModel> Grupos => Set<GruposModel>();
    public DbSet<HistorialModel> Historial => Set<HistorialModel>();
    public DbSet<HistorialReservaModel> HistorialReserva => Set<HistorialReservaModel>();
    public DbSet<HorarioOrdinarioModel> HorarioOrdinario => Set<HorarioOrdinarioModel>();
    public DbSet<MotivoModel> Motivo => Set<MotivoModel>();
    public DbSet<PerfilModel> Perfil => Set<PerfilModel>();
    public DbSet<PrioridadesModel> Prioridades => Set<PrioridadesModel>();
    public DbSet<RecursosModel> Recursos => Set<RecursosModel>();
    public DbSet<ReporteModel> Reporte => Set<ReporteModel>();
    public DbSet<RolModel> Rol => Set<RolModel>();
    public DbSet<SolicitudReservaModel> SolicitudReserva => Set<SolicitudReservaModel>();
    public DbSet<UbicacionModel> Ubicacion => Set<UbicacionModel>();
    public DbSet<UsuariosModel> Usuarios => Set<UsuariosModel>();
    public DbSet<NotificacionEstudianteModel> Notificaciones => Set<NotificacionEstudianteModel>();
    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<AsignaturaModel>(entity =>
        {
            entity.ToTable("tbl_asignatura", "public");
            entity.HasKey(e => e.CodigoAsignatura);
            entity.Property(e => e.CodigoAsignatura).HasColumnName("codigo_asignatura").IsRequired().ValueGeneratedNever();
            entity.Property(e => e.Nombre).HasColumnName("nombre");
            entity.Property(e => e.CodigoCarrera).HasColumnName("codigo_carrera");
            entity.HasOne(e => e.RefCarreraAsignaturaCarrera).WithMany(e => e.ListaAsignaturaAsignaturaCarrera).HasForeignKey(e => e.CodigoCarrera).HasPrincipalKey(e => e.CodigoCarrera).OnDelete(DeleteBehavior.NoAction);
        });
        modelBuilder.Entity<BloqueoTemporalModel>(entity =>
        {
            entity.ToTable("tbl_bloqueo_temporal", "public");
            entity.HasKey(e => e.IdBloqueo);
            entity.Property(e => e.IdBloqueo).HasColumnName("id_bloqueo").IsRequired().ValueGeneratedOnAdd();
            entity.Property(e => e.IdEspacio).HasColumnName("id_espacio").IsRequired();
            entity.Property(e => e.CarnetUsuario).HasColumnName("carnet_usuario").IsRequired();
            entity.Property(e => e.Fecha).HasColumnName("fecha").IsRequired();
            entity.Property(e => e.HoraInicio).HasColumnName("hora_inicio").IsRequired();
            entity.Property(e => e.HoraFin).HasColumnName("hora_fin").IsRequired();
            entity.Property(e => e.Motivo).HasColumnName("motivo").IsRequired();
            entity.Property(e => e.FechaRegistro).HasColumnName("fecha_registro").IsRequired().HasDefaultValueSql("CURRENT_TIMESTAMP");
            entity.HasOne(e => e.RefEspaciosBloqueoEspacio).WithMany(e => e.ListaBloqueoTemporalBloqueoEspacio).HasForeignKey(e => e.IdEspacio).HasPrincipalKey(e => e.IdEspacio).OnDelete(DeleteBehavior.NoAction);
            entity.HasOne(e => e.RefUsuariosBloqueoUsuario).WithMany(e => e.ListaBloqueoTemporalBloqueoUsuario).HasForeignKey(e => e.CarnetUsuario).HasPrincipalKey(e => e.CarnetUsuario).OnDelete(DeleteBehavior.NoAction);
        });
        modelBuilder.Entity<CarreraModel>(entity =>
        {
            entity.ToTable("tbl_carrera", "public");
            entity.HasKey(e => e.IdCarrera);
            entity.Property(e => e.IdCarrera).HasColumnName("id_carrera").IsRequired().ValueGeneratedOnAdd();
            entity.Property(e => e.CodigoCarrera).HasColumnName("codigo_carrera").IsRequired();
            entity.Property(e => e.Nombre).HasColumnName("nombre");
        });
        modelBuilder.Entity<CategoriaModel>(entity =>
        {
            entity.ToTable("tbl_categoria", "public");
            entity.HasKey(e => e.IdCategoria);
            entity.Property(e => e.IdCategoria).HasColumnName("id_categoria").IsRequired().ValueGeneratedOnAdd();
            entity.Property(e => e.Nombre).HasColumnName("nombre");
            entity.Property(e => e.Descripcion).HasColumnName("descripcion");
        });
        modelBuilder.Entity<CategoriaEspacioModel>(entity =>
        {
            entity.ToTable("tbl_categoria_espacio", "public");
            entity.HasKey(e => e.IdCategoriaEspacio);
            entity.Property(e => e.IdCategoriaEspacio).HasColumnName("id_categoria_espacio").IsRequired().ValueGeneratedOnAdd();
            entity.Property(e => e.IdCategoria).HasColumnName("id_categoria").IsRequired();
            entity.Property(e => e.IdEspacio).HasColumnName("id_espacio").IsRequired();
            entity.Property(e => e.Categoria).HasColumnName("categoria").IsRequired();
            entity.HasOne(e => e.RefCategoriaCatespacioCategoria).WithMany(e => e.ListaCategoriaEspacioCatespacioCategoria).HasForeignKey(e => e.IdCategoria).HasPrincipalKey(e => e.IdCategoria).OnDelete(DeleteBehavior.NoAction);
            entity.HasOne(e => e.RefEspaciosCatespacioEspacio).WithMany(e => e.ListaCategoriaEspacioCatespacioEspacio).HasForeignKey(e => e.IdEspacio).HasPrincipalKey(e => e.IdEspacio).OnDelete(DeleteBehavior.NoAction);
        });
        modelBuilder.Entity<DisponibilidadEspacioModel>(entity =>
        {
            entity.ToTable("tbl_disponibilidad_espacio", "public");
            entity.HasKey(e => e.IdDisponibilidad);
            entity.Property(e => e.IdDisponibilidad).HasColumnName("id_disponibilidad").IsRequired().ValueGeneratedOnAdd();
            entity.Property(e => e.IdEspacio).HasColumnName("id_espacio").IsRequired();
            entity.Property(e => e.Horario).HasColumnName("horario");
            entity.Property(e => e.Estado).HasColumnName("estado").IsRequired();
            entity.HasOne(e => e.RefEspaciosDisponibilidadEspacio).WithMany(e => e.ListaDisponibilidadEspacioDisponibilidadEspacio).HasForeignKey(e => e.IdEspacio).HasPrincipalKey(e => e.IdEspacio).OnDelete(DeleteBehavior.NoAction);
        });
        modelBuilder.Entity<EspacioRecursoModel>(entity =>
        {
            entity.ToTable("tbl_espacio_recurso", "public");
            entity.HasKey(e => e.IdEspacioRecurso);
            entity.Property(e => e.IdEspacioRecurso).HasColumnName("id_espacio_recurso").IsRequired().ValueGeneratedOnAdd();
            entity.Property(e => e.IdEspacio).HasColumnName("id_espacio").IsRequired();
            entity.Property(e => e.IdRecurso).HasColumnName("id_recurso").IsRequired();
            entity.Property(e => e.Cantidad).HasColumnName("cantidad");
            entity.HasOne(e => e.RefEspaciosEspaciorecursoEspacio).WithMany(e => e.ListaEspacioRecursoEspaciorecursoEspacio).HasForeignKey(e => e.IdEspacio).HasPrincipalKey(e => e.IdEspacio).OnDelete(DeleteBehavior.NoAction);
            entity.HasOne(e => e.RefRecursosEspaciorecursoRecurso).WithMany(e => e.ListaEspacioRecursoEspaciorecursoRecurso).HasForeignKey(e => e.IdRecurso).HasPrincipalKey(e => e.IdRecurso).OnDelete(DeleteBehavior.NoAction);
        });
        modelBuilder.Entity<EspaciosModel>(entity =>
        {
            entity.ToTable("tbl_espacios", "public");
            entity.HasKey(e => e.IdEspacio);
            entity.Property(e => e.IdEspacio).HasColumnName("id_espacio").IsRequired().ValueGeneratedOnAdd();
            entity.Property(e => e.NombreEspacio).HasColumnName("nombre_espacio");
            entity.Property(e => e.IdUbicacion).HasColumnName("id_ubicacion");
            entity.Property(e => e.Capacidad).HasColumnName("capacidad");
            entity.Property(e => e.DiasAnticipacion).HasColumnName("dias_anticipacion");
            entity.Property(e => e.CarnetUsuario).HasColumnName("carnet_usuario");
            entity.Property(e => e.Estado).HasColumnName("estado");
            entity.HasOne(e => e.RefUbicacionEspaciosUbicacion).WithMany(e => e.ListaEspaciosEspaciosUbicacion).HasForeignKey(e => e.IdUbicacion).HasPrincipalKey(e => e.IdUbicacion).OnDelete(DeleteBehavior.NoAction);
            entity.HasOne(e => e.RefUsuariosEspaciosUsuario).WithMany(e => e.ListaEspaciosEspaciosUsuario).HasForeignKey(e => e.CarnetUsuario).HasPrincipalKey(e => e.CarnetUsuario).OnDelete(DeleteBehavior.NoAction);
        });
        modelBuilder.Entity<EstudianteGrupoModel>(entity =>
        {
            entity.ToTable("tbl_estudiante_grupo", "public");
            entity.HasKey(e => e.IdEstudianteGrupo);
            entity.Property(e => e.IdEstudianteGrupo).HasColumnName("id_estudiante_grupo").IsRequired().ValueGeneratedOnAdd();
            entity.Property(e => e.IdGrupo).HasColumnName("id_grupo").IsRequired();
            entity.Property(e => e.IdCarnetEstudiante).HasColumnName("id_carnet_estudiante").IsRequired();
            entity.HasOne(e => e.RefEstudiantesEstgrupoEstudiante).WithMany(e => e.ListaEstudianteGrupoEstgrupoEstudiante).HasForeignKey(e => e.IdCarnetEstudiante).HasPrincipalKey(e => e.IdCarnetEstudiante).OnDelete(DeleteBehavior.NoAction);
            entity.HasOne(e => e.RefGruposEstgrupoGrupo).WithMany(e => e.ListaEstudianteGrupoEstgrupoGrupo).HasForeignKey(e => e.IdGrupo).HasPrincipalKey(e => e.IdGrupo).OnDelete(DeleteBehavior.NoAction);
        });
        modelBuilder.Entity<EstudiantesModel>(entity =>
        {
            entity.ToTable("tbl_estudiantes", "public");
            entity.HasKey(e => e.IdCarnetEstudiante);
            entity.Property(e => e.IdCarnetEstudiante).HasColumnName("id_carnet_estudiante").IsRequired().ValueGeneratedNever();
            entity.Property(e => e.Nombre).HasColumnName("nombre").IsRequired();
            entity.Property(e => e.Apellido).HasColumnName("apellido").IsRequired();
            entity.Property(e => e.Correo).HasColumnName("correo").IsRequired();
            entity.Property(e => e.CodigoCarrera).HasColumnName("codigo_carrera").IsRequired();
            entity.HasOne(e => e.RefCarreraEstudiantesCarrera).WithMany(e => e.ListaEstudiantesEstudiantesCarrera).HasForeignKey(e => e.CodigoCarrera).HasPrincipalKey(e => e.CodigoCarrera).OnDelete(DeleteBehavior.NoAction);
        });
        modelBuilder.Entity<GruposModel>(entity =>
        {
            entity.ToTable("tbl_grupos", "public");
            entity.HasKey(e => e.IdGrupo);
            entity.Property(e => e.IdGrupo).HasColumnName("id_grupo").IsRequired().ValueGeneratedOnAdd();
            entity.Property(e => e.Grupo).HasColumnName("grupo");
            entity.Property(e => e.CantidadEstudiantes).HasColumnName("cantidad_estudiantes");
            entity.Property(e => e.CodigoAsignatura).HasColumnName("codigo_asignatura").IsRequired();
            entity.Property(e => e.CarnetUsuario).HasColumnName("carnet_usuario").IsRequired();
            entity.HasOne(e => e.RefAsignaturaGruposAsignatura).WithMany(e => e.ListaGruposGruposAsignatura).HasForeignKey(e => e.CodigoAsignatura).HasPrincipalKey(e => e.CodigoAsignatura).OnDelete(DeleteBehavior.NoAction);
            entity.HasOne(e => e.RefUsuariosGruposDocente).WithMany(e => e.ListaGruposGruposDocente).HasForeignKey(e => e.CarnetUsuario).HasPrincipalKey(e => e.CarnetUsuario).OnDelete(DeleteBehavior.NoAction);
        });
        modelBuilder.Entity<HistorialModel>(entity =>
        {
            entity.ToTable("tbl_historial", "public");
            entity.HasKey(e => e.IdHistorial);
            entity.Property(e => e.IdHistorial).HasColumnName("id_historial").IsRequired().ValueGeneratedOnAdd();
            entity.Property(e => e.Fecha).HasColumnName("fecha");
            entity.Property(e => e.FechaHora).HasColumnName("fecha_hora").IsRequired().HasDefaultValueSql("CURRENT_TIMESTAMP");
            entity.Property(e => e.Donde).HasColumnName("donde");
            entity.Property(e => e.Modificacion).HasColumnName("modificacion");
            entity.Property(e => e.Motivo).HasColumnName("motivo");
            entity.Property(e => e.CarnetUsuario).HasColumnName("carnet_usuario");
            entity.Property(e => e.IdSolicitud).HasColumnName("id_solicitud");
            entity.HasOne(e => e.RefSolicitudReservaHistorialSolicitud).WithMany(e => e.ListaHistorialHistorialSolicitud).HasForeignKey(e => e.IdSolicitud).HasPrincipalKey(e => e.IdSolicitud).OnDelete(DeleteBehavior.NoAction);
            entity.HasOne(e => e.RefUsuariosHistorialUsuario).WithMany(e => e.ListaHistorialHistorialUsuario).HasForeignKey(e => e.CarnetUsuario).HasPrincipalKey(e => e.CarnetUsuario).OnDelete(DeleteBehavior.NoAction);
        });
        modelBuilder.Entity<HistorialReservaModel>(entity =>
        {
            entity.ToTable("tbl_historial_reserva", "public");
            entity.HasKey(e => e.IdHistorial);
            entity.Property(e => e.IdHistorial).HasColumnName("id_historial").IsRequired().ValueGeneratedOnAdd();
            entity.Property(e => e.IdSolicitud).HasColumnName("id_solicitud").IsRequired();
            entity.Property(e => e.CarnetUsuario).HasColumnName("carnet_usuario").IsRequired();
            entity.Property(e => e.IdGrupo).HasColumnName("id_grupo").IsRequired();
            entity.Property(e => e.Fecha).HasColumnName("fecha").IsRequired();
            entity.Property(e => e.HoraInicio).HasColumnName("hora_inicio").IsRequired();
            entity.Property(e => e.AsistenciaSolicitante).HasColumnName("asistencia_solicitante");
            entity.Property(e => e.HoraFin).HasColumnName("hora_fin").IsRequired();
            entity.Property(e => e.IdEspacio).HasColumnName("id_espacio").IsRequired();
            entity.Property(e => e.FechaResolucion).HasColumnName("fecha_resolucion").IsRequired().HasDefaultValueSql("CURRENT_TIMESTAMP");
            entity.Property(e => e.Estado).HasColumnName("estado").IsRequired();
            entity.HasOne(e => e.RefSolicitudReservaHistorialSolicitud).WithMany(e => e.ListaHistorialReservaHistorialSolicitud).HasForeignKey(e => new { e.IdSolicitud, e.CarnetUsuario, e.IdGrupo, e.Fecha, e.HoraInicio, e.HoraFin, e.IdEspacio }).HasPrincipalKey(e => new { e.IdSolicitud, e.CarnetUsuario, e.IdGrupo, e.Fecha, e.HoraInicio, e.HoraFin, e.IdEspacio }).OnDelete(DeleteBehavior.NoAction);
        });
        modelBuilder.Entity<HorarioOrdinarioModel>(entity =>
        {
            entity.ToTable("tbl_horario_ordinario", "public");
            entity.HasKey(e => e.IdHorario);
            entity.Property(e => e.IdHorario).HasColumnName("id_horario").IsRequired().ValueGeneratedOnAdd();
            entity.Property(e => e.IdEspacio).HasColumnName("id_espacio").IsRequired();
            entity.Property(e => e.IdGrupo).HasColumnName("id_grupo").IsRequired();
            entity.Property(e => e.DiaSemana).HasColumnName("dia_semana").IsRequired();
            entity.Property(e => e.HoraInicio).HasColumnName("hora_inicio").IsRequired();
            entity.Property(e => e.HoraFinalizacion).HasColumnName("hora_finalizacion").IsRequired();
            entity.Property(e => e.FechaInicioVigencia).HasColumnName("fecha_inicio_vigencia").IsRequired();
            entity.Property(e => e.FechaFinVigencia).HasColumnName("fecha_fin_vigencia").IsRequired();
            entity.HasOne(e => e.RefEspaciosHorarioEspacio).WithMany(e => e.ListaHorarioOrdinarioHorarioEspacio).HasForeignKey(e => e.IdEspacio).HasPrincipalKey(e => e.IdEspacio).OnDelete(DeleteBehavior.NoAction);
            entity.HasOne(e => e.RefGruposHorarioGrupo).WithMany(e => e.ListaHorarioOrdinarioHorarioGrupo).HasForeignKey(e => e.IdGrupo).HasPrincipalKey(e => e.IdGrupo).OnDelete(DeleteBehavior.NoAction);
        });
        modelBuilder.Entity<MotivoModel>(entity =>
        {
            entity.ToTable("tbl_motivo", "public");
            entity.HasKey(e => e.IdMotivo);
            entity.Property(e => e.IdMotivo).HasColumnName("id_motivo").IsRequired().ValueGeneratedOnAdd();
            entity.Property(e => e.Motivo).HasColumnName("motivo");
            entity.Property(e => e.IdPrioridad).HasColumnName("id_prioridad").IsRequired();
            entity.HasOne(e => e.RefPrioridadesMotivoPrioridad).WithMany(e => e.ListaMotivoMotivoPrioridad).HasForeignKey(e => e.IdPrioridad).HasPrincipalKey(e => e.IdPrioridad).OnDelete(DeleteBehavior.NoAction);
        });
        modelBuilder.Entity<PerfilModel>(entity =>
        {
            entity.ToTable("tbl_perfil", "public");
            entity.HasKey(e => e.IdPerfil);
            entity.Property(e => e.IdPerfil).HasColumnName("id_perfil").IsRequired().ValueGeneratedOnAdd();
            entity.Property(e => e.Nombre).HasColumnName("nombre").IsRequired();
            entity.Property(e => e.Apellido).HasColumnName("apellido").IsRequired();
            entity.Property(e => e.Correo).HasColumnName("correo").IsRequired();
            entity.Property(e => e.Telefono).HasColumnName("telefono").IsRequired();
        });
        modelBuilder.Entity<PrioridadesModel>(entity =>
        {
            entity.ToTable("tbl_prioridades", "public");
            entity.HasKey(e => e.IdPrioridad);
            entity.Property(e => e.IdPrioridad).HasColumnName("id_prioridad").IsRequired().ValueGeneratedOnAdd();
            entity.Property(e => e.Nombre).HasColumnName("nombre");
            entity.Property(e => e.NivelDePrioridad).HasColumnName("nivel_de_prioridad");
        });
        modelBuilder.Entity<RecursosModel>(entity =>
        {
            entity.ToTable("tbl_recursos", "public");
            entity.HasKey(e => e.IdRecurso);
            entity.Property(e => e.IdRecurso).HasColumnName("id_recurso").IsRequired().ValueGeneratedOnAdd();
            entity.Property(e => e.Nombre).HasColumnName("nombre");
            entity.Property(e => e.IdCategoria).HasColumnName("id_categoria");
            entity.Property(e => e.TipoRecurso).HasColumnName("tipo_recurso");
            entity.HasOne(e => e.RefCategoriaRecursosCategoria).WithMany(e => e.ListaRecursosRecursosCategoria).HasForeignKey(e => e.IdCategoria).HasPrincipalKey(e => e.IdCategoria).OnDelete(DeleteBehavior.NoAction);
        });
        modelBuilder.Entity<ReporteModel>(entity =>
        {
            entity.ToTable("tbl_reporte", "public");
            entity.HasKey(e => e.IdReporte);
            entity.Property(e => e.IdReporte).HasColumnName("id_reporte").IsRequired().ValueGeneratedOnAdd();
            entity.Property(e => e.IdEspacio).HasColumnName("id_espacio").IsRequired();
            entity.Property(e => e.FechaHora).HasColumnName("fecha_hora").IsRequired().HasDefaultValueSql("CURRENT_TIMESTAMP");
            entity.Property(e => e.CarnetUsuario).HasColumnName("carnet_usuario").IsRequired();
            entity.Property(e => e.Descripcion).HasColumnName("descripcion").IsRequired();
            entity.Property(e => e.Evidencia).HasColumnName("evidencia");
            entity.Property(e => e.Estado).HasColumnName("estado").IsRequired().HasDefaultValueSql("'PENDIENTE'");
            entity.Property(e => e.FechaResolucion).HasColumnName("fecha_resolucion");
            entity.Property(e => e.Resolucion).HasColumnName("resolucion");
            entity.Property(e => e.CarnetResolutor).HasColumnName("carnet_resolutor");
            entity.HasOne(e => e.RefEspaciosReporteEspacio).WithMany(e => e.ListaReporteReporteEspacio).HasForeignKey(e => e.IdEspacio).HasPrincipalKey(e => e.IdEspacio).OnDelete(DeleteBehavior.NoAction);
            entity.HasOne(e => e.RefUsuariosReporteUsuario).WithMany(e => e.ListaReporteReporteUsuario).HasForeignKey(e => e.CarnetUsuario).HasPrincipalKey(e => e.CarnetUsuario).OnDelete(DeleteBehavior.NoAction);
            entity.HasOne(e => e.RefUsuariosTblReporteCarnetResolutor).WithMany(e => e.ListaReporteTblReporteCarnetResolutor).HasForeignKey(e => e.CarnetResolutor).HasPrincipalKey(e => e.CarnetUsuario).OnDelete(DeleteBehavior.NoAction);
        });
        modelBuilder.Entity<RolModel>(entity =>
        {
            entity.ToTable("tbl_rol", "public");
            entity.HasKey(e => e.IdRol);
            entity.Property(e => e.IdRol).HasColumnName("id_rol").IsRequired().ValueGeneratedOnAdd();
            entity.Property(e => e.Rol).HasColumnName("rol").IsRequired();
            entity.Property(e => e.NivelAutorizacion).HasColumnName("nivel_autorizacion");
        });
        modelBuilder.Entity<SolicitudReservaModel>(entity =>
        {
            entity.ToTable("tbl_solicitud_reserva", "public");
            entity.HasKey(e => e.IdSolicitud);
            entity.Property(e => e.IdSolicitud).HasColumnName("id_solicitud").IsRequired().ValueGeneratedOnAdd();
            entity.Property(e => e.CarnetUsuario).HasColumnName("carnet_usuario").IsRequired();
            entity.Property(e => e.Fecha).HasColumnName("fecha").IsRequired();
            entity.Property(e => e.HoraInicio).HasColumnName("hora_inicio").IsRequired();
            entity.Property(e => e.HoraFin).HasColumnName("hora_fin").IsRequired();
            entity.Property(e => e.IdEspacio).HasColumnName("id_espacio").IsRequired();
            entity.Property(e => e.IdMotivo).HasColumnName("id_motivo").IsRequired();
            entity.Property(e => e.TipoSolicitud).HasColumnName("tipo_solicitud").HasMaxLength(20);
            entity.Property(e => e.Justificacion).HasColumnName("justificacion");
            entity.Property(e => e.RecursosRequeridos).HasColumnName("recursos_requeridos");
            entity.Property(e => e.FechaSolicitud).HasColumnName("fecha_solicitud").IsRequired().HasDefaultValueSql("CURRENT_TIMESTAMP");
            entity.Property(e => e.Estado).HasColumnName("estado").IsRequired().HasDefaultValueSql("'PENDIENTE'");
            entity.Property(e => e.IdGrupo).HasColumnName("id_grupo").IsRequired();
            entity.HasOne(e => e.RefEspaciosSolicitudEspacio).WithMany(e => e.ListaSolicitudReservaSolicitudEspacio).HasForeignKey(e => e.IdEspacio).HasPrincipalKey(e => e.IdEspacio).OnDelete(DeleteBehavior.NoAction);
            entity.HasOne(e => e.RefGruposSolicitudGrupo).WithMany(e => e.ListaSolicitudReservaSolicitudGrupo).HasForeignKey(e => e.IdGrupo).HasPrincipalKey(e => e.IdGrupo).OnDelete(DeleteBehavior.NoAction);
            entity.HasOne(e => e.RefMotivoSolicitudMotivo).WithMany(e => e.ListaSolicitudReservaSolicitudMotivo).HasForeignKey(e => e.IdMotivo).HasPrincipalKey(e => e.IdMotivo).OnDelete(DeleteBehavior.NoAction);
            entity.HasOne(e => e.RefUsuariosSolicitudUsuario).WithMany(e => e.ListaSolicitudReservaSolicitudUsuario).HasForeignKey(e => e.CarnetUsuario).HasPrincipalKey(e => e.CarnetUsuario).OnDelete(DeleteBehavior.NoAction);
        });
        modelBuilder.Entity<UbicacionModel>(entity =>
        {
            entity.ToTable("tbl_ubicacion", "public");
            entity.HasKey(e => e.IdUbicacion);
            entity.Property(e => e.IdUbicacion).HasColumnName("id_ubicacion").IsRequired().ValueGeneratedOnAdd();
            entity.Property(e => e.Nombre).HasColumnName("nombre");
        });
        modelBuilder.Entity<NotificacionEstudianteModel>(entity =>
        {
            entity.ToTable("tbl_notificacion_estudiante", "public");
            entity.HasKey(e => e.IdNotificacion);
            entity.Property(e => e.IdNotificacion).HasColumnName("id_notificacion").UseIdentityAlwaysColumn();
            entity.Property(e => e.IdCarnetEstudiante).HasColumnName("id_carnet_estudiante").HasMaxLength(15).IsRequired();
            entity.Property(e => e.IdSolicitud).HasColumnName("id_solicitud");
            entity.Property(e => e.Tipo).HasColumnName("tipo").HasMaxLength(30).IsRequired();
            entity.Property(e => e.Mensaje).HasColumnName("mensaje").IsRequired();
            entity.Property(e => e.FechaCreacion).HasColumnName("fecha_creacion").HasDefaultValueSql("CURRENT_TIMESTAMP");
            entity.Property(e => e.FechaLectura).HasColumnName("fecha_lectura");
            entity.HasOne(e => e.Estudiante).WithMany().HasForeignKey(e => e.IdCarnetEstudiante).OnDelete(DeleteBehavior.Cascade);
            entity.HasOne(e => e.Solicitud).WithMany().HasForeignKey(e => e.IdSolicitud).OnDelete(DeleteBehavior.SetNull);
        });
        modelBuilder.Entity<UsuariosModel>(entity =>
        {
            entity.ToTable("tbl_usuarios", "public");
            entity.HasKey(e => e.CarnetUsuario);
            entity.Property(e => e.CarnetUsuario).HasColumnName("carnet_usuario").IsRequired().ValueGeneratedNever();
            entity.Property(e => e.IdPerfil).HasColumnName("id_perfil").IsRequired(false);
            entity.Property(e => e.CarnetEstudianteVinculado).HasColumnName("carnet_estudiante_vinculado").HasMaxLength(15);
            entity.HasOne(e => e.EstudianteVinculado).WithMany().HasForeignKey(e => e.CarnetEstudianteVinculado).OnDelete(DeleteBehavior.NoAction);
            entity.Property(e => e.Contrasena).HasColumnName("contraseña").IsRequired();
            entity.Property(e => e.IdRol).HasColumnName("id_rol").IsRequired();
            entity.HasOne(e => e.RefPerfilUsuariosPerfil).WithMany(e => e.ListaUsuariosUsuariosPerfil).HasForeignKey(e => e.IdPerfil).HasPrincipalKey(e => e.IdPerfil).OnDelete(DeleteBehavior.NoAction);
            entity.HasOne(e => e.RefRolUsuariosRol).WithMany(e => e.ListaUsuariosUsuariosRol).HasForeignKey(e => e.IdRol).HasPrincipalKey(e => e.IdRol).OnDelete(DeleteBehavior.NoAction);
        });
    }
}
