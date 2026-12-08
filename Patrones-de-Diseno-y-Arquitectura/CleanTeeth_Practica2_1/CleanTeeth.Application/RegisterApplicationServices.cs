using CleanTeeth.Application.Features.DentalOffices.Commands.CreateDentalOffice;
using CleanTeeth.Application.Utilities;
using FluentValidation;
using Microsoft.Extensions.DependencyInjection;

namespace CleanTeeth.Application;

public static class RegisterApplicationServices
{
    public static IServiceCollection AddApplicationServices(
        this IServiceCollection services)
    {
        // Mediator — Transient: nueva instancia por uso
        services.AddTransient<IMediator, SimpleMediator>();

        // Handlers — Scoped: una instancia por request HTTP
        services.AddScoped<
            IRequestHandler<CreateDentalOfficeCommand, Guid>,
            CreateDentalOfficeCommandHandler>();

        // Validators — registrados para que SimpleMediator los detecte por Reflexión
        services.AddScoped<
            IValidator<CreateDentalOfficeCommand>,
            CreateDentalOfficeComandValidator>();

        // En la Práctica 2.2 se registrará aquí GetDentalOfficeDetailQueryHandler

        return services;
    }
}
