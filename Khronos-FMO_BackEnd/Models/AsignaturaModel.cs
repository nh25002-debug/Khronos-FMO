using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
namespace Khronos.Models;
public class AsignaturaModel
{
    [MaxLength(100)]
    public string CodigoAsignatura { get; set; } = string.Empty;
    [MaxLength(100)]
    public string? Nombre { get; set; }
    [MaxLength(100)]
    public string? CodigoCarrera { get; set; }
    [JsonIgnore] public CarreraModel? RefCarreraAsignaturaCarrera { get; set; }
    [JsonIgnore] public ICollection<GruposModel> ListaGruposGruposAsignatura { get; set; } = new List<GruposModel>();
}
