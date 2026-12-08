using Microsoft.EntityFrameworkCore;
using Practica001.Data;
using Practica001.Interfaces;
using Practica001.Services;

var builder = WebApplication.CreateBuilder(args);

// Add services to the container.
builder.Services.AddControllers();

// Inyeccion de dependencias del servicio
builder.Services.AddScoped<IProductoService, ProductoService>();

// === 1. AGREGAR LA CONFIGURACION DE CORS ===
builder.Services.AddCors(options =>
{
    options.AddPolicy("AllowAll", policy =>
    {
        policy.AllowAnyOrigin()
              .AllowAnyMethod()
              .AllowAnyHeader();
    });
});
// ===========================================

builder.Services.AddDbContext<AppDbContext>(
    options =>
    options.UseSqlServer(
        builder.Configuration.GetConnectionString("nombreConexion")
        )
    );

var app = builder.Build();

app.UseHttpsRedirection();

// === 2. HABILITAR CORS ===
app.UseCors("AllowAll");
// =========================

app.UseAuthorization();

app.MapControllers();

app.Run();
