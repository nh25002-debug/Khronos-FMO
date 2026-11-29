using Khronos.Data;
using Khronos.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Authorization;
using Microsoft.EntityFrameworkCore;
namespace Khronos.Controllers;
[ApiController, Route("api/rol")]
[Authorize(Roles = "Administrador")]
public class RolController(AppDbContext context) : ControllerBase
{
    [HttpGet] public async Task<IActionResult> Listar() => Ok(await context.Set<RolModel>().AsNoTracking().OrderBy(e => e.IdRol).ToListAsync());
    [HttpGet("{id}")] public async Task<IActionResult> Obtener(int id) { var dato = await context.Set<RolModel>().FindAsync(id); return dato is null ? NotFound() : Ok(dato); }
    [HttpPost, Authorize(Roles = "Administrador")] public async Task<IActionResult> Crear(RolModel dato) { dato.IdRol = 0; context.Add(dato); await context.SaveChangesAsync(); return CreatedAtAction(nameof(Obtener), new { id = dato.IdRol }, dato); }
    [HttpPut("{id}"), Authorize(Roles = "Administrador")] public async Task<IActionResult> Actualizar(int id, RolModel dato) { var actual = await context.Set<RolModel>().FindAsync(id); if (actual is null) return NotFound(); actual.Rol = dato.Rol; actual.NivelAutorizacion = dato.NivelAutorizacion; await context.SaveChangesAsync(); return NoContent(); }
    [HttpDelete("{id}"), Authorize(Roles = "Administrador")] public async Task<IActionResult> Eliminar(int id) { var dato = await context.Set<RolModel>().FindAsync(id); if (dato is null) return NotFound(); context.Remove(dato); await context.SaveChangesAsync(); return NoContent(); }
}
