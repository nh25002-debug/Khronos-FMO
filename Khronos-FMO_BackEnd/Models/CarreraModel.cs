using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
namespace Khronos.Models;
public class CarreraModel
{
    public int IdCarrera { get; set; }
    [MaxLength(100)]
    public string CodigoCarrera { get; set; } = string.Empty;
    [MaxLength(200)]
    public string? Nombre { get; set; }
    [JsonIgnore] public ICollection<AsignaturaModel> ListaAsignaturaAsignaturaCarrera { get; set; } = new List<AsignaturaModel>();
    [JsonIgnore] public ICollection<EstudiantesModel> ListaEstudiantesEstudiantesCarrera { get; set; } = new List<EstudiantesModel>();
}
