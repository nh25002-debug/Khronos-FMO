using Khronos.Data;
using Khronos.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Authorization;
using Microsoft.EntityFrameworkCore;
namespace Khronos.Controllers;
[ApiController, Route("api/espacio-recurso")]
[Authorize]
public class EspacioRecursoController(AppDbContext context) : ControllerBase
{
    [HttpGet] public async Task<IActionResult> Listar() => Ok(await context.Set<EspacioRecursoModel>().AsNoTracking().OrderBy(e => e.IdEspacioRecurso).ToListAsync());
    [HttpGet("{id}")] public async Task<IActionResult> Obtener(int id) { var dato = await context.Set<EspacioRecursoModel>().FindAsync(id); return dato is null ? NotFound() : Ok(dato); }
    [HttpPost, Authorize(Roles = "Administrador")] public async Task<IActionResult> Crear(EspacioRecursoModel dato) { dato.IdEspacioRecurso = 0; context.Add(dato); await context.SaveChangesAsync(); return CreatedAtAction(nameof(Obtener), new { id = dato.IdEspacioRecurso }, dato); }
    [HttpPut("{id}"), Authorize(Roles = "Administrador")] public async Task<IActionResult> Actualizar(int id, EspacioRecursoModel dato) { var actual = await context.Set<EspacioRecursoModel>().FindAsync(id); if (actual is null) return NotFound(); actual.IdEspacio = dato.IdEspacio; actual.IdRecurso = dato.IdRecurso; actual.Cantidad = dato.Cantidad; await context.SaveChangesAsync(); return NoContent(); }
    [HttpDelete("{id}"), Authorize(Roles = "Administrador")] public async Task<IActionResult> Eliminar(int id) { var dato = await context.Set<EspacioRecursoModel>().FindAsync(id); if (dato is null) return NotFound(); context.Remove(dato); await context.SaveChangesAsync(); return NoContent(); }
}
