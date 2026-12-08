using CleanTeeth.Application.Contracts.Persistence;
using CleanTeeth.Application.Contracts.Repositories;
using CleanTeeth.Application.Exceptions;
using CleanTeeth.Application.Services.Dtos;
using CleanTeeth.Domain.Entities;

namespace CleanTeeth.Application.Services;

public class DentalOfficeService : IDentalOfficeService
{
    private readonly IDentalOfficeRepository _repository;
    private readonly IUnitOfWork _unitOfWork;

    public DentalOfficeService(IDentalOfficeRepository repository, IUnitOfWork unitOfWork)
    {
        _repository = repository;
        _unitOfWork = unitOfWork;
    }

    public async Task<DentalOfficeDto> GetByIdAsync(Guid id)
    {
        var entity = await _repository.GetByIdAsync(id);
        if (entity == null)
        {
            throw new NotFoundException($"DentalOffice con ID {id} no fue encontrado.");
        }

        return MapToDto(entity);
    }

    public async Task<IEnumerable<DentalOfficeDto>> GetAllAsync()
    {
        var entities = await _repository.GetAllAsync();
        return entities.Select(MapToDto);
    }

    public async Task<DentalOfficeDto> CreateAsync(CreateDentalOfficeInput input)
    {
        if (string.IsNullOrWhiteSpace(input.Name))
        {
            throw new NotFoundException("El nombre es requerido."); // Usando NotFoundException como ejemplo de validación según el prompt previo
        }

        var entity = new DentalOffice(input.Name, input.Address, input.Phone, input.Email);
        
        await _repository.AddAsync(entity);
        await _unitOfWork.SaveChangesAsync();

        return MapToDto(entity);
    }

    public async Task<DentalOfficeDto> UpdateAsync(Guid id, UpdateDentalOfficeInput input)
    {
        var entity = await _repository.GetByIdAsync(id);
        if (entity == null)
        {
            throw new NotFoundException($"DentalOffice con ID {id} no fue encontrado.");
        }

        entity.Update(input.Name, input.Address, input.Phone, input.Email);
        
        await _repository.UpdateAsync(entity);
        await _unitOfWork.SaveChangesAsync();

        return MapToDto(entity);
    }

    public async Task DeleteAsync(Guid id)
    {
        var entity = await _repository.GetByIdAsync(id);
        if (entity == null)
        {
            throw new NotFoundException($"DentalOffice con ID {id} no fue encontrado.");
        }

        await _repository.DeleteAsync(entity);
        await _unitOfWork.SaveChangesAsync();
    }

    private static DentalOfficeDto MapToDto(DentalOffice entity)
    {
        return new DentalOfficeDto
        {
            Id = entity.Id,
            Name = entity.Name,
            Address = entity.Address,
            Phone = entity.Phone,
            Email = entity.Email
        };
    }
}
