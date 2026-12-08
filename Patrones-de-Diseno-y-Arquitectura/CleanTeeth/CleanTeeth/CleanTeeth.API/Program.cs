using CleanTeeth.API.Middlewares;
using CleanTeeth.Application;
using CleanTeeth.Persistence;

var builder = WebApplication.CreateBuilder(args);

// ── Registro de servicios ────────────────────────────────────
builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();

builder.Services.AddApplicationServices();
builder.Services.AddPersistenceServices(builder.Configuration);

var app = builder.Build();

// ── Pipeline de middlewares ──────────────────────────────────

// ✅ CORRECCIÓN DEL PROFESOR:
//app.UseCustomExceptionHandler();        // ← esta línea COMENTADA
app.UseMiddleware<ErrorHandlingMiddleware>(); // ← esta línea AGREGADA

if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI();
}

app.UseHttpsRedirection();
app.UseAuthorization();
app.MapControllers();

app.Run();