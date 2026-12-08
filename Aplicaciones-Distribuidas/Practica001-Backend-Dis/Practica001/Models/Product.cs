using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Practica001.Models;

[Table("PRODUCTOS")]
public class Product
{
    [Column("ID")]
    public int Id { get; set; }

    [Column("NOMBRE")]
    [Required(ErrorMessage = "El nombre es obligatorio")]
    public string Nombre { get; set; } = string.Empty;

    [Column("PRECIO")]
    [Required(ErrorMessage = "El precio es obligatorio")]
    [Range(0.01, double.MaxValue, ErrorMessage = "El precio debe ser mayor a 0")]
    public decimal Precio { get; set; }

    [Column("STOCK")]
    [Required(ErrorMessage = "El stock es obligatorio")]
    public int Stock { get; set; }

    [Column("DESCRIPCION")]
    public string? Descripcion { get; set; } = string.Empty;

    [Column("IMAGEN_URL")]
    public string? ImagenUrl { get; set; } = string.Empty;

    [Column("ACTIVO")]
    public bool Activo { get; set; } = true;

    [Timestamp]
    [Column("Versions")]
    public byte[] Versions { get; set; } = default!;
}
