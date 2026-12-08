
using FluentValidation.Results;
namespace CleanTeeth.Application.Exceptions;

//================================================================
//14.Permite encapsular todos los errores de validacion generados
//   por "FluentValidation"
//================================================================
public class CustomValidationException: Exception
{
    public List<String> ValidationErrors { get; set; } = [];

    public CustomValidationException(ValidationResult validationResult)
    {
        foreach (var validationError in validationResult.Errors)
        {
            ValidationErrors.Add(validationError.ErrorMessage);
        }
    }
}
