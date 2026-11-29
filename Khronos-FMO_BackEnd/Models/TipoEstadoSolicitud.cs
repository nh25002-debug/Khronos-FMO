using NpgsqlTypes;
namespace Khronos.Models;
public enum TipoEstadoSolicitud
{
    [PgName("PENDIENTE")] PENDIENTE,
    [PgName("APROBADA")] APROBADA,
    [PgName("RECHAZADA")] RECHAZADA,
    [PgName("CANCELADA")] CANCELADA
}
