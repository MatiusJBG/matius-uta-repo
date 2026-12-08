using Microsoft.EntityFrameworkCore;
using app_02.Views;

namespace app_02.Data
{
    public class AppDbContext : DbContext
    {
        public AppDbContext(DbContextOptions<AppDbContext> options) : base(options) { }

        public DbSet<ConsultaGeneral> ConsultaGeneral { get; set; }
        public DbSet<VistaGeneralDoctor> VistaGeneralDoctores { get; set; }
        public DbSet<VistaGeneralPaciente> VistaGeneralPacientes { get; set; }

        protected override void OnModelCreating(ModelBuilder modelBuilder)
        {
            base.OnModelCreating(modelBuilder);

            modelBuilder.Entity<ConsultaGeneral>(entity =>
            {
                entity.HasNoKey();
                entity.ToView("consulta_general");
            });

            modelBuilder.Entity<VistaGeneralDoctor>(entity =>
            {
                entity.HasNoKey();
                entity.ToView("VW_GENERAL_DOCTORES");
            });

            modelBuilder.Entity<VistaGeneralPaciente>(entity =>
            {
                entity.HasNoKey();
                entity.ToView("VW_GENERAL_PACIENTES");
            });
        }
    }
}