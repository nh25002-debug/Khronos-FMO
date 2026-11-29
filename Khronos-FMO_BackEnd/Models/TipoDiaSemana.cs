using NpgsqlTypes;
namespace Khronos.Models;
public enum TipoDiaSemana
{
    [PgName("Lunes")] Lunes,
    [PgName("Martes")] Martes,
    [PgName("Miercoles")] Miercoles,
    [PgName("Jueves")] Jueves,
    [PgName("Viernes")] Viernes,
    [PgName("Sabado")] Sabado
}
