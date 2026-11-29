using Khronos.Data;
using Khronos.Dtos;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Authorization;
using Microsoft.EntityFrameworkCore;
using System.Security.Claims;
namespace Khronos.Controllers;
[ApiController,Route("api/auth")]
public class AuthController(AppDbContext context,IConfiguration config):ControllerBase
{
 [HttpPost("login")] public async Task<IActionResult> Login(LoginDto dto)
 {
  var u=await context.Usuarios.AsNoTracking().SingleOrDefaultAsync(x=>x.CarnetUsuario==dto.Carnet);
  if(u is null) return Unauthorized(new {mensaje="Credenciales incorrectas"});
  bool valido=false;
  try { valido=BCrypt.Net.BCrypt.Verify(dto.Contrasena,u.Contrasena); } catch { }
  if(!valido && u.Contrasena.StartsWith("AQAAAA"))
  {
   try { valido = new Microsoft.AspNetCore.Identity.PasswordHasher<Khronos.Models.UsuariosModel>().VerifyHashedPassword(u,u.Contrasena,dto.Contrasena) != Microsoft.AspNetCore.Identity.PasswordVerificationResult.Failed; } catch { }
  }
  if(!valido) return Unauthorized(new {mensaje="Credenciales incorrectas o cuenta sin contraseña configurada"});
  var rol=await context.Rol.FindAsync(u.IdRol); var perfil=u.IdPerfil.HasValue ? await context.Perfil.FindAsync(u.IdPerfil.Value) : null;
  var estudiante=u.CarnetEstudianteVinculado is null ? null : await context.Estudiantes.FindAsync(u.CarnetEstudianteVinculado);
  var r=rol?.Rol?.Trim().ToLowerInvariant();
  var admins=config.GetSection("Auth:RolesAdministradores").Get<string[]>() ?? [];
  var docentes=config.GetSection("Auth:RolesDocentes").Get<string[]>() ?? [];
  var role=admins.Contains(r)?"Administrador":docentes.Contains(r)?"Docente":r=="encargado"?"Encargado":r=="estudiante"&&estudiante!=null?"Estudiante":null;
  if(role is null) return StatusCode(403,new {mensaje="Rol no configurado"});
  var identity=new ClaimsIdentity(new[]{new Claim(ClaimTypes.NameIdentifier,u.CarnetUsuario),new Claim(ClaimTypes.Name,perfil?.Nombre??estudiante?.Nombre??u.CarnetUsuario),new Claim(ClaimTypes.Role,role)},CookieAuthenticationDefaults.AuthenticationScheme);
  await HttpContext.SignInAsync(new ClaimsPrincipal(identity));
  return Ok(new {carnet=u.CarnetUsuario,nombre=perfil?.Nombre??estudiante?.Nombre,apellido=perfil?.Apellido??estudiante?.Apellido,rol=role});
 }
 [Authorize,HttpGet("me")] public IActionResult Me()=>Ok(new {carnet=User.FindFirstValue(ClaimTypes.NameIdentifier),nombre=User.Identity?.Name,rol=User.FindFirstValue(ClaimTypes.Role)});
 [Authorize,HttpPost("logout")] public async Task<IActionResult> Logout(){await HttpContext.SignOutAsync();return NoContent();}
}
