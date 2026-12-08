using Microsoft.VisualStudio.TestTools.UnitTesting;
using CleanTeeth.Domain.Entities;
using CleanTeeth.Domain.Enums;
using CleanTeeth.Domain.Exceptions;
using CleanTeeth.Domain.ValueObjects;
using System;

namespace CleanTeeth.Domain.Tests.Entities
{
    [TestClass]
    public class AppointmentTests
    {
        private Guid _patientId;
        private Guid _dentistId;
        private Guid _dentalOfficeId;
        private TimeInterval _futureTimeInterval = null!;

        [TestInitialize]
        public void Setup()
        {
            _patientId = Guid.NewGuid();
            _dentistId = Guid.NewGuid();
            _dentalOfficeId = Guid.NewGuid();

            var start = DateTime.UtcNow.AddHours(1);
            var end = start.AddHours(1);
            _futureTimeInterval = new TimeInterval(start, end);
        }

        [TestMethod]
        public void Constructor_ValidData_CreatesAppointmentSuccessfully()
        {
            // Act
            var appointment = new Appointment(
                _patientId,
                _dentistId,
                _dentalOfficeId,
                _futureTimeInterval);

            // Assert
            Assert.IsNotNull(appointment);
            Assert.AreNotEqual(Guid.Empty, appointment.Id);
            Assert.AreEqual(_patientId, appointment.PatientId);
            Assert.AreEqual(_dentistId, appointment.DentistId);
            Assert.AreEqual(_dentalOfficeId, appointment.DentalOfficeId);
            Assert.AreEqual(_futureTimeInterval, appointment.TimeInterval);
            Assert.AreEqual(AppointmentStatus.Scheduled, appointment.Status);
        }

        [TestMethod]
        public void Constructor_StartInPast_ThrowsBusinessRuleException()
        {
            // Arrange
            var start = DateTime.UtcNow.AddHours(-2);
            var end = DateTime.UtcNow.AddHours(-1);
            var pastInterval = new TimeInterval(start, end);

            // Act
            var exception = Assert.Throws<BusinessRuleException>(() =>
            {
                new Appointment(_patientId, _dentistId, _dentalOfficeId, pastInterval);
            });

            // Assert
            StringAssert.Contains(exception.Message.ToLower(), "inicio");
        }

        [TestMethod]
        public void Constructor_StartOneSecondInFuture_CreatesSuccessfully()
        {
            // Arrange
            var start = DateTime.UtcNow.AddSeconds(1);
            var end = start.AddHours(1);
            var interval = new TimeInterval(start, end);

            // Act
            var appointment = new Appointment(_patientId, _dentistId, _dentalOfficeId, interval);

            // Assert
            Assert.IsNotNull(appointment);
            Assert.AreEqual(AppointmentStatus.Scheduled, appointment.Status);
        }

        [TestMethod]
        public void Cancel_ScheduledAppointment_ChangesStatusToCancelled()
        {
            // Arrange
            var appointment = new Appointment(
                _patientId,
                _dentistId,
                _dentalOfficeId,
                _futureTimeInterval);

            // Act
            appointment.Cancel();

            // Assert
            Assert.AreEqual(AppointmentStatus.Cancelled, appointment.Status);
        }

        [TestMethod]
        public void Cancel_CancelledAppointment_ThrowsBusinessRuleException()
        {
            // Arrange
            var appointment = new Appointment(
                _patientId,
                _dentistId,
                _dentalOfficeId,
                _futureTimeInterval);

            appointment.Cancel();

            // Act
            var exception = Assert.Throws<BusinessRuleException>(() =>
            {
                appointment.Cancel();
            });

            // Assert
            StringAssert.Contains(exception.Message.ToLower(), "programada");
        }

        [TestMethod]
        public void Cancel_CompletedAppointment_ThrowsBusinessRuleException()
        {
            // Arrange
            var appointment = new Appointment(
                _patientId,
                _dentistId,
                _dentalOfficeId,
                _futureTimeInterval);

            appointment.Complete();

            // Act
            var exception = Assert.Throws<BusinessRuleException>(() =>
            {
                appointment.Cancel();
            });

            // Assert
            StringAssert.Contains(exception.Message.ToLower(), "programada");
        }

        [TestMethod]
        public void Complete_ScheduledAppointment_ChangesStatusToCompleted()
        {
            // Arrange
            var appointment = new Appointment(
                _patientId,
                _dentistId,
                _dentalOfficeId,
                _futureTimeInterval);

            // Act
            appointment.Complete();

            // Assert
            Assert.AreEqual(AppointmentStatus.Completed, appointment.Status);
        }

        [TestMethod]
        public void Complete_CompletedAppointment_ThrowsBusinessRuleException()
        {
            // Arrange
            var appointment = new Appointment(
                _patientId,
                _dentistId,
                _dentalOfficeId,
                _futureTimeInterval);

            appointment.Complete();

            // Act
            var exception = Assert.Throws<BusinessRuleException>(() =>
            {
                appointment.Complete();
            });

            // Assert
            StringAssert.Contains(exception.Message.ToLower(), "programada");
        }

        [TestMethod]
        public void Complete_CancelledAppointment_ThrowsBusinessRuleException()
        {
            // Arrange
            var appointment = new Appointment(
                _patientId,
                _dentistId,
                _dentalOfficeId,
                _futureTimeInterval);

            appointment.Cancel();

            // Act
            var exception = Assert.Throws<BusinessRuleException>(() =>
            {
                appointment.Complete();
            });

            // Assert
            StringAssert.Contains(exception.Message.ToLower(), "programada");
        }

        [TestMethod]
        public void Status_TransitionsFromScheduledToCancelled()
        {
            // Arrange
            var appointment = new Appointment(
                _patientId,
                _dentistId,
                _dentalOfficeId,
                _futureTimeInterval);

            // Act
            appointment.Cancel();

            // Assert
            Assert.AreEqual(AppointmentStatus.Cancelled, appointment.Status);
        }

        [TestMethod]
        public void Status_TransitionsFromScheduledToCompleted()
        {
            // Arrange
            var appointment = new Appointment(
                _patientId,
                _dentistId,
                _dentalOfficeId,
                _futureTimeInterval);

            // Act
            appointment.Complete();

            // Assert
            Assert.AreEqual(AppointmentStatus.Completed, appointment.Status);
        }

        [TestMethod]
        public void Id_Setter_IsNotPublic()
        {
            // Arrange
            var property = typeof(Appointment).GetProperty("Id");

            // Assert
            Assert.IsNotNull(property);
            Assert.IsFalse(property.SetMethod?.IsPublic ?? false);
        }

        [TestMethod]
        public void PatientId_Setter_IsNotPublic()
        {
            // Arrange
            var property = typeof(Appointment).GetProperty("PatientId");

            // Assert
            Assert.IsNotNull(property);
            Assert.IsFalse(property.SetMethod?.IsPublic ?? false);
        }

        [TestMethod]
        public void DentistId_Setter_IsNotPublic()
        {
            // Arrange
            var property = typeof(Appointment).GetProperty("DentistId");

            // Assert
            Assert.IsNotNull(property);
            Assert.IsFalse(property.SetMethod?.IsPublic ?? false);
        }

        [TestMethod]
        public void DentalOfficeId_Setter_IsNotPublic()
        {
            // Arrange
            var property = typeof(Appointment).GetProperty("DentalOfficeId");

            // Assert
            Assert.IsNotNull(property);
            Assert.IsFalse(property.SetMethod?.IsPublic ?? false);
        }

        [TestMethod]
        public void TimeInterval_Setter_IsNotPublic()
        {
            // Arrange
            var property = typeof(Appointment).GetProperty("TimeInterval");

            // Assert
            Assert.IsNotNull(property);
            Assert.IsFalse(property.SetMethod?.IsPublic ?? false);
        }

        [TestMethod]
        public void Status_Setter_IsNotPublic()
        {
            // Arrange
            var property = typeof(Appointment).GetProperty("Status");

            // Assert
            Assert.IsNotNull(property);
            Assert.IsFalse(property.SetMethod?.IsPublic ?? false);
        }
    }
}