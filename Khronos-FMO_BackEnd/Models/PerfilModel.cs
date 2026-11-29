using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
namespace Khronos.Models;
public class PerfilModel
{
    public int IdPerfil { get; set; }
    [MaxLength(100)]
    public string Nombre { get; set; } = string.Empty;
    [MaxLength(100)]
    public string Apellido { get; set; } = string.Empty;
    [MaxLength(150)]
    public string Correo { get; set; } = string.Empty;
    [MaxLength(8)]
    public string Telefono { get; set; } = string.Empty;
    [JsonIgnore] public ICollection<UsuariosModel> ListaUsuariosUsuariosPerfil { get; set; } = new List<UsuariosModel>();
}
