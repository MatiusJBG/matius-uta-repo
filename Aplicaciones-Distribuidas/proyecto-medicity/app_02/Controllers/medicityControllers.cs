using app_02.DTO;
using app_02.Repositories;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using System.Threading.Tasks;

namespace app_02.Controllers
{
    [Route("api/medicity/distribuida")]
    [ApiController]
    public class medicityControllers : ControllerBase
    {
        private readonly IMedicityRepository _repository;

        public medicityControllers(IMedicityRepository repository)
        {
            _repository = repository;
        }

        // 1. GET: Vista General
        [HttpGet("view")]
        public async Task<IActionResult> GetView()
        {
            var data = await _repository.GetConsultaGeneralAsync();
            return Ok(data);
        }

        // 2. GET: Vista General de Pacientes (Nueva)
        [HttpGet("general-pacientes")]
        public async Task<IActionResult> GetGeneralPacientes()
        {
            var data = await _repository.GetVistaGeneralPacientesAsync();
            return Ok(data);
        }

        // 3. GET: Vista General de Doctores (Nueva)
        [HttpGet("general-doctores")]
        public async Task<IActionResult> GetGeneralDoctores()
        {
            var data = await _repository.GetVistaGeneralDoctoresAsync();
            return Ok(data);
        }

        // 4. POST: Insertar Doctor (SP)
        [HttpPost("sp_doctor")]
        public async Task<IActionResult> InsertarDoctor([FromBody] DoctorCrearDto dto)
        {
            try
            {
                await _repository.InsertarDoctorAsync(dto);
                return Ok(new { mensaje = "Doctor registrado correctamente" });
            }
            catch (SqlException ex)
            {
                return BadRequest(new { mensaje = ex.Message });
            }
        }

        // 5. POST: Insertar Cita Médica (SP)
        [HttpPost("sp_cita")]
        public async Task<IActionResult> InsertarCita([FromBody] CitaCrearDto dto)
        {
            try
            {
                await _repository.InsertarCitaAsync(dto);
                return Ok(new { mensaje = "Cita médica registrada correctamente" });
            }
            catch (SqlException ex)
            {
                return BadRequest(new { mensaje = ex.Message });
            }
        }

        // 6. PUT: Actualizar Cita Médica (SP)
        [HttpPut("{id}")]
        public async Task<IActionResult> ActualizarCita(int id, [FromBody] UpdateCItasDto dto)
        {
            try
            {
                await _repository.ActualizarCitaAsync(id, dto);
                return Ok(new { mensaje = "Cita médica actualizada correctamente" });
            }
            catch (SqlException ex)
            {
                return BadRequest(new { mensaje = ex.Message });
            }
        }

        // 7. PUT: Actualizar Paciente (SP)
        [HttpPut("paciente/{id}")]
        public async Task<IActionResult> ActualizarPaciente(int id, [FromBody] ActualizarPacienteDto dto)
        {
            try
            {
                await _repository.ActualizarPacienteAsync(id, dto);
                return Ok(new { mensaje = "Paciente actualizado correctamente" });
            }
            catch (SqlException ex)
            {
                return BadRequest(new { mensaje = ex.Message });
            }
        }
    }
}