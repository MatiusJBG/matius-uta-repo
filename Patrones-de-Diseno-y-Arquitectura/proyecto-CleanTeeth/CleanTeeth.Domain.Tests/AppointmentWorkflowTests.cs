using CleanTeeth.Domain.Entities;
using CleanTeeth.Domain.Enums;
using CleanTeeth.Domain.ValueObjects;

namespace CleanTeeth.Domain.Tests.Integration;

[TestClass]
public class AppointmentWorkflowTests
{
    [TestMethod]
    public void CompleteWorkflow_CreatePatientDentistAndAppointment_Success()
    {
        // Este test integra múltiples entidades
        // Simula un flujo completo del dominio

        // 1. Crear paciente
        var patientEmail = new Email("patient@test.com");
        var patient = new Patient("Juan Pérez", patientEmail);

        // 2. Crear dentista
        var dentistEmail = new Email("dr.garcia@clinic.com");
        var dentist = new Dentist("Dr. García", dentistEmail);

        // 3. Crear consultorio
        var office = new DentalOffice("Consultorio Principal");

        // 4. Crear intervalo de tiempo
        var start = DateTime.UtcNow.AddDays(1).AddHours(10);
        var end = start.AddHours(1);
        var interval = new TimeInterval(start, end);

        // 5. Crear cita
        var appointment = new Appointment(patient.Id, dentist.Id, office.Id, interval);

        // 6. Completar la cita
        appointment.Complete();

        // Verificaciones finales
        Assert.AreEqual(patient.Id, appointment.PatientId);
        Assert.AreEqual(dentist.Id, appointment.DentistId);
        Assert.AreEqual(office.Id, appointment.DentalOfficeId);
        Assert.AreEqual(AppointmentStatus.Completed, appointment.Status);
    }
}
