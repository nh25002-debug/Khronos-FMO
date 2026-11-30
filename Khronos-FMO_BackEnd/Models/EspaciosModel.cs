using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
namespace Khronos.Models;
public class EspaciosModel
{
    public int IdEspacio { get; set; }
    [MaxLength(200)]
    public string? NombreEspacio { get; set; }
    public int? IdUbicacion { get; set; }
    public int? Capacidad { get; set; }
    [Range(0,365)] public int DiasAnticipacion { get; set; }
    [MaxLength(15)]
    public string? CarnetUsuario { get; set; }
    public EstadoEspacio? Estado { get; set; }
    [JsonIgnore] public ICollection<BloqueoTemporalModel> ListaBloqueoTemporalBloqueoEspacio { get; set; } = new List<BloqueoTemporalModel>();
    [JsonIgnore] public ICollection<CategoriaEspacioModel> ListaCategoriaEspacioCatespacioEspacio { get; set; } = new List<CategoriaEspacioModel>();
    [JsonIgnore] public ICollection<DisponibilidadEspacioModel> ListaDisponibilidadEspacioDisponibilidadEspacio { get; set; } = new List<DisponibilidadEspacioModel>();
    [JsonIgnore] public ICollection<EspacioRecursoModel> ListaEspacioRecursoEspaciorecursoEspacio { get; set; } = new List<EspacioRecursoModel>();
    [JsonIgnore] public UbicacionModel? RefUbicacionEspaciosUbicacion { get; set; }
    [JsonIgnore] public UsuariosModel? RefUsuariosEspaciosUsuario { get; set; }
    [JsonIgnore] public ICollection<HorarioOrdinarioModel> ListaHorarioOrdinarioHorarioEspacio { get; set; } = new List<HorarioOrdinarioModel>();
    [JsonIgnore] public ICollection<ReporteModel> ListaReporteReporteEspacio { get; set; } = new List<ReporteModel>();
    [JsonIgnore] public ICollection<SolicitudReservaModel> ListaSolicitudReservaSolicitudEspacio { get; set; } = new List<SolicitudReservaModel>();
}
