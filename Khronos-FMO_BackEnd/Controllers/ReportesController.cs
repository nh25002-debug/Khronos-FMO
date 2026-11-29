using Khronos.Data;using Khronos.Models;using Khronos.Dtos;using Microsoft.AspNetCore.Mvc;using Microsoft.AspNetCore.Authorization;using Microsoft.EntityFrameworkCore;using System.Security.Claims;
namespace Khronos.Controllers;
[ApiController,Route("api/reportes"),Authorize(Roles="Administrador,Docente,Encargado")]
public class ReportesController(AppDbContext context):ControllerBase
{
 string Carnet=>User.FindFirstValue(ClaimTypes.NameIdentifier)!;
 [HttpGet] public async Task<IActionResult> Listar(){var q=context.Reporte.AsNoTracking();if(!User.IsInRole("Administrador"))q=q.Where(x=>x.CarnetUsuario==Carnet);return Ok(await q.OrderByDescending(x=>x.FechaHora).ToListAsync());}
 [HttpPost] public async Task<IActionResult> Crear(ReporteDto d){var r=new ReporteModel{IdEspacio=d.IdEspacio,CarnetUsuario=Carnet,Descripcion=d.Descripcion,Evidencia=d.Evidencia,Estado="PENDIENTE",FechaHora=DateTime.UtcNow};context.Add(r);await context.SaveChangesAsync();return StatusCode(201,r);}
 [HttpPut("{id:int}/resolver"),Authorize(Roles="Administrador")] public async Task<IActionResult> Resolver(int id,ResolverDto d){if(d.Estado is not ("EN_PROCESO" or "RESUELTA"))return BadRequest();if(d.Estado=="RESUELTA"&&string.IsNullOrWhiteSpace(d.Resolucion))return BadRequest();var r=await context.Reporte.FindAsync(id);if(r is null)return NotFound();if(r.Estado=="RESUELTA")return Conflict();r.Estado=d.Estado;r.Resolucion=d.Resolucion;r.CarnetResolutor=Carnet;r.FechaResolucion=d.Estado=="RESUELTA"?DateTime.UtcNow:null;await context.SaveChangesAsync();return NoContent();}
}
