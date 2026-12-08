using Microsoft.Extensions.DependencyInjection;
using System.Reflection;
using FluentValidation;
using CleanTeeth.Application.Services;

namespace CleanTeeth.Application;

public static class DependencyInjection
{
    public static IServiceCollection AddApplicationServices(this IServiceCollection services)
    {
        // Register Application Services
        services.AddScoped<IDentalOfficeService, DentalOfficeService>();
        services.AddScoped<IPatientService, PatientService>();
        services.AddScoped<IDentistService, DentistService>();
        services.AddScoped<IAppointmentService, AppointmentService>();

        // Register FluentValidation validators in this assembly
        services.AddValidatorsFromAssembly(Assembly.GetExecutingAssembly());

        return services;
    }
}

