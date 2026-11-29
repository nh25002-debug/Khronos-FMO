using Khronos.Data;
using Khronos.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Authorization;
using Microsoft.EntityFrameworkCore;
namespace Khronos.Controllers;
[ApiController, Route("api/categoria-espacio")]
[Authorize]
public class CategoriaEspacioController(AppDbContext context) : ControllerBase
{
    [HttpGet] public async Task<IActionResult> Listar() => Ok(await context.Set<CategoriaEspacioModel>().AsNoTracking().OrderBy(e => e.IdCategoriaEspacio).ToListAsync());
    [HttpGet("{id}")] public async Task<IActionResult> Obtener(int id) { var dato = await context.Set<CategoriaEspacioModel>().FindAsync(id); return dato is null ? NotFound() : Ok(dato); }
    [HttpPost, Authorize(Roles = "Administrador")] public async Task<IActionResult> Crear(CategoriaEspacioModel dato) { dato.IdCategoriaEspacio = 0; context.Add(dato); await context.SaveChangesAsync(); return CreatedAtAction(nameof(Obtener), new { id = dato.IdCategoriaEspacio }, dato); }
    [HttpPut("{id}"), Authorize(Roles = "Administrador")] public async Task<IActionResult> Actualizar(int id, CategoriaEspacioModel dato) { var actual = await context.Set<CategoriaEspacioModel>().FindAsync(id); if (actual is null) return NotFound(); actual.IdCategoria = dato.IdCategoria; actual.IdEspacio = dato.IdEspacio; actual.Categoria = dato.Categoria; await context.SaveChangesAsync(); return NoContent(); }
    [HttpDelete("{id}"), Authorize(Roles = "Administrador")] public async Task<IActionResult> Eliminar(int id) { var dato = await context.Set<CategoriaEspacioModel>().FindAsync(id); if (dato is null) return NotFound(); context.Remove(dato); await context.SaveChangesAsync(); return NoContent(); }
}
