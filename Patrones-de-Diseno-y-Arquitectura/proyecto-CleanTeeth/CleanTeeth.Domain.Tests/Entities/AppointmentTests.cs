using CleanTeeth.Domain.Entities;
using CleanTeeth.Domain.Enums;
using CleanTeeth.Domain.Exceptions;
using CleanTeeth.Domain.ValueObjects;

namespace CleanTeeth.Domain.Tests.Entities;

[TestClass]
public class AppointmentTests
{
    // Variables compartidas para todos los tests
    private Guid _patientId;
    private Guid _dentistId;
    private Guid _dentalOfficeId;
    private TimeInterval _futureInterval = null!;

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

    #region Constructor Tests

    [TestMethod]
    public void Constructor_ValidData_CreatesAppointmentSuccessfully()
    {
        // Act
        var appointment = new Appointment(
            _patientId, 
            _dentistId, 
            _dentalOfficeId, 
            _futureInterval);

        // Assert
        Assert.IsNotNull(appointment);
        Assert.AreEqual(_patientId, appointment.PatientId);
        Assert.AreEqual(_dentistId, appointment.DentistId);
        Assert.AreEqual(_dentalOfficeId, appointment.DentalOfficeId);
        Assert.AreEqual(_futureInterval, appointment.TimeInterval);
        Assert.AreEqual(AppointmentStatus.Scheduled, appointment.Status);
        Assert.AreNotEqual(Guid.Empty, appointment.Id
        );
    }

    [TestMethod]
    public void Constructor_ValidData_GeneratesUniqueId()
    {
        // Act
        var appointment1 = new Appointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);
        var appointment2 = new Appointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);

        // Assert
        Assert.AreNotEqual(appointment1.Id, appointment2.Id);
    }

    [TestMethod]
    public void Constructor_ValidData_SetsStatusToScheduled()
    {
        // Act
        var appointment = new Appointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);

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

    #endregion

    #region Cancel Method Tests

    [TestMethod]
    public void Cancel_ScheduledAppointment_ChangesStatusToCancelled()
    {
        // Arrange
        var appointment = new Appointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);

        // Act
        appointment.Cancel();

        // Assert
        Assert.AreEqual(AppointmentStatus.Cancelled, appointment.Status);
    }

    [TestMethod]
    public void Cancel_AlreadyCancelledAppointment_ThrowsBusinessRuleException()
    {
        // Arrange
        var appointment = new Appointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);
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
        var appointment = new Appointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);
        appointment.Complete();

        // Act & Assert
        var exception = Assert.Throws<BusinessRuleException>(() =>
        {
            appointment.Cancel();
        });

        // Assert message
        StringAssert.Contains(exception.Message, "cancelar");
    }

    #endregion

    #region Complete Method Tests

    [TestMethod]
    public void Complete_ScheduledAppointment_ChangesStatusToCompleted()
    {
        // Arrange
        var appointment = new Appointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);

        // Act
        appointment.Complete();

        // Assert
        Assert.AreEqual(AppointmentStatus.Completed, appointment.Status);
    }

    [TestMethod]
    public void Complete_CancelledAppointment_ThrowsBusinessRuleException()
    {
        // Arrange
        var appointment = new Appointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);
        appointment.Cancel();

        // Act & Assert
        var exception = Assert.Throws<BusinessRuleException>(() =>
        {
            appointment.Complete();
        });

        // Assert message
        StringAssert.Contains(exception.Message, "completada");
        StringAssert.Contains(exception.Message, "programada");
    }

    [TestMethod]
    public void Complete_AlreadyCompletedAppointment_ThrowsBusinessRuleException()
    {
        // Arrange
        var appointment = new Appointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);
        appointment.Complete();

        // Act & Assert
        var exception = Assert.Throws<BusinessRuleException>(() =>
        {
            appointment.Complete();
        });

        // Assert message
        StringAssert.Contains(exception.Message, "completada");
    }

    #endregion

    #region State Transition Tests

    [TestMethod]
    public void StateTransition_ScheduledToCancelled_IsValid()
    {
        // Arrange
        var appointment = new Appointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);
        var initialStatus = appointment.Status;

        // Act
        appointment.Cancel();

        // Assert
        Assert.AreEqual(AppointmentStatus.Scheduled, initialStatus);
        Assert.AreEqual(AppointmentStatus.Cancelled, appointment.Status);
    }

    [TestMethod]
    public void StateTransition_ScheduledToCompleted_IsValid()
    {
        // Arrange
        var appointment = new Appointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);
        var initialStatus = appointment.Status;

        // Act
        appointment.Complete();

        // Assert
        Assert.AreEqual(AppointmentStatus.Scheduled, initialStatus);
        Assert.AreEqual(AppointmentStatus.Completed, appointment.Status);
    }

    [TestMethod]
    public void StateTransition_CancelledToCompleted_IsInvalid()
    {
        // Arrange
        var appointment = new Appointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);
        appointment.Cancel();

        // Act & Assert
        Assert.Throws<BusinessRuleException>(() =>
        {
            appointment.Complete();
        });
    }

    [TestMethod]
    public void StateTransition_CompletedToCancelled_IsInvalid()
    {
        // Arrange
        var appointment = new Appointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);
        appointment.Complete();

        // Act & Assert
        Assert.Throws<BusinessRuleException>(() =>
        {
            appointment.Cancel();
        });
    }

    #endregion

    #region Property Encapsulation Tests

    [TestMethod]
    public void Id_HasPrivateSetter()
    {
        // Arrange
        var appointment = new Appointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);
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
    public void DentistId_HasPrivateSetter()
    {
        // Arrange
        var propertyInfo = typeof(Appointment).GetProperty("DentistId");

        // Assert
        Assert.IsNotNull(propertyInfo);
        Assert.IsTrue(propertyInfo!.CanRead);
        Assert.IsFalse(propertyInfo.SetMethod?.IsPublic ?? false);
    }

    [TestMethod]
    public void DentalOfficeId_HasPrivateSetter()
    {
        // Arrange
        var propertyInfo = typeof(Appointment).GetProperty("DentalOfficeId");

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

    #endregion

    #region Navigation Properties Tests

    [TestMethod]
    public void Patient_InitiallyNull()
    {
        // Arrange & Act
        var appointment = new Appointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);

        // Assert
        Assert.IsNull(appointment.Patient);
    }

    [TestMethod]
    public void Dentist_InitiallyNull()
    {
        // Arrange & Act
        var appointment = new Appointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);

        // Assert
        Assert.IsNull(appointment.Dentist);
    }

    [TestMethod]
    public void DentalOffice_InitiallyNull()
    {
        // Arrange & Act
        var appointment = new Appointment(_patientId, _dentistId, _dentalOfficeId, _futureInterval);

        // Assert
        Assert.IsNull(appointment.DentalOffice);
    }

    #endregion
}


