using Khronos.Data;
using Khronos.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Authorization;
using Microsoft.EntityFrameworkCore;
namespace Khronos.Controllers;
[ApiController, Route("api/disponibilidad-espacio")]
[Authorize]
public class DisponibilidadEspacioController(AppDbContext context) : ControllerBase
{
    [HttpGet] public async Task<IActionResult> Listar() => Ok(await context.Set<DisponibilidadEspacioModel>().AsNoTracking().OrderBy(e => e.IdDisponibilidad).ToListAsync());
    [HttpGet("{id}")] public async Task<IActionResult> Obtener(int id) { var dato = await context.Set<DisponibilidadEspacioModel>().FindAsync(id); return dato is null ? NotFound() : Ok(dato); }
    [HttpPost, Authorize(Roles = "Administrador")] public async Task<IActionResult> Crear(DisponibilidadEspacioModel dato) { dato.IdDisponibilidad = 0; context.Add(dato); await context.SaveChangesAsync(); return CreatedAtAction(nameof(Obtener), new { id = dato.IdDisponibilidad }, dato); }
    [HttpPut("{id}"), Authorize(Roles = "Administrador")] public async Task<IActionResult> Actualizar(int id, DisponibilidadEspacioModel dato) { var actual = await context.Set<DisponibilidadEspacioModel>().FindAsync(id); if (actual is null) return NotFound(); actual.IdEspacio = dato.IdEspacio; actual.Horario = dato.Horario; actual.Estado = dato.Estado; await context.SaveChangesAsync(); return NoContent(); }
    [HttpDelete("{id}"), Authorize(Roles = "Administrador")] public async Task<IActionResult> Eliminar(int id) { var dato = await context.Set<DisponibilidadEspacioModel>().FindAsync(id); if (dato is null) return NotFound(); context.Remove(dato); await context.SaveChangesAsync(); return NoContent(); }
}
