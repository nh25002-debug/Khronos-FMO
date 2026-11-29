using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
namespace Khronos.Models;
public class CategoriaEspacioModel
{
    public int IdCategoriaEspacio { get; set; }
    public int IdCategoria { get; set; }
    public int IdEspacio { get; set; }
    public EspacioCategoria Categoria { get; set; }
    [JsonIgnore] public CategoriaModel? RefCategoriaCatespacioCategoria { get; set; }
    [JsonIgnore] public EspaciosModel? RefEspaciosCatespacioEspacio { get; set; }
}
