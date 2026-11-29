using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
namespace Khronos.Models;
public class HorarioOrdinarioModel
{
    public int IdHorario { get; set; }
    public int IdEspacio { get; set; }
    public int IdGrupo { get; set; }
    public TipoDiaSemana DiaSemana { get; set; }
    public TimeOnly HoraInicio { get; set; }
    public TimeOnly HoraFinalizacion { get; set; }
    public DateOnly FechaInicioVigencia { get; set; }
    public DateOnly FechaFinVigencia { get; set; }
    [JsonIgnore] public EspaciosModel? RefEspaciosHorarioEspacio { get; set; }
    [JsonIgnore] public GruposModel? RefGruposHorarioGrupo { get; set; }
}
