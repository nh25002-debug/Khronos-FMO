using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
namespace Khronos.Models;
public class GruposModel
{
    public int IdGrupo { get; set; }
    [MaxLength(100)]
    public string? Grupo { get; set; }
    public int? CantidadEstudiantes { get; set; }
    [MaxLength(100)]
    public string CodigoAsignatura { get; set; } = string.Empty;
    [MaxLength(15)]
    public string CarnetUsuario { get; set; } = string.Empty;
    [JsonIgnore] public ICollection<EstudianteGrupoModel> ListaEstudianteGrupoEstgrupoGrupo { get; set; } = new List<EstudianteGrupoModel>();
    [JsonIgnore] public AsignaturaModel? RefAsignaturaGruposAsignatura { get; set; }
    [JsonIgnore] public UsuariosModel? RefUsuariosGruposDocente { get; set; }
    [JsonIgnore] public ICollection<HorarioOrdinarioModel> ListaHorarioOrdinarioHorarioGrupo { get; set; } = new List<HorarioOrdinarioModel>();
    [JsonIgnore] public ICollection<SolicitudReservaModel> ListaSolicitudReservaSolicitudGrupo { get; set; } = new List<SolicitudReservaModel>();
}
