using CleanTeeth.Domain.Exceptions;
using System.Text.RegularExpressions;

namespace CleanTeeth.Domain.ValueObjects;

public record Email
{
    public string Value { get; } = null!;

    string pattern = @"^[^@\s]+@[^@\s]+\.[^@\s]+$";


    public Email(string email)
    {
        if (string.IsNullOrWhiteSpace(email))
        {
            throw new BusinessRuleException($"El {nameof(email)} es requerido");
        }


        if (string.IsNullOrWhiteSpace(email) || !Regex.IsMatch(email, pattern))
        {
            throw new BusinessRuleException($"El {nameof(email)} no tiene un formato válido.");
        }

        Value = email;
    }
}
