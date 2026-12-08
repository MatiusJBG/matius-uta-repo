namespace CleanTeeth.Domain.Entities;

public class Patient
{
    public Guid Id { get; private set; }
    public string Name { get; private set; } = null!;
    public string Email { get; private set; } = null!;

    public Patient (string name, string email)
    {
        Name = name;
        Email = email;
        Id = Guid.NewGuid();
    }
}
