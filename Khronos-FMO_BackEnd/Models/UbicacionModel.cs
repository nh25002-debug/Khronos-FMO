using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
namespace Khronos.Models;
public class UbicacionModel
{
    public int IdUbicacion { get; set; }
    [MaxLength(200)]
    public string? Nombre { get; set; }
    [JsonIgnore] public ICollection<EspaciosModel> ListaEspaciosEspaciosUbicacion { get; set; } = new List<EspaciosModel>();
}
