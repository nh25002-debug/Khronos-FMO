using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
namespace Khronos.Models;
public class CategoriaModel
{
    public int IdCategoria { get; set; }
    [MaxLength(150)]
    public string? Nombre { get; set; }
    [MaxLength(300)]
    public string? Descripcion { get; set; }
    [JsonIgnore] public ICollection<CategoriaEspacioModel> ListaCategoriaEspacioCatespacioCategoria { get; set; } = new List<CategoriaEspacioModel>();
    [JsonIgnore] public ICollection<RecursosModel> ListaRecursosRecursosCategoria { get; set; } = new List<RecursosModel>();
}
