using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
namespace Khronos.Models;
public class DisponibilidadEspacioModel
{
    public int IdDisponibilidad { get; set; }
    public int IdEspacio { get; set; }
    [MaxLength(200)]
    public string? Horario { get; set; }
    public EstadoEspacio Estado { get; set; }
    [JsonIgnore] public EspaciosModel? RefEspaciosDisponibilidadEspacio { get; set; }
}
