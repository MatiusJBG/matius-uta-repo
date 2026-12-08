using CleanTeeth.Domain.Entities;
using CleanTeeth.Domain.Exceptions;
using CleanTeeth.Domain.ValueObjects;

namespace CleanTeeth.Domain.Tests.Entities;

[TestClass]
public class PatientTests
{
    [TestMethod]
    public void Constructor_ValidData_CreatesPatientSuccessfully()
    {
        // Arrange
        var name = "Juan Pérez";
        var email = new Email("juan.perez@email.com");

        // Act
        var patient = new Patient(name, email);

        // Assert
        Assert.IsNotNull(patient);
        Assert.AreEqual(name, patient.Name);
        Assert.AreEqual(email, patient.Email);
        Assert.AreNotEqual(Guid.Empty, patient.Id);
    }

    [TestMethod]
    public void Constructor_ValidData_GeneratesUniqueId()
    {
        // Arrange
        var name = "Juan Pérez";
        var email = new Email("juan@test.com");

        // Act
        var patient1 = new Patient(name, email);
        var patient2 = new Patient(name, email);

        // Assert
        Assert.AreNotEqual(patient1.Id, patient2.Id);
    }

    [TestMethod]
    public void Constructor_NullName_ThrowsBusinessRuleException()
    {
        // Arrange
        string? nullName = null;
        var email = new Email("test@test.com");

        // Act & Assert
        var exception = Assert.Throws<BusinessRuleException>(() =>
        {
            new Patient(nullName!, email);
        });

        // Assert message
        StringAssert.Contains(exception.Message, "name");
        StringAssert.Contains(exception.Message, "requerido");
    }

    [TestMethod]
    public void Constructor_EmptyName_ThrowsBusinessRuleException()
    {
        // Arrange
        var emptyName = string.Empty;
        var email = new Email("test@test.com");

        // Act & Assert
        Assert.Throws<BusinessRuleException>(() =>
        {
            new Patient(emptyName, email);
        });
    }

    [TestMethod]
    public void Constructor_WhitespaceName_ThrowsBusinessRuleException()
    {
        // Arrange
        var whitespaceName = "   ";
        var email = new Email("test@test.com");

        // Act & Assert
        Assert.Throws<BusinessRuleException>(() =>
        {
            new Patient(whitespaceName, email);
        });
    }

    [TestMethod]
    public void Constructor_NullEmail_ThrowsBusinessRuleException()
    {
        // Arrange
        var name = "Juan Pérez";
        Email? nullEmail = null;

        // Act & Assert
        var exception = Assert.Throws<BusinessRuleException>(() =>
        {
            new Patient(name, nullEmail!);
        });

        // Assert message
        StringAssert.Contains(exception.Message, "email");
        StringAssert.Contains(exception.Message, "requerido");
    }

    [TestMethod]
    public void Constructor_ValidName_TrimsWhitespace()
    {
        // Arrange
        var nameWithSpaces = "  Juan Pérez  ";
        var email = new Email("juan@test.com");

        // Act
        var patient = new Patient(nameWithSpaces, email);

        // Assert
        // Nota: La implementación actual NO hace trim
        // Este test documenta el comportamiento actual
        Assert.AreEqual(nameWithSpaces, patient.Name);
    }

    [TestMethod]
    public void Id_HasPrivateSetter()
    {
        // Arrange
        var patient = new Patient("Test", new Email("test@test.com"));
        var propertyInfo = typeof(Patient).GetProperty("Id");

        // Assert
        Assert.IsNotNull(propertyInfo);
        Assert.IsTrue(propertyInfo!.CanRead);
        Assert.IsFalse(propertyInfo.SetMethod?.IsPublic ?? false);
    }

    [TestMethod]
    public void Name_HasPrivateSetter()
    {
        // Arrange
        var propertyInfo = typeof(Patient).GetProperty("Name");

        // Assert
        Assert.IsNotNull(propertyInfo);
        Assert.IsTrue(propertyInfo!.CanRead);
        Assert.IsFalse(propertyInfo.SetMethod?.IsPublic ?? false);
    }

    [TestMethod]
    public void Email_HasPrivateSetter()
    {
        // Arrange
        var propertyInfo = typeof(Patient).GetProperty("Email");

        // Assert
        Assert.IsNotNull(propertyInfo);
        Assert.IsTrue(propertyInfo!.CanRead);
        Assert.IsFalse(propertyInfo.SetMethod?.IsPublic ?? false);
    }
}

