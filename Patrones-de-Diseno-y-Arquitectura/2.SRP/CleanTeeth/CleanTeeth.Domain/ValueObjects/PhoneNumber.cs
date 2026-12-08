using CleanTeeth.Domain.Exceptions;

namespace CleanTeeth.Domain.ValueObjects;

public record PhoneNumber
{
    public string Value { get; }
    public PhoneNumber(string phoneNumber)
    {
        if (string.IsNullOrWhiteSpace(phoneNumber))
        {
            throw new BusinessRuleException("El número de teléfono es obligatorio.");
        }
        // Extraer solo los dígitos
        var digits = new string(phoneNumber.Where(char.IsDigit).ToArray());

        if (digits.Length < 10)
        {
            throw new BusinessRuleException("El numero de telefono no tiene la longitud necesario.");
        }
        // Validar que solo contenga caracteres permitidos
        var allowedChars = "0123456789+- ()";
        if (phoneNumber.Any(c => !allowedChars.Contains(c)))
        {
            throw new BusinessRuleException("El numero de teléfono no debe contener caracteres.");
        }
        Value = phoneNumber;
     }
}
