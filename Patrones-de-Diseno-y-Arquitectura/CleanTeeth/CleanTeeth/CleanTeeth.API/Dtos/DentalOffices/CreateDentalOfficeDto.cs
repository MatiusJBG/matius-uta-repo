using System.ComponentModel.DataAnnotations;

namespace CleanTeeth.API.Dtos.DentalOffices;

public class CreateDentalOfficeDto
{
    [Required(ErrorMessage = "El nombre del consultorio es obligatorio.")]
    [StringLength(200, MinimumLength = 2,
        ErrorMessage = "El nombre debe tener entre 2 y 200 caracteres.")]
    public required string Name { get; set; }
}