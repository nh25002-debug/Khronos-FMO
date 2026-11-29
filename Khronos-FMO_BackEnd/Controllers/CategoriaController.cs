using Khronos.Data;
using Khronos.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Authorization;
using Microsoft.EntityFrameworkCore;
namespace Khronos.Controllers;
[ApiController, Route("api/categoria")]
[Authorize]
public class CategoriaController(AppDbContext context) : ControllerBase
{
    [HttpGet] public async Task<IActionResult> Listar() => Ok(await context.Set<CategoriaModel>().AsNoTracking().OrderBy(e => e.IdCategoria).ToListAsync());
    [HttpGet("{id}")] public async Task<IActionResult> Obtener(int id) { var dato = await context.Set<CategoriaModel>().FindAsync(id); return dato is null ? NotFound() : Ok(dato); }
    [HttpPost, Authorize(Roles = "Administrador")] public async Task<IActionResult> Crear(CategoriaModel dato) { dato.IdCategoria = 0; context.Add(dato); await context.SaveChangesAsync(); return CreatedAtAction(nameof(Obtener), new { id = dato.IdCategoria }, dato); }
    [HttpPut("{id}"), Authorize(Roles = "Administrador")] public async Task<IActionResult> Actualizar(int id, CategoriaModel dato) { var actual = await context.Set<CategoriaModel>().FindAsync(id); if (actual is null) return NotFound(); actual.Nombre = dato.Nombre; actual.Descripcion = dato.Descripcion; await context.SaveChangesAsync(); return NoContent(); }
    [HttpDelete("{id}"), Authorize(Roles = "Administrador")] public async Task<IActionResult> Eliminar(int id) { var dato = await context.Set<CategoriaModel>().FindAsync(id); if (dato is null) return NotFound(); context.Remove(dato); await context.SaveChangesAsync(); return NoContent(); }
}
