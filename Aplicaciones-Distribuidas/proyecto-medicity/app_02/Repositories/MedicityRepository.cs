using app_02.Data;
using app_02.DTO;
using app_02.Views;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace app_02.Repositories
{
    public class MedicityRepository : IMedicityRepository
    {
        private readonly AppDbContext _context;

        public MedicityRepository(AppDbContext context)
        {
            _context = context;
        }

        public async Task<IEnumerable<ConsultaGeneral>> GetConsultaGeneralAsync()
        {
            return await _context.ConsultaGeneral.ToListAsync();
        }

        public async Task<IEnumerable<VistaGeneralPaciente>> GetVistaGeneralPacientesAsync()
        {
            return await _context.VistaGeneralPacientes.ToListAsync();
        }

        public async Task<IEnumerable<VistaGeneralDoctor>> GetVistaGeneralDoctoresAsync()
        {
            return await _context.VistaGeneralDoctores.ToListAsync();
        }

        public async Task InsertarDoctorAsync(DoctorCrearDto doctor)
        {
            var pNombre = new SqlParameter("@NOMBRE", doctor.Nombre);
            var pEspecialidad = new SqlParameter("@ID_ESPECIALIDAD", doctor.IdEspecialidad);
            var pCiudad = new SqlParameter("@ID_CIUDAD", doctor.IdCiudad);

            await _context.Database.ExecuteSqlRawAsync(
                "EXEC sp_InsertarDoctor @NOMBRE, @ID_ESPECIALIDAD, @ID_CIUDAD",
                pNombre, pEspecialidad, pCiudad);
        }

        public async Task InsertarCitaAsync(CitaCrearDto cita)
        {
            var pPaciente = new SqlParameter("@ID_PACIENTE", cita.IdPaciente);
            var pDoctor = new SqlParameter("@ID_DOCTOR", cita.IdDoctor);
            var pFecha = new SqlParameter("@FECHAHORA", cita.FechaHora);

            await _context.Database.ExecuteSqlRawAsync(
                "EXEC sp_InsertarCitaMedica @ID_PACIENTE, @ID_DOCTOR, @FECHAHORA",
                pPaciente, pDoctor, pFecha);
        }

        public async Task ActualizarCitaAsync(int id, UpdateCItasDto cita)
        {
            var pId = new SqlParameter("@ID", id);
            var pPaciente = new SqlParameter("@ID_PACIENTE", cita.IdPaciente);
            var pDoctor = new SqlParameter("@ID_DOCTOR", cita.IdDoctor);
            var pFecha = new SqlParameter("@FECHAHORA", cita.FechaHora);

            await _context.Database.ExecuteSqlRawAsync(
                "EXEC sp_ActualizarCitaMedica @ID, @ID_PACIENTE, @ID_DOCTOR, @FECHAHORA",
                pId, pPaciente, pDoctor, pFecha);
        }

        public async Task ActualizarPacienteAsync(int id, ActualizarPacienteDto paciente)
        {
            var pId = new SqlParameter("@ID", id);
            var pNombre = new SqlParameter("@NOMBRE", paciente.Nombre);
            var pDireccion = new SqlParameter("@DIRECCION", paciente.Direccion);

            await _context.Database.ExecuteSqlRawAsync(
                "EXEC sp_ActualizarPaciente @ID, @NOMBRE, @DIRECCION",
                pId, pNombre, pDireccion);
        }
    }
}