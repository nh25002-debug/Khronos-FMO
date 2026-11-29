using Khronos.Data;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Authorization;
using Microsoft.EntityFrameworkCore;
using System.Security.Claims;
namespace Khronos.Controllers;
[ApiController,Route("api/notificaciones"),Authorize(Roles="Estudiante")]
public class NotificacionesController(AppDbContext context):ControllerBase
{
 async Task<string?> Vinculo(){var carnet=User.FindFirstValue(ClaimTypes.NameIdentifier);return await context.Usuarios.Where(x=>x.CarnetUsuario==carnet).Select(x=>x.CarnetEstudianteVinculado).SingleOrDefaultAsync();}
 [HttpGet] public async Task<IActionResult> Listar(){var c=await Vinculo();if(c is null)return Forbid();return Ok(await context.Notificaciones.AsNoTracking().Where(x=>x.IdCarnetEstudiante==c).OrderByDescending(x=>x.FechaCreacion).ThenByDescending(x=>x.IdNotificacion).ToListAsync());}
 [HttpPut("{id:long}/leer")] public async Task<IActionResult> Leer(long id){var c=await Vinculo();if(c is null)return Forbid();var n=await context.Notificaciones.SingleOrDefaultAsync(x=>x.IdNotificacion==id&&x.IdCarnetEstudiante==c);if(n is null)return NotFound();if(n.FechaLectura is null){n.FechaLectura=DateTime.UtcNow;await context.SaveChangesAsync();}return NoContent();}
}
