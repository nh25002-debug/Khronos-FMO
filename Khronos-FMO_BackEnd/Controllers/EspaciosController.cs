using Khronos.Data;
using Khronos.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Authorization;
using Microsoft.EntityFrameworkCore;
namespace Khronos.Controllers;
[ApiController, Route("api/espacios")]
[Authorize]
public class EspaciosController(AppDbContext context) : ControllerBase
{
    [HttpGet] public async Task<IActionResult> Listar() => Ok(await context.Set<EspaciosModel>().AsNoTracking().OrderBy(e => e.IdEspacio).ToListAsync());
    [HttpGet("{id}")] public async Task<IActionResult> Obtener(int id) { var dato = await context.Set<EspaciosModel>().FindAsync(id); return dato is null ? NotFound() : Ok(dato); }
    [HttpPost, Authorize(Roles = "Administrador")] public async Task<IActionResult> Crear(EspaciosModel dato) { dato.IdEspacio = 0; context.Add(dato); await context.SaveChangesAsync(); return CreatedAtAction(nameof(Obtener), new { id = dato.IdEspacio }, dato); }
    [HttpPut("{id}"), Authorize(Roles = "Administrador")] public async Task<IActionResult> Actualizar(int id, EspaciosModel dato) { var actual = await context.Set<EspaciosModel>().FindAsync(id); if (actual is null) return NotFound(); actual.NombreEspacio = dato.NombreEspacio; actual.IdUbicacion = dato.IdUbicacion; actual.Capacidad = dato.Capacidad; actual.DiasAnticipacion = dato.DiasAnticipacion; actual.CarnetUsuario = dato.CarnetUsuario; actual.Estado = dato.Estado; context.Historial.Add(new(){Fecha=DateOnly.FromDateTime(DateTime.UtcNow),FechaHora=DateTime.UtcNow,Donde="tbl_espacios",Modificacion="ACTUALIZACION_CATALOGO",Motivo=$"Espacio {id}: catálogo actualizado",CarnetUsuario=User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value}); await context.SaveChangesAsync(); return NoContent(); }
    [HttpDelete("{id}"), Authorize(Roles = "Administrador")] public async Task<IActionResult> Eliminar(int id) { var dato = await context.Set<EspaciosModel>().FindAsync(id); if (dato is null) return NotFound(); context.Remove(dato); await context.SaveChangesAsync(); return NoContent(); }
}
