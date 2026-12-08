using CleanTeeth.Domain.Entities;
using CleanTeeth.Domain.Enums;
using CleanTeeth.Domain.Exceptions;
using CleanTeeth.Domain.ValueObjects;

namespace CleanTeeth.Domain.Tests.Entities;

using NUnit.Framework;

[TestClass]
public class AppointmentTests
{
    // Variables compartidas para todos los tests
    private Guid _patientId;
    private Guid _dentistId;
    private Guid _dentalOfficeId;
    private TimeInterval _futureInterval = null!;

    [DataTestMethod]
    [DataRow(AppointmentStatus.Scheduled, "Cancel", AppointmentStatus.Cancelled, true)]
    [DataRow(AppointmentStatus.Scheduled, "Complete", AppointmentStatus.Completed, true)]
    [DataRow(AppointmentStatus.Cancelled, "Complete", AppointmentStatus.Cancelled, false)]
    [DataRow(AppointmentStatus.Completed, "Cancel", AppointmentStatus.Completed, false)]
    public void StateTransition_Various_BehavesCorrectly(
    AppointmentStatus initialStatus,
    string action,
    AppointmentStatus expectedFinalStatus,
    bool shouldSucceed)
    {
        // Arrange
        var appointment = AppointmentTestHelper.CreateValidAppointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);

        TestContext.WriteLine($"Estado inicial: {initialStatus}");
        TestContext.WriteLine($"Acción: {action}");

        // Forzar estado inicial
        if (initialStatus == AppointmentStatus.Cancelled)
            appointment.Cancel();
        else if (initialStatus == AppointmentStatus.Completed)
            appointment.Complete();

        // Act & Assert
        if (shouldSucceed)
        {
            if (action == "Cancel")
                appointment.Cancel();
            else if (action == "Complete")
                appointment.Complete();

            // Validar estado final
            Assert.AreEqual(expectedFinalStatus, appointment.Status);
        }
        else
        {
            Assert.Throws<BusinessRuleException>(() =>
            {
                if (action == "Cancel")
                    appointment.Cancel();
                else if (action == "Complete")
                    appointment.Complete();
            });
        }
    }

    [TestInitialize]
    public void Setup()
    {
        // Se ejecuta ANTES de cada test
        _patientId = Guid.NewGuid();
        _dentistId = Guid.NewGuid();
        _dentalOfficeId = Guid.NewGuid();

        var start = DateTime.UtcNow.AddHours(2);
        var end = start.AddHours(1);
        _futureInterval = new TimeInterval(start, end);
    }


    [TestMethod]
    public void Constructor_ValidData_CreatesAppointmentSuccessfully()
    {
        // Act
        var appointment = AppointmentTestHelper.CreateValidAppointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);

        // Assert
        Assert.IsNotNull(appointment);
        Assert.AreEqual(_patientId, appointment.PatientId);
        Assert.AreEqual(_dentistId, appointment.DentistId);
        Assert.AreEqual(_dentalOfficeId, appointment.DentalOfficeId);
        Assert.AreEqual(_futureInterval, appointment.TimeInterval);
        Assert.AreEqual(AppointmentStatus.Scheduled, appointment.Status);
        Assert.AreNotEqual(Guid.Empty, appointment.Id);
    }

    [TestMethod]
    public void Constructor_ValidData_GeneratesUniqueId()
    {
        // Act
        var appointment1 = AppointmentTestHelper.CreateValidAppointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);
        var appointment2 = AppointmentTestHelper.CreateValidAppointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);

        // Assert
        Assert.AreNotEqual(appointment1.Id, appointment2.Id);
    }

    [TestMethod]
    public void Constructor_ValidData_SetsStatusToScheduled()
    {
        // Act
        var appointment = AppointmentTestHelper.CreateValidAppointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);

        // Assert
        Assert.AreEqual(AppointmentStatus.Scheduled, appointment.Status);
    }

    [TestMethod]
    public void Constructor_StartTimeInPast_ThrowsBusinessRuleException()
    {
        // Arrange
        var pastStart = DateTime.UtcNow.AddHours(-2);
        var pastEnd = DateTime.UtcNow.AddHours(-1);
        var pastInterval = new TimeInterval(pastStart, pastEnd);

        // Act & Assert
        var exception = Assert.Throws<BusinessRuleException>(() =>
        {
            new Appointment(_patientId, _dentistId, _dentalOfficeId, pastInterval);
        });

        // Assert message
        Assert.AreEqual("La fecha de inicio no puede ser anterior a la fecha actual", exception.Message);
    }

    [TestMethod]
    public void Constructor_StartTimeExactlyNow_ThrowsBusinessRuleException()
    {
        // Arrange
        var now = DateTime.UtcNow;
        var interval = new TimeInterval(now, now.AddHours(1));

        // Act & Assert
        Assert.Throws<BusinessRuleException>(() =>
        {
            new Appointment(_patientId, _dentistId, _dentalOfficeId, interval);
        });
    }

    [TestMethod]
    public void Constructor_StartTimeOneSecondInFuture_CreatesSuccessfully()
    {
        // Arrange
        var start = DateTime.UtcNow.AddSeconds(1);
        var end = start.AddHours(1);
        var interval = new TimeInterval(start, end);

        // Act
        var appointment = new Appointment(_patientId, _dentistId, _dentalOfficeId, interval);

        // Assert
        Assert.IsNotNull(appointment);
    }


    [TestMethod]
    public void Cancel_AlreadyCancelledAppointment_ThrowsBusinessRuleException()
    {
        // Arrange
        var appointment = AppointmentTestHelper.CreateValidAppointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);
        appointment.Cancel();

        // Act & Assert
        var exception = Assert.Throws<BusinessRuleException>(() =>
        {
            appointment.Cancel();
        });

        // Assert message
        StringAssert.Contains(exception.Message, "cancelar");
        StringAssert.Contains(exception.Message, "programada");
    }

    [TestMethod]
    public void Cancel_CompletedAppointment_ThrowsBusinessRuleException()
    {
        // Arrange
        var appointment = AppointmentTestHelper.CreateValidAppointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);
        appointment.Complete();

        // Act & Assert
        var exception = Assert.Throws<BusinessRuleException>(() =>
        {
            appointment.Cancel();
        });

        // Assert message
        StringAssert.Contains(exception.Message, "cancelar");
    }


    [TestMethod]
    public void Complete_ScheduledAppointment_ChangesStatusToCompleted()
    {
        // Arrange
        var appointment = AppointmentTestHelper.CreateValidAppointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);

        // Act
        appointment.Complete();

        // Assert
        Assert.AreEqual(AppointmentStatus.Completed, appointment.Status);
    }


    [TestMethod]
    public void Complete_AlreadyCompletedAppointment_ThrowsBusinessRuleException()
    {
        // Arrange
        var appointment = AppointmentTestHelper.CreateValidAppointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);
        appointment.Complete();

        // Act & Assert
        var exception = Assert.Throws<BusinessRuleException>(() =>
        {
            appointment.Complete();
        });

        // Assert message
        StringAssert.Contains(exception.Message, "completada");
    }

    [TestMethod]
    public void Id_HasPrivateSetter()
    {
        // Arrange
        var appointment = AppointmentTestHelper.CreateValidAppointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);
        var propertyInfo = typeof(Appointment).GetProperty("Id");

        // Assert
        Assert.IsNotNull(propertyInfo);
        Assert.IsTrue(propertyInfo!.CanRead);
        Assert.IsFalse(propertyInfo.SetMethod?.IsPublic ?? false);
    }

    [TestMethod]
    public void Status_HasPrivateSetter()
    {
        // Arrange
        var propertyInfo = typeof(Appointment).GetProperty("Status");

        // Assert
        Assert.IsNotNull(propertyInfo);
        Assert.IsTrue(propertyInfo!.CanRead);
        Assert.IsFalse(propertyInfo.SetMethod?.IsPublic ?? false);
    }

    [TestMethod]
    public void PatientId_HasPrivateSetter()
    {
        // Arrange
        var propertyInfo = typeof(Appointment).GetProperty("PatientId");

        // Assert
        Assert.IsNotNull(propertyInfo);
        Assert.IsTrue(propertyInfo!.CanRead);
        Assert.IsFalse(propertyInfo.SetMethod?.IsPublic ?? false);
    }

    [TestMethod]
    public void TimeInterval_HasPrivateSetter()
    {
        // Arrange
        var propertyInfo = typeof(Appointment).GetProperty("TimeInterval");

        // Assert
        Assert.IsNotNull(propertyInfo);
        Assert.IsTrue(propertyInfo!.CanRead);
        Assert.IsFalse(propertyInfo.SetMethod?.IsPublic ?? false);
    }

    [TestMethod]
    public void Dentist_InitiallyNull()
    {
        // Arrange & Act
        var appointment = AppointmentTestHelper.CreateValidAppointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);

        // Assert
        // Verificamos que la propiedad de navegación Dentist esté nula al inicio
        Assert.IsNull(appointment.Dentist);
    }

    [TestMethod]
    public void DentalOffice_InitiallyNull()
    {
        // Arrange & Act
        var appointment = AppointmentTestHelper.CreateValidAppointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);

        // Assert
        // Verificamos que la propiedad de navegación DentalOffice esté nula al inicio
        Assert.IsNull(appointment.DentalOffice);
    }

    [TestMethod]
    public void Constructor_AllIdsEmpty_ThrowsBusinessRuleException()
    {
        // Prueba: Pasar Guid.Empty para los IDs
        var emptyPatientId = Guid.Empty;
        var emptyDentistId = Guid.Empty;
        var emptyOfficeId = Guid.Empty;
        var timeInterval = new TimeInterval(DateTime.Now.AddDays(1), DateTime.Now.AddDays(1).AddHours(1));

        // Act & Assert: Debería validarse e impedir la creación
        var exception = Assert.Throws<BusinessRuleException>(() =>
        {
            new Appointment(emptyPatientId, emptyDentistId, emptyOfficeId, timeInterval);
        });

        // Assert
        StringAssert.Contains(exception.Message.ToLowerInvariant(), "requerido");
    }

    [TestMethod]
    public void Constructor_ZeroMinutesDuration_CreatesSuccessfully()
    {
        // Documenta que el sistema actualmente SÍ PERMITE crear citas de 0 minutos
        // Arrange
        var now = DateTime.UtcNow.AddDays(1); // Fecha de mañana
        var sameTime = now; // La fecha de fin es exactamente la misma que la de inicio

        // Act
        var interval = new TimeInterval(now, sameTime);
        var appointment = AppointmentTestHelper.CreateValidAppointment(timeInterval: interval);

        // Assert
        Assert.IsNotNull(appointment);
        Assert.AreEqual(0, (appointment.TimeInterval.End - appointment.TimeInterval.Start).TotalMinutes);
    }
}

