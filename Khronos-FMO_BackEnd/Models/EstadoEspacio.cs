using NpgsqlTypes;
namespace Khronos.Models;
public enum EstadoEspacio
{
    [PgName("Disponible")] Disponible,
    [PgName("Reservado")] Reservado,
    [PgName("En_mantenimiento")] En_mantenimiento
}
