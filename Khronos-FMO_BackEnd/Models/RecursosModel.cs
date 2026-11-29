using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
namespace Khronos.Models;
public class RecursosModel
{
    public int IdRecurso { get; set; }
    [MaxLength(200)]
    public string? Nombre { get; set; }
    public int? IdCategoria { get; set; }
    [MaxLength(200)]
    public string? TipoRecurso { get; set; }
    [JsonIgnore] public ICollection<EspacioRecursoModel> ListaEspacioRecursoEspaciorecursoRecurso { get; set; } = new List<EspacioRecursoModel>();
    [JsonIgnore] public CategoriaModel? RefCategoriaRecursosCategoria { get; set; }
}
