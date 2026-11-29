using System.Text.Json.Serialization;
namespace Khronos.Models;
public class NotificacionEstudianteModel
{
 public long IdNotificacion {get;set;}
 public string IdCarnetEstudiante {get;set;} = string.Empty;
 public int? IdSolicitud {get;set;}
 public string Tipo {get;set;} = string.Empty;
 public string Mensaje {get;set;} = string.Empty;
 public DateTime FechaCreacion {get;set;}
 public DateTime? FechaLectura {get;set;}
 [JsonIgnore] public EstudiantesModel? Estudiante {get;set;}
 [JsonIgnore] public SolicitudReservaModel? Solicitud {get;set;}
}
