namespace CleanTeeth.Application.Contracts.Repositories;
//========================================================
//3. Interfaz generica para todas las entidades  
//========================================================
public interface IRepository<T> where T : class
{
    Task<T?> GetId(Guid id);
    Task<IEnumerable<T>> GetAll();
    Task<T> Add(T entity);
    Task Delete(T entity);
    Task Update(T entity);
}
