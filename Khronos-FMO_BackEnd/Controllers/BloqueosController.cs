using Khronos.Data;using Khronos.Dtos;using Khronos.Models;using Microsoft.AspNetCore.Mvc;using Microsoft.AspNetCore.Authorization;using Microsoft.EntityFrameworkCore;using System.Security.Claims;using static Khronos.Data.Procedimientos;
namespace Khronos.Controllers;
[ApiController,Route("api/bloqueos"),Authorize(Roles="Administrador,Docente,Encargado")]
public class BloqueosController(AppDbContext context,Procedimientos procedimientos):ControllerBase
{
 string Carnet=>User.FindFirstValue(ClaimTypes.NameIdentifier)!;
 [HttpGet] public async Task<IActionResult> Listar()=>Ok(await context.BloqueoTemporal.AsNoTracking().Select(b=>new{b.IdBloqueo,b.IdEspacio,b.Fecha,b.HoraInicio,b.HoraFin}).ToListAsync());
 [HttpPost,Authorize(Roles="Encargado")] public async Task<IActionResult> Crear(BloqueoDto d){if(d.HoraFin<=d.HoraInicio||string.IsNullOrWhiteSpace(d.Motivo))return BadRequest();await using var tx=await context.Database.BeginTransactionAsync(System.Data.IsolationLevel.Serializable);if(!await context.Espacios.AnyAsync(x=>x.IdEspacio==d.IdEspacio&&x.CarnetUsuario==Carnet))return Forbid();var b=new BloqueoTemporalModel{IdEspacio=d.IdEspacio,CarnetUsuario=Carnet,Fecha=d.Fecha,HoraInicio=d.HoraInicio,HoraFin=d.HoraFin,Motivo=d.Motivo,FechaRegistro=DateTime.UtcNow};context.Add(b);await context.SaveChangesAsync();await tx.CommitAsync();return StatusCode(201,b);}
 [HttpDelete("{id:int}"),Authorize(Roles="Encargado")] public async Task<IActionResult> Eliminar(int id){var b=await context.BloqueoTemporal.FindAsync(id);if(b is null)return NotFound();if(!await context.Espacios.AnyAsync(e=>e.IdEspacio==b.IdEspacio&&e.CarnetUsuario==Carnet))return Forbid();context.Remove(b);await context.SaveChangesAsync();return NoContent();}
 [HttpPost("espacios/{id:int}/mantenimiento"),Authorize(Roles="Encargado")] public async Task<IActionResult> Mantenimiento(int id,[FromBody] MotivoBloqueo d){var r=await procedimientos.Ejecutar("CALL public.bloquear_espacio(@c,@e,@m,NULL)",P("c",Carnet),P("e",id),P("m",d.Motivo));return Ok(new{resultado=r});}
 public record MotivoBloqueo([System.ComponentModel.DataAnnotations.Required] string Motivo);
}
