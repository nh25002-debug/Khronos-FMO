using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
namespace Khronos.Models;
public class HistorialModel
{
    public int IdHistorial { get; set; }
    public DateOnly? Fecha { get; set; }
    public DateTime FechaHora { get; set; }
    [MaxLength(100)]
    public string? Donde { get; set; }
    [MaxLength(100)]
    public string? Modificacion { get; set; }
    [MaxLength(200)]
    public string? Motivo { get; set; }
    [MaxLength(15)]
    public string? CarnetUsuario { get; set; }
    public int? IdSolicitud { get; set; }
    [JsonIgnore] public SolicitudReservaModel? RefSolicitudReservaHistorialSolicitud { get; set; }
    [JsonIgnore] public UsuariosModel? RefUsuariosHistorialUsuario { get; set; }
}
