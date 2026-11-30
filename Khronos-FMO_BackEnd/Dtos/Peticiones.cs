using System.ComponentModel.DataAnnotations;
using Khronos.Models;
namespace Khronos.Dtos;
public record LoginDto([Required] string Carnet, [Required] string Contrasena);
public record UsuarioDto([Required,MaxLength(15)] string Carnet, string? Nombre, string? Apellido, [EmailAddress] string? Correo, [MaxLength(8)] string? Telefono, int IdRol, string? Contrasena);
public record ReservaDto(DateOnly Fecha, TimeOnly HoraInicio, TimeOnly HoraFin, int IdEspacio, int IdMotivo, int IdGrupo, [Required] string CodigoAsignatura, [Required] string TipoSolicitud, string? Justificacion, string? RecursosRequeridos = null);
public record ReservaEstudianteDto(DateOnly Fecha, TimeOnly HoraInicio, TimeOnly HoraFin, int IdEspacio, int IdMotivo, int IdGrupo, [Required] string CodigoAsignatura, [Required] string TipoSolicitud, [Required] string Justificacion, string? RecursosRequeridos = null);
public record DecisionDto(TipoEstadoSolicitud Estado, string? MotivoRechazo);
public record ReporteDto(int IdEspacio, [Required] string Descripcion, string? Evidencia);
public record ResolverDto([Required] string Estado, string? Resolucion);
public record HorarioDto(int IdEspacio,int IdGrupo,TipoDiaSemana DiaSemana,TimeOnly HoraInicio,TimeOnly HoraFinalizacion,DateOnly FechaInicioVigencia,DateOnly FechaFinVigencia);
public record BloqueoDto(int IdEspacio, DateOnly Fecha,TimeOnly HoraInicio,TimeOnly HoraFin,[Required] string Motivo);
public record EstudianteDto([Required] string Carnet,[Required] string Nombre,[Required] string Apellido,[Required,EmailAddress] string Correo,[Required] string CodigoCarrera);
public record GrupoDto([Required] string Grupo,[Required] string CodigoAsignatura,string? CarnetUsuario);
public class SolicitudDetalleDto
{
 public int Id {get;set;} public string Docente {get;set;} = ""; public string? Laboratorio {get;set;} public DateOnly Fecha {get;set;} public TimeOnly HoraInicio {get;set;} public TimeOnly HoraFin {get;set;} public string? Asignatura {get;set;} public string? Motivo {get;set;} public string Estado {get;set;} = ""; public int IdEspacio {get;set;} public int IdGrupo {get;set;} public int CantidadEstudiantes {get;set;} public int IdMotivo {get;set;} public string? MotivoRechazo {get;set;} public string? TipoSolicitud {get;set;} public string? Justificacion {get;set;} public string? RecursosRequeridos {get;set;}
}
