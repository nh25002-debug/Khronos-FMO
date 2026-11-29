using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
namespace Khronos.Models;
public class EstudianteGrupoModel
{
    public int IdEstudianteGrupo { get; set; }
    public int IdGrupo { get; set; }
    [MaxLength(15)]
    public string IdCarnetEstudiante { get; set; } = string.Empty;
    [JsonIgnore] public EstudiantesModel? RefEstudiantesEstgrupoEstudiante { get; set; }
    [JsonIgnore] public GruposModel? RefGruposEstgrupoGrupo { get; set; }
}
