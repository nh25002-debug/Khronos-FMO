using Khronos.Data;
using Khronos.Models;
using Khronos.Dtos;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Authorization;
using Microsoft.EntityFrameworkCore;
using System.Security.Claims;
using static Khronos.Data.Procedimientos;
namespace Khronos.Controllers;
[ApiController,Route("api/estudiante"),Authorize(Roles="Estudiante")]
public class EstudianteController(AppDbContext context, Procedimientos procedimientos):ControllerBase
{
 string Carnet=>User.FindFirstValue(ClaimTypes.NameIdentifier)!;
 async Task<EstudiantesModel?> Identidad()=>await (from u in context.Usuarios.AsNoTracking() join e in context.Estudiantes on u.CarnetEstudianteVinculado equals e.IdCarnetEstudiante where u.CarnetUsuario==Carnet select e).SingleOrDefaultAsync();
 [HttpGet] public async Task<IActionResult> Panel()
 {
  var e=await Identidad();if(e is null)return Forbid();
  var ids=context.EstudianteGrupo.Where(x=>x.IdCarnetEstudiante==e.IdCarnetEstudiante).Select(x=>x.IdGrupo);
  var grupos=await (from g in context.Grupos.AsNoTracking() join a in context.Asignatura on g.CodigoAsignatura equals a.CodigoAsignatura where ids.Contains(g.IdGrupo) select new {g.IdGrupo,g.Grupo,g.CodigoAsignatura,asignatura=a.Nombre,cantidad=context.EstudianteGrupo.Count(x=>x.IdGrupo==g.IdGrupo)}).ToListAsync();
  var horarios=await (from h in context.HorarioOrdinario.AsNoTracking() join s in context.Espacios on h.IdEspacio equals s.IdEspacio where ids.Contains(h.IdGrupo) select new {h.IdHorario,h.IdGrupo,h.DiaSemana,h.HoraInicio,h.HoraFinalizacion,h.FechaInicioVigencia,h.FechaFinVigencia,espacio=s.NombreEspacio}).ToListAsync();
  var reservas=await (from r in context.SolicitudReserva.AsNoTracking() join s in context.Espacios on r.IdEspacio equals s.IdEspacio where ids.Contains(r.IdGrupo)&&r.Estado==TipoEstadoSolicitud.APROBADA select new{r.IdSolicitud,r.IdGrupo,r.Fecha,r.HoraInicio,r.HoraFin,espacio=s.NombreEspacio}).OrderBy(x=>x.Fecha).ToListAsync();
  var espacios=await (from s in context.Espacios.AsNoTracking() select new {s.IdEspacio,s.NombreEspacio,s.Capacidad,s.Estado,industrial=s.RefUbicacionEspaciosUbicacion!=null&&EF.Functions.ILike(s.RefUbicacionEspaciosUbicacion.Nombre!,"%industrial%")}).ToListAsync();
  var motivos=await context.Motivo.AsNoTracking().ToListAsync();
  return Ok(new{estudiante=new{carnet=e.IdCarnetEstudiante,e.Nombre,e.Apellido,e.CodigoCarrera},puedeReservar=e.CodigoCarrera=="I505502",grupos,horarios,reservas,espacios,motivos});
 }
 async Task<bool> Pertenece(EstudiantesModel e,ReservaEstudianteDto d)=>await (from eg in context.EstudianteGrupo join g in context.Grupos on eg.IdGrupo equals g.IdGrupo where eg.IdCarnetEstudiante==e.IdCarnetEstudiante&&g.IdGrupo==d.IdGrupo&&g.CodigoAsignatura==d.CodigoAsignatura select g.IdGrupo).AnyAsync();
 static bool Valida(ReservaEstudianteDto d)=>d.IdEspacio>0&&d.IdGrupo>0&&d.IdMotivo>0&&d.HoraFin>d.HoraInicio&&(d.TipoSolicitud == "Extraordinaria")&&!string.IsNullOrWhiteSpace(d.Justificacion);
 [HttpPost("solicitudes")] public async Task<IActionResult> Crear(ReservaEstudianteDto d)
 {
  var e=await Identidad();if(e is null||e.CodigoCarrera!="I505502")return StatusCode(403,new{mensaje="Solo Ingeniería Industrial puede solicitar reservas estudiantiles."});
  if(!Valida(d))return BadRequest(new{mensaje="Complete los datos y la justificación."});
  await using var tx=await context.Database.BeginTransactionAsync(System.Data.IsolationLevel.Serializable);
  if(!await Pertenece(e,d))return Forbid();
  await context.Database.ExecuteSqlInterpolatedAsync($"SELECT set_config('khronos.recursos_requeridos', {d.RecursosRequeridos?.Trim()??""}, true)");var r=await procedimientos.Ejecutar("CALL public.registrar_solicitud_estudiante(@c,@f,@i,@h,@e,@m,@g,@t,@j,NULL)",P("c",Carnet),P("f",d.Fecha),P("i",d.HoraInicio),P("h",d.HoraFin),P("e",d.IdEspacio),P("m",d.IdMotivo),P("g",d.IdGrupo),P("t",d.TipoSolicitud),P("j",d.Justificacion));
  await tx.CommitAsync();return StatusCode(201,new{resultado=r});
 }
 [HttpPut("solicitudes/{id:int}")] public async Task<IActionResult> Editar(int id,ReservaEstudianteDto d)
 {
  var e=await Identidad();if(e is null||e.CodigoCarrera!="I505502")return Forbid();if(!Valida(d))return BadRequest();
  await using var tx=await context.Database.BeginTransactionAsync(System.Data.IsolationLevel.Serializable);
  var s=await context.SolicitudReserva.SingleOrDefaultAsync(x=>x.IdSolicitud==id&&x.CarnetUsuario==Carnet);if(s is null)return NotFound();
  if(s.TipoSolicitud!="Extraordinaria")return Conflict(new{mensaje="Solicitud histórica sin clasificación extraordinaria; no se modifica automáticamente."});if(s.Estado!=TipoEstadoSolicitud.PENDIENTE)return Conflict(new{mensaje="Solo puede editar solicitudes pendientes."});if(!await Pertenece(e,d))return Forbid();
  s.Fecha=d.Fecha;s.HoraInicio=d.HoraInicio;s.HoraFin=d.HoraFin;s.IdEspacio=d.IdEspacio;s.IdMotivo=d.IdMotivo;s.IdGrupo=d.IdGrupo;s.TipoSolicitud=d.TipoSolicitud;s.Justificacion=d.Justificacion;s.RecursosRequeridos=d.RecursosRequeridos;
  await context.SaveChangesAsync();await tx.CommitAsync();return NoContent();
 }
}
