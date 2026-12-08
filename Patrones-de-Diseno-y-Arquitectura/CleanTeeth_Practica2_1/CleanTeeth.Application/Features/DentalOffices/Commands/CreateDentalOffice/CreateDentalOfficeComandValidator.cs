using FluentValidation;

namespace CleanTeeth.Application.Features.DentalOffices.Commands.CreateDentalOffice;

public class CreateDentalOfficeComandValidator : AbstractValidator<CreateDentalOfficeCommand>
{
    public CreateDentalOfficeComandValidator()
    {
        RuleFor(p => p.Name)
            .NotEmpty().WithMessage("El nombre es requerido");
    }
}
