using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
namespace Khronos.Models;
public class EstudiantesModel
{
    [MaxLength(15)]
    public string IdCarnetEstudiante { get; set; } = string.Empty;
    [MaxLength(100)]
    public string Nombre { get; set; } = string.Empty;
    [MaxLength(100)]
    public string Apellido { get; set; } = string.Empty;
    [MaxLength(150)]
    public string Correo { get; set; } = string.Empty;
    [MaxLength(100)]
    public string CodigoCarrera { get; set; } = string.Empty;
    [JsonIgnore] public ICollection<EstudianteGrupoModel> ListaEstudianteGrupoEstgrupoEstudiante { get; set; } = new List<EstudianteGrupoModel>();
    [JsonIgnore] public CarreraModel? RefCarreraEstudiantesCarrera { get; set; }
}
