using CleanTeeth.Application.Features.DentalOffices.Commands.CreateDentalOffice;
using CleanTeeth.Application.Features.DentalOffices.Queries.GetDentalOfficeDetail;
using CleanTeeth.Application.Utilities;
using Microsoft.Extensions.DependencyInjection;
namespace CleanTeeth.Application;

public static class RegisterApplicationServices
{
    public static IServiceCollection AddApplicationServices(this IServiceCollection services)
    {
        services.AddTransient<IMediator, SimpleMediator>();
        services.AddScoped<IRequestHandler<CreateDentalOfficeCommand, Guid>, CreateDentalOfficeCommandHandler>();
        services.AddScoped<IRequestHandler<GetDentalOfficeDetailQuery, DentalOfficeDetailDto>, GetDentalOfficeDetailQueryHandler>();
        //services.AddScoped<IRequestHandler<DeleteDentalOfficeCommand, bool>, DeleteDentalOfficeCommandHandler>();
        return services;
    }

    
        //Detección de Errores

        //public class CreateDentalOfficeCommandHandler
        //{
        //    private readonly AppDbContext dbContext; // ← pista A
        //    // RESPUESTA PISTA A: 
        //    // 1. Convención: Los campos privados readonly deben empezar con guion bajo (ej. _dbContext).
        //    // 2. Acoplamiento: Es mala práctica inyectar la clase concreta (AppDbContext). Se debe inyectar una interfaz (ej. IAppDbContext) para aplicar principios SOLID y poder hacer pruebas unitarias.

        //    public CreateDentalOfficeCommandHandler(AppDbContext ctx)
        //    {
        //        this.dbContext = ctx;
        //    }

        //    public async Task Handle(CreateDentalOfficeCommand cmd) // ← pista B
        //    // RESPUESTA PISTA B:
        //    // Error de compilación (vinculado a la Pista D). El método indica que retorna 'Task' (que equivale a void o "nada" en asíncrono), 
        //    // pero más abajo se intenta retornar un objeto. Para arreglarlo, debería ser 'Task<DentalOffice>'.
        //    {


        //        if (cmd.Name.Length < 3) // ← pista C
        //        // RESPUESTA PISTA C: 
        //        // 1. Riesgo de caída (NullReferenceException): Si cmd.Name llega como nulo, la aplicación se romperá al evaluar .Length.
        //        // 2. Mala práctica: Se está lanzando una excepción genérica (Exception). Debería ser una específica como 'ArgumentException' o, idealmente en CQRS, validarse antes usando librerías como FluentValidation.
        //            throw new Exception("Nombre muy corto");

        //        var office = new DentalOffice(cmd.Name);
        //        dbContext.DentalOffices.Add(office);
        //        await dbContext.SaveChangesAsync();
        
        //        return office; // ← pista D
        //        // RESPUESTA PISTA D:
        //        // Error de compilación (vinculado a la Pista B). Estás intentando retornar la variable 'office', 
        //        // lo cual es imposible porque la firma del método en la pista B dice que no retorna nada (Task).
        //    }
        //}
     


}