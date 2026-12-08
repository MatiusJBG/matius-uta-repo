using Microsoft.VisualStudio.TestTools.UnitTesting;
using CleanTeeth.Domain.Enums;
using System;

namespace CleanTeeth.Domain.Tests.Enums
{
    [TestClass]
    public class AppointmentStatusTests
    {
        [TestMethod]
        public void Scheduled_HasExpectedNumericValue()
        {
            // Arrange
            var status = AppointmentStatus.Scheduled;

            // Assert
            Assert.AreEqual(1, (int)status);
        }

        [TestMethod]
        public void Completed_HasExpectedNumericValue()
        {
            // Arrange
            var status = AppointmentStatus.Completed;

            // Assert
            Assert.AreEqual(3, (int)status);
        }

        [TestMethod]
        public void Cancelled_HasExpectedNumericValue()
        {
            // Arrange
            var status = AppointmentStatus.Cancelled;

            // Assert
            Assert.AreEqual(2, (int)status);
        }

        [TestMethod]
        public void Enum_HasExactlyThreeValues()
        {
            // Act
            var values = Enum.GetValues(typeof(AppointmentStatus));

            // Assert
            Assert.AreEqual(3, values.Length);
        }

        [TestMethod]
        public void ToString_Scheduled_ReturnsScheduled()
        {
            // Arrange
            var status = AppointmentStatus.Scheduled;

            // Act
            var text = status.ToString();

            // Assert
            Assert.AreEqual("Scheduled", text);
        }

        [TestMethod]
        public void Parse_CompletedString_ReturnsCompleted()
        {
            // Act
            var parsed = Enum.Parse<AppointmentStatus>("Completed");

            // Assert
            Assert.AreEqual(AppointmentStatus.Completed, parsed);
        }

        [TestMethod]
        public void SameEnumValues_AreEqual()
        {
            // Arrange
            var status1 = AppointmentStatus.Cancelled;
            var status2 = AppointmentStatus.Cancelled;

            // Assert
            Assert.AreEqual(status1, status2);
        }
    }
}