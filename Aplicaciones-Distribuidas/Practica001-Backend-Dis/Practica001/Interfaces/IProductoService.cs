using Practica001.Models;

namespace Practica001.Interfaces;

public interface IProductoService
{
    Task<IEnumerable<Product>> GetAllAsync();
    Task<Product?> GetByIdAsync(int id);
    Task UpdateAsync(int id, Product producto, byte[] versions);
    Task AddAsync(Product producto);
    Task DeleteAsync(int id);
}
