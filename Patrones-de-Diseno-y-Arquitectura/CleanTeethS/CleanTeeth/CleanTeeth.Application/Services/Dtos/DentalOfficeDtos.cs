namespace CleanTeeth.Application.Services.Dtos;

public class DentalOfficeDto
{
    public Guid Id { get; set; }
    public string Name { get; set; } = null!;
    public string? Address { get; set; }
    public string? Phone { get; set; }
    public string? Email { get; set; }
}

public record CreateDentalOfficeInput(string Name, string? Address, string? Phone, string? Email);

public record UpdateDentalOfficeInput(string Name, string? Address, string? Phone, string? Email);
