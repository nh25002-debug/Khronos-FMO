using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
namespace Khronos.Models;
public class MotivoModel
{
    public int IdMotivo { get; set; }
    [MaxLength(150)]
    public string? Motivo { get; set; }
    public int IdPrioridad { get; set; }
    [JsonIgnore] public PrioridadesModel? RefPrioridadesMotivoPrioridad { get; set; }
    [JsonIgnore] public ICollection<SolicitudReservaModel> ListaSolicitudReservaSolicitudMotivo { get; set; } = new List<SolicitudReservaModel>();
}
