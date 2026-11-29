using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
namespace Khronos.Models;
public class BloqueoTemporalModel
{
    public int IdBloqueo { get; set; }
    public int IdEspacio { get; set; }
    [MaxLength(15)]
    public string CarnetUsuario { get; set; } = string.Empty;
    public DateOnly Fecha { get; set; }
    public TimeOnly HoraInicio { get; set; }
    public TimeOnly HoraFin { get; set; }
    [MaxLength(200)]
    public string Motivo { get; set; } = string.Empty;
    public DateTime FechaRegistro { get; set; }
    [JsonIgnore] public EspaciosModel? RefEspaciosBloqueoEspacio { get; set; }
    [JsonIgnore] public UsuariosModel? RefUsuariosBloqueoUsuario { get; set; }
}
