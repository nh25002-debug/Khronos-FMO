using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
namespace Khronos.Models;
public class EspacioRecursoModel
{
    public int IdEspacioRecurso { get; set; }
    public int IdEspacio { get; set; }
    public int IdRecurso { get; set; }
    public int? Cantidad { get; set; }
    [JsonIgnore] public EspaciosModel? RefEspaciosEspaciorecursoEspacio { get; set; }
    [JsonIgnore] public RecursosModel? RefRecursosEspaciorecursoRecurso { get; set; }
}
