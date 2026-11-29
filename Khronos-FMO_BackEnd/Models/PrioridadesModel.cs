using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
namespace Khronos.Models;
public class PrioridadesModel
{
    public int IdPrioridad { get; set; }
    [MaxLength(200)]
    public string? Nombre { get; set; }
    [MaxLength(200)]
    public string? NivelDePrioridad { get; set; }
    [JsonIgnore] public ICollection<MotivoModel> ListaMotivoMotivoPrioridad { get; set; } = new List<MotivoModel>();
}
