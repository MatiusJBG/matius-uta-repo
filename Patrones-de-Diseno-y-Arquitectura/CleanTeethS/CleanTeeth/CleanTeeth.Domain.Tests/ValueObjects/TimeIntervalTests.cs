using Microsoft.VisualStudio.TestTools.UnitTesting;
using CleanTeeth.Domain.Exceptions;
using CleanTeeth.Domain.ValueObjects;
using System;

namespace CleanTeeth.Domain.Tests.ValueObjects
{
    [TestClass]
    public class TimeIntervalTests
    {
        [TestMethod]
        public void Constructor_ValidInterval_CreatesSuccessfully()
        {
            // Arrange
            var start = new DateTime(2026, 4, 5, 10, 0, 0);
            var end = new DateTime(2026, 4, 5, 11, 0, 0);

            // Act
            var interval = new TimeInterval(start, end);

            // Assert
            Assert.IsNotNull(interval);
            Assert.AreEqual(start, interval.Start);
            Assert.AreEqual(end, interval.End);
        }

        [TestMethod]
        public void Constructor_StartAfterEnd_ThrowsBusinessRuleException()
        {
            // Arrange
            var start = new DateTime(2026, 4, 5, 14, 0, 0);
            var end = new DateTime(2026, 4, 5, 13, 0, 0);

            // Act
            var exception = Assert.Throws<BusinessRuleException>(() =>
            {
                new TimeInterval(start, end);
            });

            // Assert
            StringAssert.Contains(exception.Message.ToLower(), "inicio");
            StringAssert.Contains(exception.Message.ToLower(), "fin");
        }

        [TestMethod]
        public void Constructor_StartEqualsEnd_CreatesSuccessfully()
        {
            // Arrange
            var sameTime = new DateTime(2026, 4, 5, 10, 0, 0);

            // Act
            var interval = new TimeInterval(sameTime, sameTime);

            // Assert
            Assert.IsNotNull(interval);
            Assert.AreEqual(sameTime, interval.Start);
            Assert.AreEqual(sameTime, interval.End);
        }

        [TestMethod]
        public void Constructor_MinimumIntervalOneMinute_CreatesSuccessfully()
        {
            // Arrange
            var start = new DateTime(2026, 4, 5, 10, 0, 0);
            var end = start.AddMinutes(1);

            // Act
            var interval = new TimeInterval(start, end);

            // Assert
            Assert.IsNotNull(interval);
            Assert.AreEqual(start, interval.Start);
            Assert.AreEqual(end, interval.End);
        }

        [TestMethod]
        public void Constructor_LongInterval_CreatesSuccessfully()
        {
            // Arrange
            var start = new DateTime(2026, 4, 5, 0, 0, 0);
            var end = start.AddHours(24);

            // Act
            var interval = new TimeInterval(start, end);

            // Assert
            Assert.IsNotNull(interval);
            Assert.AreEqual(TimeSpan.FromHours(24), interval.End - interval.Start);
        }
    }
}