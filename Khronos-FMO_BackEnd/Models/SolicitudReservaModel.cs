using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
namespace Khronos.Models;
public class SolicitudReservaModel
{
    public int IdSolicitud { get; set; }
    [MaxLength(15)]
    public string CarnetUsuario { get; set; } = string.Empty;
    public DateOnly Fecha { get; set; }
    public TimeOnly HoraInicio { get; set; }
    public TimeOnly HoraFin { get; set; }
    public int IdEspacio { get; set; }
    public int IdMotivo { get; set; }
    public DateTime FechaSolicitud { get; set; }
    public TipoEstadoSolicitud Estado { get; set; }
    public int IdGrupo { get; set; }
    [MaxLength(20)] public string? TipoSolicitud { get; set; }
    public string? Justificacion { get; set; }
    public string? RecursosRequeridos { get; set; }
    [JsonIgnore] public ICollection<HistorialModel> ListaHistorialHistorialSolicitud { get; set; } = new List<HistorialModel>();
    [JsonIgnore] public ICollection<HistorialReservaModel> ListaHistorialReservaHistorialSolicitud { get; set; } = new List<HistorialReservaModel>();
    [JsonIgnore] public EspaciosModel? RefEspaciosSolicitudEspacio { get; set; }
    [JsonIgnore] public GruposModel? RefGruposSolicitudGrupo { get; set; }
    [JsonIgnore] public MotivoModel? RefMotivoSolicitudMotivo { get; set; }
    [JsonIgnore] public UsuariosModel? RefUsuariosSolicitudUsuario { get; set; }
}
