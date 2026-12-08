using Microsoft.EntityFrameworkCore;
using Practica001.Data;
using Practica001.Interfaces;
using Practica001.Models;

namespace Practica001.Services;

public class ProductoService : IProductoService
{
    private readonly AppDbContext _context;

    public ProductoService(AppDbContext context)
    {
        _context = context;
    }

    public async Task<IEnumerable<Product>> GetAllAsync()
    {
        return await _context.Products.ToListAsync();
    }

    public async Task<Product?> GetByIdAsync(int id)
    {
        return await _context.Products.FindAsync(id);
    }

    public async Task UpdateAsync(int id, Product producto, byte[] versions)
    {
        if (id != producto.Id) throw new ArgumentException("Id no coincide");
        Validar(producto);

        try
        {
            _context.Attach(producto);

            _context.Entry(producto).Property(p => p.Nombre).IsModified = true;
            _context.Entry(producto).Property(p => p.Precio).IsModified = true;
            _context.Entry(producto).Property(p => p.Stock).IsModified = true;

            _context.Entry(producto).Property(p => p.Versions).OriginalValue = versions;

            await _context.SaveChangesAsync();
        }
        catch (DbUpdateConcurrencyException)
        {
            throw new InvalidOperationException(
                "Conflicto de concurrencia: otro usuario modificó el producto antes."
            );
        }
    }

    public async Task AddAsync(Product producto)
    {
        Validar(producto);
        _context.Products.Add(producto);
        await _context.SaveChangesAsync();
    }

    public async Task DeleteAsync(int id)
    {
        var p = await _context.Products.FindAsync(id);
        if (p != null)
        {
            _context.Products.Remove(p);
            await _context.SaveChangesAsync();
        }
    }

    private void Validar(Product producto)
    {
        if (string.IsNullOrWhiteSpace(producto.Nombre))
            throw new ArgumentException("El nombre es requerido");
        if (producto.Precio <= 0)
            throw new ArgumentException("El precio debe ser mayor a cero");
        if (producto.Stock < 0)
            throw new ArgumentException("El stock no puede ser negativo");
    }
}
