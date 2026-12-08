using CleanTeeth.Domain.Exceptions;
using CleanTeeth.Domain.ValueObjects;
using System.Net;

namespace CleanTeeth.Domain.Entities;

public class Patient
{
    public Guid Id { get; private set; }
    public string Name { get; private set; } = null!;
    public Email Email { get; private set; } = null!;
    public Address Address { get; private set; }
    public PhoneNumber PhoneNumber { get; private set; }

    public Patient(string name, Email email, Address address, PhoneNumber phoneNumber)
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
}
