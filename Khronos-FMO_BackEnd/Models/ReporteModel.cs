using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
namespace Khronos.Models;
public class ReporteModel
{
    public int IdReporte { get; set; }
    public int IdEspacio { get; set; }
    public DateTime FechaHora { get; set; }
    [MaxLength(15)]
    public string CarnetUsuario { get; set; } = string.Empty;
    public string Descripcion { get; set; } = string.Empty;
    [MaxLength(255)]
    public string? Evidencia { get; set; }
    [MaxLength(20)]
    public string Estado { get; set; } = string.Empty;
    public DateTime? FechaResolucion { get; set; }
    public string? Resolucion { get; set; }
    [MaxLength(15)]
    public string? CarnetResolutor { get; set; }
    [JsonIgnore] public EspaciosModel? RefEspaciosReporteEspacio { get; set; }
    [JsonIgnore] public UsuariosModel? RefUsuariosReporteUsuario { get; set; }
    [JsonIgnore] public UsuariosModel? RefUsuariosTblReporteCarnetResolutor { get; set; }
}
