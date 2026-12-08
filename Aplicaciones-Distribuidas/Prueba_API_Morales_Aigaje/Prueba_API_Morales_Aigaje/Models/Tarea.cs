using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Prueba_API_Morales_Aigaje.Models
{
    [Table("Tareas")]
    public class Tarea
    {
        [Key]
        public int Id { get; set; }

        [Required(ErrorMessage = "El título es obligatorio.")]
        [StringLength(150)]
        public string Titulo { get; set; } = null!;

        [StringLength(500)]
        public string? Descripcion { get; set; }

        [Required(ErrorMessage = "La prioridad es obligatoria.")]
        [StringLength(20)]
        [RegularExpression("^(Alta|Media|Baja)$", ErrorMessage = "La prioridad debe ser 'Alta', 'Media' o 'Baja'.")]
        public string Prioridad { get; set; } = null!;
    }
}
