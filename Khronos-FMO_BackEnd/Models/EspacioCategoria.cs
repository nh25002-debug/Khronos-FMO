using NpgsqlTypes;
namespace Khronos.Models;
public enum EspacioCategoria
{
    [PgName("Aula_de_computo")] Aula_de_computo,
    [PgName("Laboratorio_de_Quimica")] Laboratorio_de_Quimica,
    [PgName("Laboratorio_de_Fisica")] Laboratorio_de_Fisica,
    [PgName("Laboratorio_de_Biologia")] Laboratorio_de_Biologia,
    [PgName("Laboratorio_de_Medicina")] Laboratorio_de_Medicina,
    [PgName("Laboratorio_de_Ingenieria_Industrial")] Laboratorio_de_Ingenieria_Industrial
}
