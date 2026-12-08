using CleanTeeth.Domain.Entities;
using SOLIDPrinciples.Application.Interfaces;

namespace SOLIDPrinciples.Infrastructure.Persistence;

internal class DataBaseAppointmentRespository : IAppointmentRespository
{
    public void Save(Appointment appointment)
    {
        Console.WriteLine($"Cita con codigo: {appointment.Id} guardada en la Base de datos");
    }
}
