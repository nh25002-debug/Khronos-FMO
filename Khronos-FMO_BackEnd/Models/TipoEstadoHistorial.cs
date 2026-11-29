using NpgsqlTypes;
namespace Khronos.Models;
public enum TipoEstadoHistorial
{
    [PgName("APROBADA")] APROBADA,
    [PgName("RECHAZADA")] RECHAZADA,
    [PgName("CANCELADA")] CANCELADA,
    [PgName("NO_ASISTIO")] NO_ASISTIO
}
