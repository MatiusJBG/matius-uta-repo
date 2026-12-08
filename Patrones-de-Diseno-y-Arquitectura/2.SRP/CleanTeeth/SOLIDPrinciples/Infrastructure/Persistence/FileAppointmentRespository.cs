using CleanTeeth.Domain.Entities;
using SOLIDPrinciples.Application.Interfaces;

namespace SOLIDPrinciples.Infrastructure.Persistence;

public class FileAppointmentRespository : IAppointmentRespository
{
    public void Save(Appointment appointment)
    {
        File.AppendAllText("appointments.txt", appointment.Id + Environment.NewLine);
    }

   
}
