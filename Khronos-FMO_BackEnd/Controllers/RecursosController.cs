using Khronos.Data;
using Khronos.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Authorization;
using Microsoft.EntityFrameworkCore;
namespace Khronos.Controllers;
[ApiController, Route("api/recursos")]
[Authorize]
public class RecursosController(AppDbContext context) : ControllerBase
{
    [HttpGet] public async Task<IActionResult> Listar() => Ok(await context.Set<RecursosModel>().AsNoTracking().OrderBy(e => e.IdRecurso).ToListAsync());
    [HttpGet("{id}")] public async Task<IActionResult> Obtener(int id) { var dato = await context.Set<RecursosModel>().FindAsync(id); return dato is null ? NotFound() : Ok(dato); }
    [HttpPost, Authorize(Roles = "Administrador")] public async Task<IActionResult> Crear(RecursosModel dato) { dato.IdRecurso = 0; context.Add(dato); await context.SaveChangesAsync(); return CreatedAtAction(nameof(Obtener), new { id = dato.IdRecurso }, dato); }
    [HttpPut("{id}"), Authorize(Roles = "Administrador")] public async Task<IActionResult> Actualizar(int id, RecursosModel dato) { var actual = await context.Set<RecursosModel>().FindAsync(id); if (actual is null) return NotFound(); actual.Nombre = dato.Nombre; actual.IdCategoria = dato.IdCategoria; actual.TipoRecurso = dato.TipoRecurso; await context.SaveChangesAsync(); return NoContent(); }
    [HttpDelete("{id}"), Authorize(Roles = "Administrador")] public async Task<IActionResult> Eliminar(int id) { var dato = await context.Set<RecursosModel>().FindAsync(id); if (dato is null) return NotFound(); context.Remove(dato); await context.SaveChangesAsync(); return NoContent(); }
}
