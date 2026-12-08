using CleanTeeth.Application.Contracts.Repositories;
using Microsoft.EntityFrameworkCore;
namespace CleanTeeth.Persistence.Repositories;

public class Repository<T> : IRepository<T> where T : class
{
    private readonly CleanTeethDbContext _context;
    public Repository(CleanTeethDbContext context)
    {
        _context = context;
    }
    public Task<T> Add(T entity)
    {
        _context.Add(entity);
        return Task.FromResult(entity);
    }
    public Task Delete(T entity)
    {
        _context.Remove(entity);
        return Task.CompletedTask;
    }
    public async Task<IEnumerable<T>> GetAll()
    {
        return await _context.Set<T>().ToListAsync();
    }
    public async Task<T?> GetById(Guid id)
    {
        return await _context.Set<T>().FindAsync(id);
    }
    public Task Update(T entity)
    {
        _context.Update(entity);
        return Task.CompletedTask;
    }

    //Mini reto paso 8
    //R:Porque Add() y Delete() sólo realizan operaciones síncronas en el change tracker (_context.Add / _context.Remove) y no ejecutan I/O por sí mismas:
}