using CleanTeeth.Domain.Entities;

namespace SOLIDPrinciples.Application.Interfaces;

public interface IAppointmentRespository
{
    public void Save(Appointment appointment);
    
}
