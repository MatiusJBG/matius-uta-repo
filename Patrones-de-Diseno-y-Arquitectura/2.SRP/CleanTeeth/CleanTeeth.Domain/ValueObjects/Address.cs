using CleanTeeth.Domain.Exceptions;

namespace CleanTeeth.Domain.ValueObjects;
public record Address
{
    public string Street { get; }
    public string City { get; }
    public string ZipCode { get; }
    public Address(string street, string city, string zipCode)
    {
        if (string.IsNullOrWhiteSpace(street))
            throw new BusinessRuleException("La calle es necesario.");

        if (string.IsNullOrWhiteSpace(city))
            throw new BusinessRuleException("La ciudad es necesario.");

        if (string.IsNullOrWhiteSpace(zipCode))
            throw new BusinessRuleException("El zip es obligatorio.");

        if (zipCode.Length != 5 || !zipCode.All(char.IsDigit))
            throw new BusinessRuleException("El de debe ser de al menos 5 dígitos obligatoriamente.");

        Street = street;
        City = city;
        ZipCode = zipCode;
    }
     public override string ToString()
     {
        return $"{Street}, {City}, {ZipCode}";
     }
}