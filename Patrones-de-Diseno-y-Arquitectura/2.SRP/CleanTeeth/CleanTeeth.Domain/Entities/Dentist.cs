using CleanTeeth.Domain.Enums;
using CleanTeeth.Domain.Exceptions;
using CleanTeeth.Domain.ValueObjects;

namespace CleanTeeth.Domain.Entities;

public class Dentist
{
    public Guid Id { get; private set; }
    public string Name { get; private set; } = null!;
    public Email Email { get; private set; } = null!;
    public Address Address { get; private set; }
    public PhoneNumber PhoneNumber { get; private set; }
    //// Esta es privada, la usas internamente para modificar
    private readonly List<Specialty> _specialties = new();
    // Esta es pública, la expones hacia afuera como solo lectura
    public IReadOnlyList<Specialty> Specialties => _specialties;

    public Dentist(string name, Email email, Address address, PhoneNumber phoneNumber )
    {
        if (string.IsNullOrWhiteSpace(name))
        {
            throw new BusinessRuleException($"El {nameof(name)} es requerido");
        }

        if (email is null)
        {
            throw new BusinessRuleException($"El {nameof(email)} es requerido");
        }

        if (address is null)
        {
            throw new BusinessRuleException($"El {nameof(address)} es requerido");
        }

        if (phoneNumber is null)
        {
            throw new BusinessRuleException($"El {nameof(phoneNumber)} es requerido");
        }

        Id = Guid.CreateVersion7();
        Name = name;
        Email = email;
        Address = address;
        PhoneNumber = phoneNumber;



    }

    public void AddSpecialty (Specialty specialty)
    {
        if (_specialties.Contains(specialty))
        {
            throw new BusinessRuleException($"El dentista ya tiene la especialidad {specialty}");
        }

        _specialties.Add(specialty);

    }

}

