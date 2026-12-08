using FluentValidation.Results; 
namespace CleanTeeth.Application.Exceptions;
//=================================================================
// 14. PERMITE ENCAPSULAR TODOS LOS ERRORES DE VALIDACIÓN
//      GENERADOS POR LA LIBRERÍA FLUENTVALIDATION EN UNA SOLA EXCEPTION
//=================================================================

public class CustomValidatorException : Exception
{
    public List<string> ValidationError { get; set; } = [];

    public CustomValidatorException(ValidationResult validationResult)
    {
        foreach (var validatorError in validationResult.Errors)
        {
            ValidationError.Add(validatorError.ErrorMessage);

        }

    }
}
