using Khronos.Data;
using Khronos.Models;
using Khronos.Dtos;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Authorization;
using Microsoft.EntityFrameworkCore;
namespace Khronos.Controllers;
[ApiController,Route("api/usuarios"),Authorize(Roles="Administrador")]
public class UsuariosController(AppDbContext context):ControllerBase
{
 static bool ClaveValida(string? clave)=>!string.IsNullOrWhiteSpace(clave)&&clave.Length>=8&&System.Text.Encoding.UTF8.GetByteCount(clave)<=72;
 static bool PerfilValido(UsuarioDto d)=>!string.IsNullOrWhiteSpace(d.Nombre)&&!string.IsNullOrWhiteSpace(d.Apellido)&&!string.IsNullOrWhiteSpace(d.Correo)&&!string.IsNullOrWhiteSpace(d.Telefono);
 [HttpGet] public async Task<IActionResult> Listar()=>Ok(await context.Usuarios.AsNoTracking().Select(u=>new {
 carnet=u.CarnetUsuario,
 nombre=u.IdPerfil!=null?u.RefPerfilUsuariosPerfil!.Nombre:u.EstudianteVinculado!.Nombre,
 apellido=u.IdPerfil!=null?u.RefPerfilUsuariosPerfil!.Apellido:u.EstudianteVinculado!.Apellido,
 correo=u.IdPerfil!=null?u.RefPerfilUsuariosPerfil!.Correo:u.EstudianteVinculado!.Correo,
 telefono=u.IdPerfil!=null?u.RefPerfilUsuariosPerfil!.Telefono:null,
 u.IdRol,rol=u.RefRolUsuariosRol!.Rol,u.CarnetEstudianteVinculado
 }).ToListAsync());
 [HttpPost] public async Task<IActionResult> Crear(UsuarioDto dto)
 {
  if(!ClaveValida(dto.Contrasena))return BadRequest(new{mensaje="La contraseña debe tener al menos 8 caracteres y máximo 72 bytes."});
  if(await context.Usuarios.AnyAsync(x=>x.CarnetUsuario==dto.Carnet))return Conflict(new{mensaje="El carnet ya tiene cuenta."});
  var rol=await context.Rol.FindAsync(dto.IdRol);if(rol is null)return BadRequest(new{mensaje="Seleccione un rol válido."});
  await using var tx=await context.Database.BeginTransactionAsync();
  var u=new UsuariosModel{CarnetUsuario=dto.Carnet,IdRol=dto.IdRol,Contrasena=BCrypt.Net.BCrypt.HashPassword(dto.Contrasena!)};
  if(rol.Rol=="Estudiante"){
   if(!await context.Estudiantes.AnyAsync(e=>e.IdCarnetEstudiante==dto.Carnet))return BadRequest(new{mensaje="Primero registre al estudiante en un grupo mediante el Excel; use su carnet exacto."});
   u.CarnetEstudianteVinculado=dto.Carnet;
  }else{
   if(!PerfilValido(dto))return BadRequest(new{mensaje="Complete los datos del perfil."});
   var p=new PerfilModel{Nombre=dto.Nombre!,Apellido=dto.Apellido!,Correo=dto.Correo!,Telefono=dto.Telefono!};context.Add(p);await context.SaveChangesAsync();u.IdPerfil=p.IdPerfil;
  }
  context.Add(u);await context.SaveChangesAsync();await tx.CommitAsync();return StatusCode(201,new{carnet=dto.Carnet});
 }
 [HttpPut("{carnet}")] public async Task<IActionResult> Actualizar(string carnet,UsuarioDto dto)
 {
  if(carnet!=dto.Carnet)return BadRequest();var u=await context.Usuarios.FindAsync(carnet);if(u is null)return NotFound();
  var rol=await context.Rol.FindAsync(dto.IdRol);if(rol is null)return BadRequest();
  bool estudiante=u.CarnetEstudianteVinculado!=null;
  if(estudiante!=(rol.Rol=="Estudiante"))return BadRequest(new{mensaje="No se puede convertir una cuenta de personal a estudiante o viceversa."});
  if(!string.IsNullOrEmpty(dto.Contrasena)&&!ClaveValida(dto.Contrasena))return BadRequest(new{mensaje="Contraseña inválida."});
  if(!estudiante){
   if(!PerfilValido(dto))return BadRequest(new{mensaje="Complete los datos del perfil."});
   var p=await context.Perfil.FindAsync(u.IdPerfil!.Value);if(p is null)return Conflict();p.Nombre=dto.Nombre!;p.Apellido=dto.Apellido!;p.Correo=dto.Correo!;p.Telefono=dto.Telefono!;
  }
  if(carnet==User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value&&u.IdRol!=dto.IdRol)return BadRequest(new{mensaje="No puede cambiar su propio rol."});
  u.IdRol=dto.IdRol;if(!string.IsNullOrEmpty(dto.Contrasena))u.Contrasena=BCrypt.Net.BCrypt.HashPassword(dto.Contrasena);await context.SaveChangesAsync();return NoContent();
 }
 [HttpDelete("{carnet}")] public async Task<IActionResult> Eliminar(string carnet){if(carnet==User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value)return BadRequest();var u=await context.Usuarios.FindAsync(carnet);if(u is null)return NotFound();context.Remove(u);await context.SaveChangesAsync();return NoContent();}
}
