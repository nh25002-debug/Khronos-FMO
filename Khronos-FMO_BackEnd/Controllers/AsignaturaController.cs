using Khronos.Data;
using Khronos.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Authorization;
using Microsoft.EntityFrameworkCore;
namespace Khronos.Controllers;
[ApiController, Route("api/asignatura")]
[Authorize]
public class AsignaturaController(AppDbContext context) : ControllerBase
{
    [HttpGet] public async Task<IActionResult> Listar() => Ok(await context.Set<AsignaturaModel>().AsNoTracking().OrderBy(e => e.CodigoAsignatura).ToListAsync());
    [HttpGet("{id}")] public async Task<IActionResult> Obtener(string id) { var dato = await context.Set<AsignaturaModel>().FindAsync(id); return dato is null ? NotFound() : Ok(dato); }
    [HttpPost, Authorize(Roles = "Administrador")] public async Task<IActionResult> Crear(AsignaturaModel dato) {  context.Add(dato); await context.SaveChangesAsync(); return CreatedAtAction(nameof(Obtener), new { id = dato.CodigoAsignatura }, dato); }
    [HttpPut("{id}"), Authorize(Roles = "Administrador")] public async Task<IActionResult> Actualizar(string id, AsignaturaModel dato) { var actual = await context.Set<AsignaturaModel>().FindAsync(id); if (actual is null) return NotFound(); actual.Nombre = dato.Nombre; actual.CodigoCarrera = dato.CodigoCarrera; await context.SaveChangesAsync(); return NoContent(); }
    [HttpDelete("{id}"), Authorize(Roles = "Administrador")] public async Task<IActionResult> Eliminar(string id) { var dato = await context.Set<AsignaturaModel>().FindAsync(id); if (dato is null) return NotFound(); context.Remove(dato); await context.SaveChangesAsync(); return NoContent(); }
}
