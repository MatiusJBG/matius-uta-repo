using System;

namespace app_02.Views
{
    public class VistaGeneralPaciente
    {
        public int IdPaciente { get; set; }
        public string Paciente { get; set; }
        public string Direccion { get; set; }
        public DateTime FechaNacimiento { get; set; }
        public string FechaCita { get; set; }
        public string Doctor { get; set; }
        public string Diagnostico { get; set; }
    }
}