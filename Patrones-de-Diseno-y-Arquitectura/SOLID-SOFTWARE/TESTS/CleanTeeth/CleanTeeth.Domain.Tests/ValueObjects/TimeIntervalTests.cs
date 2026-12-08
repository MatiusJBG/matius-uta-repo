using CleanTeeth.Domain.Exceptions;
using CleanTeeth.Domain.ValueObjects;

namespace CleanTeeth.Domain.Tests.ValueObjects;

[TestClass]
public class TimeIntervalTests
{
    [TestMethod]
    public void Constructor_ValidInterval_CreatesTimeIntervalSuccessfully()
    {
        // Arrange
        var start = new DateTime(2026, 1, 15, 10, 0, 0);
        var end = new DateTime(2026, 1, 15, 11, 0, 0);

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
        var start = new DateTime(2026, 1, 15, 14, 0, 0); // 2:00 PM
        var end = new DateTime(2026, 1, 15, 13, 0, 0); // 1:00 PM

        // Act & Assert
        var exception = Assert.Throws<BusinessRuleException>(() =>
        {
            new TimeInterval(start, end);
        });

        // Assert message
        StringAssert.Contains(exception.Message, "inicio");
        StringAssert.Contains(exception.Message, "fin");
    }

    [TestMethod]
    public void Constructor_StartEqualsEnd_CreatesTimeIntervalSuccessfully()
    {
        // Arrange
        var time = new DateTime(2026, 1, 15, 10, 0, 0);

        // Act
        var interval = new TimeInterval(time, time);

        // Assert
        Assert.IsNotNull(interval);
        Assert.AreEqual(time, interval.Start);
        Assert.AreEqual(time, interval.End);
    }

    [TestMethod]
    public void Constructor_OneMinuteInterval_CreatesSuccessfully()
    {
        // Arrange
        var start = new DateTime(2026, 1, 15, 10, 0, 0);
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
        var start = new DateTime(2026, 1, 15, 9, 0, 0);
        var end = start.AddDays(1);

        // Act
        var interval = new TimeInterval(start, end);

        // Assert
        Assert.IsNotNull(interval);
        Assert.AreEqual(TimeSpan.FromDays(1), end - start);
    }

    [TestMethod]
    public void Constructor_VeryLongInterval_CreatesSuccessfully()
    {
        // Prueba: Intervalo de 1 año
        var start = DateTime.Now;
        var end = start.AddYears(1);

        // Act
        var interval = new TimeInterval(start, end);

        // Assert: ¿Funciona con intervalos muy largos? Sí, porque no hay límite en el constructor
        Assert.IsNotNull(interval);
        Assert.AreEqual(start, interval.Start);
        Assert.AreEqual(end, interval.End);
    }
}