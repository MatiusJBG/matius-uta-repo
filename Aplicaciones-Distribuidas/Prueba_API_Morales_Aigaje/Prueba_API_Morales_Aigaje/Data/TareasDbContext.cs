using Microsoft.EntityFrameworkCore;
using Prueba_API_Morales_Aigaje.Models;

namespace Prueba_API_Morales_Aigaje.Data
{
    public class TareasDbContext : DbContext
    {
        public TareasDbContext(DbContextOptions<TareasDbContext> options)
            : base(options)
        {
        }

        public DbSet<Tarea> Tareas { get; set; } = null!;

        protected override void OnModelCreating(ModelBuilder modelBuilder)
        {
            base.OnModelCreating(modelBuilder);
            
            // Add check constraint mapping if we want to reflect the DB constraints, 
            // though not strictly necessary since the DB already exists.
        }
    }
}
