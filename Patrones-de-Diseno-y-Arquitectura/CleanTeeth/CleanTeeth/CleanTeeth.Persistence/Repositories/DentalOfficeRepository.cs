using CleanTeeth.Application.Contracts.Repositories;
using CleanTeeth.Domain.Entities;
namespace CleanTeeth.Persistence.Repositories;

public class DentalOfficeRepository : Repository<DentalOffice>, IDentalOfficeRepository
{
    public DentalOfficeRepository(CleanTeethDbContext context) : base(context) { }

    public Task<IEnumerable<DentalOffice>> FindByNameAsync(string name, CancellationToken cancellationToken = default)
    {
        throw new NotImplementedException();
    }

    public Task<DentalOffice?> GetByIdAsync(string name)
    {
        throw new NotImplementedException();
    }
}
