using CleanTeeth.Domain.Exceptions;
using CleanTeeth.Domain.ValueObjects;

namespace CleanTeeth.Domain.Entities;

public class Dentist
{
    public Guid Id { get; set; }
    public string Name { get; set; } = null!;
    public Email Email { get; set; } = null!;

    public Dentist (string name, string email)
    {
        if (string.IsNullOrWhiteSpace(name))
        {
            throw new BusinessRuleException($"El {nameof(name)} del dentista es obligatorio");
        }
        if (string.IsNullOrWhiteSpace(email))
        {
            throw new BusinessRuleException($"El {nameof(email)} del dentista es obligatorio");
        }
        if (email.Contains("@") == false)
        {
            throw new BusinessRuleException($"El {nameof(email)} del dentista debe ser un correo electrónico válido");
        }
    }
    
}
