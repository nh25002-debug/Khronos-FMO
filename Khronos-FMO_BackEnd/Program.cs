
using Khronos.Data;
using Khronos.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.AspNetCore.Authentication.Cookies;
using Npgsql;
using System.Text.Json.Serialization;

var builder = WebApplication.CreateBuilder(args);

// CONEXIÓN A POSTGRESQL
var connection = builder.Configuration.GetConnectionString("Khronos")
    ?? throw new InvalidOperationException(
        "Configure la conexión Khronos");

// ENTITY FRAMEWORK Y TIPOS ENUM DE POSTGRESQL
builder.Services.AddDbContext<AppDbContext>(o =>
    o.UseNpgsql(connection, npg =>
    {
        npg.MapEnum<EspacioCategoria>(
            "espacio_categoria", "public");

        npg.MapEnum<EstadoEspacio>(
            "estado_espacio", "public");

        npg.MapEnum<TipoDiaSemana>(
            "tipo_dia_semana", "public");

        npg.MapEnum<TipoEstadoHistorial>(
            "tipo_estado_historial", "public");

        npg.MapEnum<TipoEstadoSolicitud>(
            "tipo_estado_solicitud", "public");
    }));

// CONTROLADORES Y CONFIGURACIÓN JSON
builder.Services.AddControllers()
    .AddJsonOptions(o =>
        o.JsonSerializerOptions.Converters.Add(
            new JsonStringEnumConverter()));

builder.Services.AddOpenApi();

// CONFIGURACIÓN CORS
builder.Services.AddCors(o =>
    o.AddPolicy("Angular", p =>
        p.WithOrigins("http://localhost:4200")
            .AllowAnyHeader()
            .AllowAnyMethod()
            .AllowCredentials()));

// AUTENTICACIÓN MEDIANTE COOKIES
builder.Services
    .AddAuthentication(
        CookieAuthenticationDefaults.AuthenticationScheme)
    .AddCookie(o =>
    {
        o.Cookie.HttpOnly = true;
        o.Cookie.SameSite = SameSiteMode.Strict;

        // Verificar que el usuario conserve su rol actual
        o.Events.OnValidatePrincipal = async c =>
        {
            var id = c.Principal?
                .FindFirst(
                    System.Security.Claims.ClaimTypes.NameIdentifier)?
                .Value;

            var rol = c.Principal?
                .FindFirst(
                    System.Security.Claims.ClaimTypes.Role)?
                .Value;

            var db = c.HttpContext.RequestServices
                .GetRequiredService<AppDbContext>();

            var actual = await db.Usuarios
                .AsNoTracking()
                .Where(u => u.CarnetUsuario == id)
                .Select(u => u.RefRolUsuariosRol!.Rol)
                .SingleOrDefaultAsync();

            if (!string.Equals(
                actual,
                rol,
                StringComparison.OrdinalIgnoreCase))
            {
                c.RejectPrincipal();
            }
        };

        // Usuario no autenticado
        o.Events.OnRedirectToLogin = c =>
        {
            c.Response.StatusCode = 401;
            return Task.CompletedTask;
        };

        // Usuario sin permisos
        o.Events.OnRedirectToAccessDenied = c =>
        {
            c.Response.StatusCode = 403;
            return Task.CompletedTask;
        };
    });

// AUTORIZACIÓN Y PROCEDIMIENTOS
builder.Services.AddAuthorization();

builder.Services.AddScoped<Khronos.Data.Procedimientos>();

var app = builder.Build();

// UTILIDAD LOCAL PARA ESTABLECER CONTRASEÑAS
// No es accesible mediante HTTP.
if (args.Length == 2 && args[0] == "--establecer-clave")
{
    var clave = Environment.GetEnvironmentVariable(
        "KHRONOS_NUEVA_CLAVE");

    if (string.IsNullOrEmpty(clave) &&
        !Console.IsInputRedirected)
    {
        Console.Write(
            "Nueva contraseña (mínimo 8 caracteres): ");

        var texto = new System.Text.StringBuilder();

        while (true)
        {
            var tecla = Console.ReadKey(intercept: true);

            if (tecla.Key == ConsoleKey.Enter)
            {
                break;
            }

            if (tecla.Key == ConsoleKey.Backspace)
            {
                if (texto.Length > 0)
                {
                    texto.Length--;
                }
            }
            else if (!char.IsControl(tecla.KeyChar))
            {
                texto.Append(tecla.KeyChar);
            }
        }

        Console.WriteLine();

        clave = texto.ToString();
    }

    if (string.IsNullOrWhiteSpace(clave) ||
        clave.Length < 8 ||
        System.Text.Encoding.UTF8.GetByteCount(clave) > 72)
    {
        throw new InvalidOperationException(
            "Configure KHRONOS_NUEVA_CLAVE " +
            "(8 caracteres mínimo, 72 bytes máximo).");
    }

    using var scope = app.Services.CreateScope();

    var db = scope.ServiceProvider
        .GetRequiredService<AppDbContext>();

    var usuario = await db.Usuarios.FindAsync(args[1])
        ?? throw new InvalidOperationException(
            "Cuenta no encontrada.");

    usuario.Contrasena =
        BCrypt.Net.BCrypt.HashPassword(clave);

    await db.SaveChangesAsync();

    Console.WriteLine("Contraseña actualizada.");

    return;
}

// MANEJO DE ERRORES DE BASE DE DATOS
app.Use(async (ctx, next) =>
{
    try
    {
        await next();
    }
    catch (Exception ex) when (
        ex is PostgresException ||
        ex is DbUpdateException)
    {
        if (ctx.Response.HasStarted)
        {
            throw;
        }

        var pg = ex as PostgresException
            ?? ex.InnerException as PostgresException;

        app.Logger.LogWarning(
            ex, "Error de base de datos");

        ctx.Response.StatusCode =
            pg?.SqlState is "P0001" or "40001" or "40P01"
                ? 409
                : pg?.SqlState?.StartsWith("23") == true
                    ? 409
                    : 500;

        var mensaje = pg?.SqlState switch
        {
            "P0001" => pg.MessageText,

            "23505" when pg.ConstraintName ==
                "uq_categoria_espacio_tipo"
                => "Esta categoría y tipo ya están asignados al espacio académico.",

            "23505" => "El registro ya existe.",

            "23503" =>
                "El registro tiene relaciones con otros datos. " +
                "Quite las asociaciones permitidas antes de eliminarlo.",

            _ => ctx.Response.StatusCode == 409
                ? "La operación incumple una regla de la base de datos " +
                  "o existe un conflicto concurrente."
                : "Error de base de datos."
        };

        await ctx.Response.WriteAsJsonAsync(
            new { mensaje });
    }
});

// OPENAPI ÚNICAMENTE EN DESARROLLO
if (app.Environment.IsDevelopment())
{
    app.MapOpenApi();
}

// SERVIR ANGULAR DESDE WWWROOT
app.UseDefaultFiles();

app.UseStaticFiles();

// CONFIGURACIÓN DE SEGURIDAD
app.UseCors("Angular");

app.UseAuthentication();

app.UseAuthorization();

// ENDPOINTS DE LA API
app.MapControllers();

// DEVOLVER 404 PARA ENDPOINTS API INEXISTENTES
app.MapFallback(
    "/api/{**path}",
    () => Results.NotFound());

// ENRUTAMIENTO DE ANGULAR
// Permite acceder directamente a /login,
// /administrador, /docentes y demás rutas.
app.MapFallbackToFile("index.html");

// INICIAR LA APLICACIÓN
app.Run();
