using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Storage;
using Npgsql;
namespace Khronos.Data;
public class Procedimientos(AppDbContext context)
{
    // CALL devuelve una fila con el parámetro OUT. Los valores se parametrizan.
    public async Task<string> Ejecutar(string sql, params NpgsqlParameter[] parametros)
    {
        var conexion = (NpgsqlConnection)context.Database.GetDbConnection();
        bool abrir = conexion.State != System.Data.ConnectionState.Open;
        if (abrir) await conexion.OpenAsync();
        try
        {
            await using var comando = new NpgsqlCommand(sql, conexion, (NpgsqlTransaction?)context.Database.CurrentTransaction?.GetDbTransaction());
            comando.Parameters.AddRange(parametros);
            return (await comando.ExecuteScalarAsync())?.ToString() ?? "OK";
        }
        finally { if (abrir) await conexion.CloseAsync(); }
    }
    public static NpgsqlParameter P(string nombre, object? valor) => valor is null ? new NpgsqlParameter(nombre, NpgsqlTypes.NpgsqlDbType.Text) { Value = DBNull.Value } : new NpgsqlParameter(nombre, valor);
}
