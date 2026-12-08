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
    public AppointmentType Type { get; private set; }
    public TimeInterval TimeInterval { get; private set; }
    public Patient? Patient { get; private set; }
    public Dentist? Dentist { get; private set; }
    public DentalOffice? DentalOffice { get; private set; }

    public Appointment(
        Guid patientId,
        Guid dentistId,
        Guid dentalOfficeId,
        TimeInterval timeInterval,
        AppointmentType type 
    )
    {
        if (timeInterval.Start < DateTime.UtcNow)
        {
            throw new BusinessRuleException(
                $"La fecha de inicio no puede ser anterior a la fecha actual"
            );
        }
        if (type == AppointmentType.Treatment && timeInterval.DurationInMinutes < 30 )
        {
            throw new BusinessRuleException ("Una cita de tratamiento debe tener una duración mínima de 30 minutos");
        }

        PatientId = patientId;
        DentistId = dentistId;
        DentalOfficeId = dentalOfficeId;
        TimeInterval = timeInterval;
        Status = AppointmentStatus.Scheduled;
        Id = Guid.CreateVersion7();
        Type = type;
    }

    public void Cancel()
    {
        if (Status != AppointmentStatus.Scheduled)
        {
            throw new BusinessRuleException($"Solo se puede cancelar una cita programada");
        }

        Status = AppointmentStatus.Cancelled;
    }

    public void Complete()
    {
        if (Status != AppointmentStatus.Scheduled)
        {
            throw new BusinessRuleException($"Solo puede ser completada una cita programada ");
        }

        Status = AppointmentStatus.Completed;
    }
}
