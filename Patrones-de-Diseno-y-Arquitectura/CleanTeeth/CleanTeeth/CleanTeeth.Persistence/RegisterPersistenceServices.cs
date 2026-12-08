using CleanTeeth.Application.Contracts.Persistence;
using CleanTeeth.Application.Contracts.Repositories;
using CleanTeeth.Persistence.Repositories;
using CleanTeeth.Persistence.UnitsOfWork;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
namespace CleanTeeth.Persistence;

public static class RegisterPersistenceServices
{
    public static IServiceCollection AddPersistenceServices(
    this IServiceCollection services, IConfiguration configuration)
    {
        services.AddDbContext<CleanTeethDbContext>(options =>
            options.UseSqlServer(configuration.GetConnectionString("CleanTeethConnectionString"))
        );
        services.AddScoped<IDentalOfficeRepository,
        DentalOfficeRepository>();
        services.AddScoped<IUnitOfWork, UnitOfWorkEFCore>();
        return services;

        //Mini reto paso 11 pero no esta implementado por lo que no existen las interfaces ni las clases concretas, por lo que no se pueden registrar en el contenedor de inyección de dependencias
        //services.AddScoped<IPatientRepository, PatientRepository>();
    }
}