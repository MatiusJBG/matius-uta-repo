
namespace CleanTeeth.Application.Contracts.Repositories;

public interface IRepository<T> where T : class
{
    Task<T?> GetByIdAsync(Guid id);
    Task<IEnumerable<T>> GetAllAsync();
    Task<T> AddAsync(T entity); 
    Task DeleteAsync(T entity);
    Task UpdateAsync(T entity);
}
