using CleanTeeth.Domain.Entities;
using CleanTeeth.Domain.ValueObjects;

namespace CleanTeeth.Domain.Tests.Entities
{
    public static class AppointmentTestHelper
    {
        public static Appointment CreateValidAppointment(
            Guid? patientId = null,
            Guid? dentistId = null,
            Guid? dentalOfficeId = null,
            TimeInterval? timeInterval = null)
        {
            var defaultPatientId = patientId ?? Guid.NewGuid();
            var defaultDentistId = dentistId ?? Guid.NewGuid();
            var defaultOfficeId = dentalOfficeId ?? Guid.NewGuid();

            var defaultInterval = timeInterval ?? new TimeInterval(
                DateTime.UtcNow.AddHours(2),
                DateTime.UtcNow.AddHours(3));

            return new Appointment(
                defaultPatientId,
                defaultDentistId,
                defaultOfficeId,
                defaultInterval);
        }
    }
}