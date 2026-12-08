using app_02.Data;         // Corregido con el guion bajo "_"
using app_02.Repositories; // NUEVO: Importamos el repositorio que creamos
using Microsoft.EntityFrameworkCore;

var builder = WebApplication.CreateBuilder(args);

// Add services to the container.
builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();

// Configuración de CORS para que tu app de Flutter se conecte sin problemas
builder.Services.AddCors(options =>
{
    options.AddPolicy("PermitirFlutter",
        policy =>
        {
            policy.AllowAnyOrigin()
                  .AllowAnyHeader()
                  .AllowAnyMethod();
        });
});

// 1. Conexión a SQL Server (Apunta a la cadena que pusiste en appsettings.json)
builder.Services.AddDbContext<AppDbContext>(options =>
    options.UseSqlServer(builder.Configuration.GetConnectionString("DefaultConnection"))
);

// 2. NUEVO: Registrar el Repositorio para la Inyección de Dependencias
builder.Services.AddScoped<IMedicityRepository, MedicityRepository>();

var app = builder.Build();

// Configure the HTTP request pipeline.
if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI();
}

app.UseCors("PermitirFlutter");

app.UseHttpsRedirection();

app.UseAuthorization();

app.MapControllers();

app.Run();