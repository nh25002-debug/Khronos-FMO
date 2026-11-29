using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
namespace Khronos.Models;
public class RolModel
{
    public int IdRol { get; set; }
    [MaxLength(100)]
    public string Rol { get; set; } = string.Empty;
    [MaxLength(200)]
    public string? NivelAutorizacion { get; set; }
    [JsonIgnore] public ICollection<UsuariosModel> ListaUsuariosUsuariosRol { get; set; } = new List<UsuariosModel>();
}
