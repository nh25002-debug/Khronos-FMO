using Khronos.Data;using Microsoft.AspNetCore.Mvc;using Microsoft.AspNetCore.Authorization;using Microsoft.EntityFrameworkCore;
namespace Khronos.Controllers;
[ApiController,Route("api/consultas"),Authorize]
public class ConsultasController(AppDbContext context):ControllerBase
{
 // Include permite consultar relaciones, Select evita exponer objetos innecesarios.
 [HttpGet("espacios")] public async Task<IActionResult> Espacios()=>Ok(await context.Espacios.AsNoTracking().Include(e=>e.RefUbicacionEspaciosUbicacion).Select(e=>new {id=e.IdEspacio,nombre=e.NombreEspacio,e.Capacidad,e.Estado,ubicacion=e.RefUbicacionEspaciosUbicacion==null?null:e.RefUbicacionEspaciosUbicacion.Nombre}).ToListAsync());
 [HttpGet("tipos-espacio")] public IActionResult Tipos()=>Ok(Enum.GetNames<Khronos.Models.EspacioCategoria>().Select(x=>new {id=x,nombre=x.Replace('_',' ')}));
 [HttpGet("espacios-por-tipo")] public async Task<IActionResult> EspaciosPorTipo()=>Ok(await (from c in context.CategoriaEspacio.AsNoTracking() join e in context.Espacios on c.IdEspacio equals e.IdEspacio select new {id=e.IdEspacio,nombre=e.NombreEspacio,tipoId=c.Categoria,e.Capacidad,e.Estado}).ToListAsync());
 [HttpGet("calendario")] public async Task<IActionResult> Calendario([FromQuery]DateOnly desde,[FromQuery]DateOnly hasta,[FromQuery]int? idEspacio=null){
 if(hasta<desde||hasta.DayNumber-desde.DayNumber>93)return BadRequest();
 var encargado=User.IsInRole("Encargado");var carnet=User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;var espacios=await context.Espacios.AsNoTracking().Where(e=>(!idEspacio.HasValue||e.IdEspacio==idEspacio)&&(!encargado||e.CarnetUsuario==carnet)).ToDictionaryAsync(e=>e.IdEspacio,e=>e.NombreEspacio);
 var ids=espacios.Keys.ToArray();var eventos=new List<object>();
 void Evento(string id,int espacio,DateOnly fecha,TimeOnly inicio,TimeOnly fin,string tipo,string color)=>eventos.Add(new{id,title=$"{tipo} · {espacios[espacio]}",start=$"{fecha:yyyy-MM-dd}T{inicio:HH:mm:ss}",end=$"{fecha:yyyy-MM-dd}T{fin:HH:mm:ss}",idEspacio=espacio,tipo,backgroundColor=color,borderColor=color});
 var reservas=await context.SolicitudReserva.AsNoTracking().Where(r=>ids.Contains(r.IdEspacio)&&r.Estado==Khronos.Models.TipoEstadoSolicitud.APROBADA&&r.Fecha>=desde&&r.Fecha<=hasta).ToListAsync();
 foreach(var r in reservas)Evento("r-"+r.IdSolicitud,r.IdEspacio,r.Fecha,r.HoraInicio,r.HoraFin,r.TipoSolicitud=="Extraordinaria"?"Reserva extraordinaria":"Reserva anterior",r.TipoSolicitud=="Extraordinaria"?"#800d2b":"#52616d");
 var horarios=await context.HorarioOrdinario.AsNoTracking().Where(h=>ids.Contains(h.IdEspacio)&&h.FechaInicioVigencia<=hasta&&h.FechaFinVigencia>=desde).ToListAsync();
 foreach(var h in horarios)for(var d=desde;d<=hasta;d=d.AddDays(1))if(d>=h.FechaInicioVigencia&&d<=h.FechaFinVigencia&&(int)d.DayOfWeek==(int)h.DiaSemana+1)Evento($"h-{h.IdHorario}-{d:yyyyMMdd}",h.IdEspacio,d,h.HoraInicio,h.HoraFinalizacion,"Horario ordinario","#245b9e");
 var bloqueos=await context.BloqueoTemporal.AsNoTracking().Where(b=>ids.Contains(b.IdEspacio)&&b.Fecha>=desde&&b.Fecha<=hasta).ToListAsync();foreach(var b in bloqueos)Evento("b-"+b.IdBloqueo,b.IdEspacio,b.Fecha,b.HoraInicio,b.HoraFin,"Bloqueo temporal","#a5261b");
 return Ok(eventos);}
 [HttpGet("recursos-espacio")] public async Task<IActionResult> RecursosEspacio()=>Ok(await (from er in context.EspacioRecurso.AsNoTracking() join r in context.Recursos on er.IdRecurso equals r.IdRecurso select new{er.IdEspacio,er.IdRecurso,er.Cantidad,r.Nombre,r.TipoRecurso}).ToListAsync());
 [HttpGet("historial"),Authorize(Roles="Administrador")] public async Task<IActionResult> Historial()=>Ok(await context.Historial.AsNoTracking().OrderByDescending(x=>x.FechaHora).Take(500).ToListAsync());
 [HttpGet("historial-reservas"),Authorize(Roles="Administrador")] public async Task<IActionResult> HistorialReservas()=>Ok(await context.HistorialReserva.AsNoTracking().OrderByDescending(x=>x.FechaResolucion).Take(500).ToListAsync());
 [HttpGet("resumen")] public async Task<IActionResult> Resumen(){var carnet=User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;var admin=User.IsInRole("Administrador");var q=context.SolicitudReserva.AsNoTracking().Where(x=>admin||x.CarnetUsuario==carnet);return Ok(new{espacios=await context.Espacios.CountAsync(),pendientes=await q.CountAsync(x=>x.Estado==Khronos.Models.TipoEstadoSolicitud.PENDIENTE),aprobadas=await q.CountAsync(x=>x.Estado==Khronos.Models.TipoEstadoSolicitud.APROBADA),rechazadas=await q.CountAsync(x=>x.Estado==Khronos.Models.TipoEstadoSolicitud.RECHAZADA)});}
}
