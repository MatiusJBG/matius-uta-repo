using CleanTeeth.Domain.Enums;
using CleanTeeth.Domain.Exceptions;
using CleanTeeth.Domain.ValueObjects;

namespace CleanTeeth.Domain.Entities;

public class Appointment
{
    public Guid Id { get; private set; }
    public Guid PatientId { get; private set; }
    public Guid DentistId { get; private set; }
    public Guid DentalOfficeId { get; private set; }
    public AppointmentStatus Status { get; private set; }
    //public DateTime StartDate { get; private set; }
    //public DateTime EndDate { get; private set; }
    public TimeInterval TimeInterval { get; private set; }

    // campos para facilitar la navegaci+on entre entidades
    public Patient? Patient { get; private set; }
    public Dentist? Dentist { get; private set; }
    public DentalOffice? DentalOffice { get; private set; }

    public Appointment(Guid patientId, Guid dentistId, Guid dentalOfficeId, TimeInterval timeInterval)
    {
        if (timeInterval.Start > DateTime.UtcNow)
        {
            throw new BusinessRuleException("La fecha de inicio no puede ser posterior a la fecha de fin.");
        }
        PatientId = patientId;
        DentistId = dentistId;
        DentalOfficeId = dentalOfficeId;
        Status = AppointmentStatus.Schedule;
        TimeInterval = timeInterval;
    }

    public void Cancel()
    {
        if (Status != AppointmentStatus.Schedule)
        {
            throw new BusinessRuleException("Solo se puede cancelar una cita programada.");
        }
        Status = AppointmentStatus.Canceled;
    }

    public void Completed()
    {
        if (Status != AppointmentStatus.Schedule)
        {
            throw new BusinessRuleException("Solo se puede completar una cita que  no esta programa.");
        }
        Status = AppointmentStatus.Completed;
    }
}