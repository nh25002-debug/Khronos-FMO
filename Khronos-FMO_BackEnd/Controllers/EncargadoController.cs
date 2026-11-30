using Khronos.Data;
using Khronos.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Authorization;
using Microsoft.EntityFrameworkCore;
using System.Security.Claims;
using System.ComponentModel.DataAnnotations;
using static Khronos.Data.Procedimientos;
namespace Khronos.Controllers;

[ApiController, Route("api/encargado"), Authorize(Roles="Encargado")]
public class EncargadoController(AppDbContext context, Procedimientos procedimientos): ControllerBase
{
    string Carnet => User.FindFirstValue(ClaimTypes.NameIdentifier)!;
    IQueryable<EspaciosModel> Propios => context.Espacios.Where(e => e.CarnetUsuario == Carnet);
    IQueryable<int> Ids => Propios.Select(e => e.IdEspacio);
    // Las consultas se filtran en PostgreSQL, no solo en Angular.
    [HttpGet]
    public async Task<IActionResult> Panel()
    {
        var ids = Ids;
        var espacios = await Propios.AsNoTracking().Select(e => new { e.IdEspacio,e.NombreEspacio,e.Capacidad,e.Estado, Ubicacion=e.RefUbicacionEspaciosUbicacion == null ? null : e.RefUbicacionEspaciosUbicacion.Nombre }).ToListAsync();
        var disponibilidad = await context.DisponibilidadEspacio.AsNoTracking().Where(x=>ids.Contains(x.IdEspacio)).ToListAsync();
        var bloqueos = await context.BloqueoTemporal.AsNoTracking().Where(x=>ids.Contains(x.IdEspacio)).OrderByDescending(x=>x.Fecha).ToListAsync();
        var recursos = await context.EspacioRecurso.AsNoTracking().Where(x=>ids.Contains(x.IdEspacio)).Select(x=>new{x.IdEspacioRecurso,x.IdEspacio,x.IdRecurso,x.Cantidad,Nombre=x.RefRecursosEspaciorecursoRecurso==null?null:x.RefRecursosEspaciorecursoRecurso.Nombre}).ToListAsync();
        var catalogo = await context.Recursos.AsNoTracking().Select(x=>new{x.IdRecurso,x.Nombre}).ToListAsync();
        var reportes = await context.Reporte.AsNoTracking().Where(x=>ids.Contains(x.IdEspacio)).OrderByDescending(x=>x.FechaHora).ToListAsync();
        var historial = await context.HistorialReserva.AsNoTracking().Where(x=>ids.Contains(x.IdEspacio)).OrderByDescending(x=>x.FechaResolucion).Take(500).ToListAsync();
        var horarios = await context.HorarioOrdinario.AsNoTracking().Where(x=>ids.Contains(x.IdEspacio)).ToListAsync();
        return Ok(new{espacios,disponibilidad,bloqueos,recursos,catalogo,reportes,historial,horarios});
    }
    [HttpGet("uso")] public async Task<IActionResult> Uso([FromQuery]DateOnly desde,[FromQuery]DateOnly hasta){if(hasta<desde)return BadRequest();var ids=Ids;var eventos=await (from h in context.Historial.AsNoTracking() join r in context.SolicitudReserva on h.IdSolicitud equals (int?)r.IdSolicitud where ids.Contains(r.IdEspacio)&&(h.Modificacion=="APROBADA"||h.Modificacion=="CANCELADA") select new{r.IdEspacio,h.IdSolicitud,h.Fecha,h.FechaHora,h.Modificacion}).ToListAsync();var periodo=eventos.Where(h=>h.Fecha.HasValue&&h.Fecha.Value>=desde&&h.Fecha.Value<=hasta&&h.Modificacion=="APROBADA").ToList();return Ok(periodo.GroupBy(h=>h.IdEspacio).Select(g=>new{idEspacio=g.Key,aprobadas=g.Select(x=>x.IdSolicitud).Distinct().Count(),canceladas=g.Count(x=>eventos.Any(y=>y.IdSolicitud==x.IdSolicitud&&y.Modificacion=="CANCELADA"&&y.FechaHora>=x.FechaHora))}));}
    // Bloqueo de fila: mantiene estable la asignación del encargado durante la escritura.
    async Task<bool> AutorizarEspacio(int id) => (await context.Espacios.FromSqlInterpolated($"SELECT * FROM public.tbl_espacios WHERE id_espacio={id} AND carnet_usuario={Carnet} FOR UPDATE").AsNoTracking().ToListAsync()).Count==1;
    async Task<IActionResult> Guardar(int espacio, Func<Task<IActionResult>> cambio)
    {
        await using var tx=await context.Database.BeginTransactionAsync(System.Data.IsolationLevel.Serializable);
        if(!await AutorizarEspacio(espacio)) return Forbid();
        var resultado=await cambio();
        if(resultado is NoContentResult || resultado is OkObjectResult || resultado is OkResult) { await context.SaveChangesAsync(); await tx.CommitAsync(); }
        return resultado;
    }
    public record DisponibilidadDto(int IdEspacio,[Required,MaxLength(200)] string Horario,EstadoEspacio Estado);
    [HttpPost("disponibilidad")]
    public Task<IActionResult> CrearDisponibilidad(DisponibilidadDto d)=>Guardar(d.IdEspacio,()=>{
        if(!Enum.IsDefined(d.Estado)||string.IsNullOrWhiteSpace(d.Horario))return Task.FromResult<IActionResult>(BadRequest("Horario o estado inválido."));
        context.DisponibilidadEspacio.Add(new(){IdEspacio=d.IdEspacio,Horario=d.Horario.Trim(),Estado=d.Estado});return Task.FromResult<IActionResult>(NoContent());});
    [HttpPut("disponibilidad/{id:int}")]
    public async Task<IActionResult> EditarDisponibilidad(int id,DisponibilidadDto d)=>await Guardar(d.IdEspacio,async()=>{
        var x=await context.DisponibilidadEspacio.SingleOrDefaultAsync(x=>x.IdDisponibilidad==id&&x.IdEspacio==d.IdEspacio);if(x is null)return NotFound();
        if(!Enum.IsDefined(d.Estado)||string.IsNullOrWhiteSpace(d.Horario))return BadRequest("Horario o estado inválido.");x.Horario=d.Horario.Trim();x.Estado=d.Estado;return NoContent();});
    [HttpDelete("disponibilidad/{espacio:int}/{id:int}")]
    public Task<IActionResult> QuitarDisponibilidad(int espacio,int id)=>Guardar(espacio,async()=>{var x=await context.DisponibilidadEspacio.SingleOrDefaultAsync(x=>x.IdDisponibilidad==id&&x.IdEspacio==espacio);if(x is null)return NotFound();context.Remove(x);return NoContent();});
    public record RecursoDto(int IdEspacio,int IdRecurso,[Range(1,int.MaxValue)] int Cantidad);
    [HttpPost("recursos")]
    public Task<IActionResult> GuardarRecurso(RecursoDto d)=>Guardar(d.IdEspacio,async()=>{
        if(!await context.Recursos.AnyAsync(x=>x.IdRecurso==d.IdRecurso))return BadRequest("Recurso inexistente.");
        var x=await context.EspacioRecurso.FirstOrDefaultAsync(x=>x.IdEspacio==d.IdEspacio&&x.IdRecurso==d.IdRecurso);
        if(x is null)context.EspacioRecurso.Add(new(){IdEspacio=d.IdEspacio,IdRecurso=d.IdRecurso,Cantidad=d.Cantidad});else x.Cantidad=d.Cantidad;return NoContent();});
    [HttpDelete("recursos/{espacio:int}/{id:int}")]
    public Task<IActionResult> QuitarRecurso(int espacio,int id)=>Guardar(espacio,async()=>{var x=await context.EspacioRecurso.SingleOrDefaultAsync(x=>x.IdEspacioRecurso==id&&x.IdEspacio==espacio);if(x is null)return NotFound();context.Remove(x);return NoContent();});
    [HttpPost("bloqueos")]
    public Task<IActionResult> CrearBloqueo(Khronos.Dtos.BloqueoDto d)=>Guardar(d.IdEspacio,()=>{
        if(d.HoraFin<=d.HoraInicio||string.IsNullOrWhiteSpace(d.Motivo)||d.Motivo.Length>200)return Task.FromResult<IActionResult>(BadRequest("Horario o motivo inválido."));
        context.BloqueoTemporal.Add(new(){IdEspacio=d.IdEspacio,CarnetUsuario=Carnet,Fecha=d.Fecha,HoraInicio=d.HoraInicio,HoraFin=d.HoraFin,Motivo=d.Motivo,FechaRegistro=DateTime.UtcNow});return Task.FromResult<IActionResult>(NoContent());});
    [HttpDelete("bloqueos/{espacio:int}/{id:int}")]
    public Task<IActionResult> QuitarBloqueo(int espacio,int id)=>Guardar(espacio,async()=>{var x=await context.BloqueoTemporal.SingleOrDefaultAsync(x=>x.IdBloqueo==id&&x.IdEspacio==espacio);if(x is null)return NotFound();context.Remove(x);return NoContent();});
    public record MotivoDto([Required,MaxLength(200)] string Motivo);
    [HttpPost("mantenimiento/{espacio:int}")]
    public Task<IActionResult> Mantenimiento(int espacio,MotivoDto d)=>Guardar(espacio,async()=>{if(string.IsNullOrWhiteSpace(d.Motivo))return BadRequest("Indique el motivo.");var r=await procedimientos.Ejecutar("CALL public.bloquear_espacio(@c,@e,@m,NULL)",P("c",Carnet),P("e",espacio),P("m",d.Motivo));return Ok(new{resultado=r});});
    [HttpPost("mantenimiento/{espacio:int}/finalizar")]
    public Task<IActionResult> FinalizarMantenimiento(int espacio,MotivoDto d)=>Guardar(espacio,async()=>{if(string.IsNullOrWhiteSpace(d.Motivo))return BadRequest("Indique el motivo.");var x=await context.Espacios.FindAsync(espacio);if(x is null)return NotFound();if(x.Estado!=EstadoEspacio.En_mantenimiento)return Conflict(new{mensaje="El espacio no está en mantenimiento."});x.Estado=EstadoEspacio.Disponible;context.Historial.Add(new(){Fecha=DateOnly.FromDateTime(DateTime.UtcNow),FechaHora=DateTime.UtcNow,Donde="tbl_espacios",Modificacion="FIN_MANTENIMIENTO",Motivo=d.Motivo,CarnetUsuario=Carnet});return NoContent();});
    [HttpPut("reportes/{espacio:int}/{id:int}")]
    public Task<IActionResult> Resolver(int espacio,int id,Khronos.Dtos.ResolverDto d)=>Guardar(espacio,async()=>{if(d.Estado is not ("EN_PROCESO" or "RESUELTA")||(d.Estado=="RESUELTA"&&string.IsNullOrWhiteSpace(d.Resolucion)))return BadRequest("Estado o resolución inválidos.");var x=await context.Reporte.SingleOrDefaultAsync(x=>x.IdReporte==id&&x.IdEspacio==espacio);if(x is null)return NotFound();if(x.Estado=="RESUELTA")return Conflict(new{mensaje="El reporte ya está resuelto."});x.Estado=d.Estado;x.Resolucion=d.Resolucion;x.CarnetResolutor=Carnet;x.FechaResolucion=d.Estado=="RESUELTA"?DateTime.UtcNow:null;return NoContent();});
}
