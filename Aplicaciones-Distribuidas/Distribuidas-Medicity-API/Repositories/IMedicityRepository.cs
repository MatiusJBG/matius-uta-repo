using app_02.DTO;
using app_02.Views;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace app_02.Repositories
{
    public interface IMedicityRepository
    {
        // GETs (Vistas)
        Task<IEnumerable<ConsultaGeneral>> GetConsultaGeneralAsync();
        Task<IEnumerable<VistaGeneralPaciente>> GetVistaGeneralPacientesAsync();
        Task<IEnumerable<VistaGeneralDoctor>> GetVistaGeneralDoctoresAsync();

        // POSTs (Procedimientos Almacenados)
        Task InsertarDoctorAsync(DoctorCrearDto doctor);
        Task InsertarCitaAsync(CitaCrearDto cita);

        // PUTs (Procedimientos Almacenados)
        Task ActualizarCitaAsync(int id, UpdateCItasDto cita);
        Task ActualizarPacienteAsync(int id, ActualizarPacienteDto paciente);
    }
}