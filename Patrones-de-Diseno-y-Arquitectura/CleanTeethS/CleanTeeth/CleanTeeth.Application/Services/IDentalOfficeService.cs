using CleanTeeth.Application.Services.Dtos;

namespace CleanTeeth.Application.Services;

public interface IDentalOfficeService
{
    Task<DentalOfficeDto> GetByIdAsync(Guid id);
    Task<IEnumerable<DentalOfficeDto>> GetAllAsync();
    Task<DentalOfficeDto> CreateAsync(CreateDentalOfficeInput input);
    Task<DentalOfficeDto> UpdateAsync(Guid id, UpdateDentalOfficeInput input);
    Task DeleteAsync(Guid id);
}
