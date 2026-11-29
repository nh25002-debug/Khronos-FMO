using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
namespace Khronos.Models;
public class HistorialReservaModel
{
    public int IdHistorial { get; set; }
    public int IdSolicitud { get; set; }
    [MaxLength(15)]
    public string CarnetUsuario { get; set; } = string.Empty;
    public int IdGrupo { get; set; }
    public DateOnly Fecha { get; set; }
    public TimeOnly HoraInicio { get; set; }
    public bool? AsistenciaSolicitante { get; set; }
    public TimeOnly HoraFin { get; set; }
    public int IdEspacio { get; set; }
    public DateTime FechaResolucion { get; set; }
    public TipoEstadoHistorial Estado { get; set; }
    [JsonIgnore] public SolicitudReservaModel? RefSolicitudReservaHistorialSolicitud { get; set; }
}
