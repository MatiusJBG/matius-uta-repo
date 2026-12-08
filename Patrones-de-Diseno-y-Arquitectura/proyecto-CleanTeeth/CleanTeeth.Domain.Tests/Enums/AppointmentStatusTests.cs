using CleanTeeth.Domain.Enums;

namespace CleanTeeth.Domain.Tests.Enums;

[TestClass]
public class AppointmentStatusTests
{
    [TestMethod]
    public void Enum_HasScheduledValue()
    {
        // Act
        var status = AppointmentStatus.Scheduled;

        // Assert
        Assert.AreEqual(1, (int)status);
    }

    [TestMethod]
    public void Enum_HasCancelledValue()
    {
        // Act
        var status = AppointmentStatus.Cancelled;

        // Assert
        Assert.AreEqual(2, (int)status);
    }

    [TestMethod]
    public void Enum_HasCompletedValue()
    {
        // Act
        var status = AppointmentStatus.Completed;

        // Assert
        Assert.AreEqual(3, (int)status);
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
    public void Enum_CanConvertToString()
    {
        // Arrange
        var status = AppointmentStatus.Scheduled;

        // Act
        var statusString = status.ToString();

        // Assert
        Assert.AreEqual("Scheduled", statusString);
    }

    [TestMethod]
    public void Enum_CanParseFromString()
    {
        // Arrange
        var statusString = "Completed";

        // Act
        var status = Enum.Parse<AppointmentStatus>(statusString);

        // Assert
        Assert.AreEqual(AppointmentStatus.Completed, status);
    }

    [TestMethod]
    public void Enum_CanCompareValues()
    {
        // Arrange
        var status1 = AppointmentStatus.Scheduled;
        var status2 = AppointmentStatus.Scheduled;
        var status3 = AppointmentStatus.Cancelled;

        // Act & Assert
        Assert.AreEqual(status1, status2);
        Assert.AreNotEqual(status1, status3);
    }
}

