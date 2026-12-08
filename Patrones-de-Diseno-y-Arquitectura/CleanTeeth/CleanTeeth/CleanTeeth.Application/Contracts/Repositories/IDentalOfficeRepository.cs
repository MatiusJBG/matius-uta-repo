using CleanTeeth.Domain.Entities;
using FluentValidation;
namespace CleanTeeth.Application.Contracts.Repositories;

public interface IDentalOfficeRepository : IRepository<DentalOffice>
{
    //mini-reto paso 11
    Task<DentalOffice?> GetByIdAsync(string name);
}
