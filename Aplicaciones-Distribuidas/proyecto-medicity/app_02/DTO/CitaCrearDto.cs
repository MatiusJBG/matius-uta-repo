using System;

namespace app_02.DTO
{
    public class CitaCrearDto
    {
        public int IdPaciente { get; set; }
        public int IdDoctor { get; set; }
        public DateTime FechaHora { get; set; }
    }
}