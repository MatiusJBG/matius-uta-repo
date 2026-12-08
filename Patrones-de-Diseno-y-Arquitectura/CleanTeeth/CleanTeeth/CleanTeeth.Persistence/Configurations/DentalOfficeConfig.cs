using CleanTeeth.Domain.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
namespace CleanTeeth.Persistence.Configurations;

internal class DentalOfficeConfig : IEntityTypeConfiguration<DentalOffice>
{
    public void Configure(EntityTypeBuilder<DentalOffice> builder)
    {
        builder.Property(prop => prop.Name)
        .HasMaxLength(150)
        .IsRequired()
        //Mini reto paso 7 R: No, el handler sigue usando la propiedad Name del entity/DTO normalmente
        .HasColumnName("OfficeName"); ;
    }
}