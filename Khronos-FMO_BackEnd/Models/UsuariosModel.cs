using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
namespace Khronos.Models;
public class UsuariosModel
{
    [MaxLength(15)]
    public string CarnetUsuario { get; set; } = string.Empty;
    public int? IdPerfil { get; set; }
    [MaxLength(15)] public string? CarnetEstudianteVinculado { get; set; }
    [JsonIgnore] public EstudiantesModel? EstudianteVinculado { get; set; }
    [JsonIgnore]
    [MaxLength(100)]
    public string Contrasena { get; set; } = string.Empty;
    public int IdRol { get; set; }
    [JsonIgnore] public ICollection<BloqueoTemporalModel> ListaBloqueoTemporalBloqueoUsuario { get; set; } = new List<BloqueoTemporalModel>();
    [JsonIgnore] public ICollection<EspaciosModel> ListaEspaciosEspaciosUsuario { get; set; } = new List<EspaciosModel>();
    [JsonIgnore] public ICollection<GruposModel> ListaGruposGruposDocente { get; set; } = new List<GruposModel>();
    [JsonIgnore] public ICollection<HistorialModel> ListaHistorialHistorialUsuario { get; set; } = new List<HistorialModel>();
    [JsonIgnore] public ICollection<ReporteModel> ListaReporteReporteUsuario { get; set; } = new List<ReporteModel>();
    [JsonIgnore] public ICollection<SolicitudReservaModel> ListaSolicitudReservaSolicitudUsuario { get; set; } = new List<SolicitudReservaModel>();
    [JsonIgnore] public PerfilModel? RefPerfilUsuariosPerfil { get; set; }
    [JsonIgnore] public RolModel? RefRolUsuariosRol { get; set; }
    [JsonIgnore] public ICollection<ReporteModel> ListaReporteTblReporteCarnetResolutor { get; set; } = new List<ReporteModel>();
}
