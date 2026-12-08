using CleanTeeth.Domain.Entities;
using CleanTeeth.Domain.Exceptions;
using CleanTeeth.Domain.ValueObjects;

namespace CleanTeeth.Domain.Tests.Entities;

[TestClass]
public class DentistTests
{
    [TestMethod]
    public void Constructor_ValidData_CreatesDentistSuccessfully()
    {
        // Arrange
        var name = "Dr. Garcia";
        var email = new Email("dr.garcia@cleanteeth.com");

        // Act
        var dentist = new Dentist(name, email);

        // Assert
        Assert.IsNotNull(dentist);
        Assert.AreEqual(name, dentist.Name);
        Assert.AreEqual(email, dentist.Email);
        Assert.AreNotEqual(Guid.Empty, dentist.Id);
    }

    [TestMethod]
    public void Constructor_ValidData_GeneratesUniqueId()
    {
        // Arrange
        var name = "Dr. Garcia";
        var email = new Email("dr.garcia@test.com");

        // Act
        var dentist1 = new Dentist(name, email);
        var dentist2 = new Dentist(name, email);

        // Assert
        Assert.AreNotEqual(dentist1.Id, dentist2.Id);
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
            new Dentist(nullName!, email);
        });

        // Assert message
        StringAssert.Contains(exception.Message.ToLower(), "name"); // Busca "nombre" en vez de "name"
        StringAssert.Contains(exception.Message.ToLower(), "requerido");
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
            new Dentist(emptyName, email);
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
            new Dentist(whitespaceName, email);
        });
    }

    [TestMethod]
    public void Constructor_NullEmail_ThrowsBusinessRuleException()
    {
        // Arrange
        var name = "Dr. García";
        Email? nullEmail = null;

        // Act & Assert
        var exception = Assert.Throws<BusinessRuleException>(() =>
        {
            new Dentist(name, nullEmail!);
        });

        // Assert message
        StringAssert.Contains(exception.Message, "email");
        StringAssert.Contains(exception.Message, "requerido");
    }

    [TestMethod]
    public void Id_HasPrivateSetter()
    {
        // Arrange
        var dentist = new Dentist("Test", new Email("test@test.com"));
        var propertyInfo = typeof(Dentist).GetProperty("Id");

        // Assert
        Assert.IsNotNull(propertyInfo);
        Assert.IsTrue(propertyInfo!.CanRead);
        Assert.IsFalse(propertyInfo.SetMethod?.IsPublic ?? false);
    }

    [TestMethod]
    public void Name_HasPrivateSetter()
    {
        // Arrange
        var propertyInfo = typeof(Dentist).GetProperty("Name");

        // Assert
        Assert.IsNotNull(propertyInfo);
        Assert.IsTrue(propertyInfo!.CanRead);
        Assert.IsFalse(propertyInfo.SetMethod?.IsPublic ?? false);
    }

    [TestMethod]
    public void Email_HasPrivateSetter()
    {
        // Arrange
        var propertyInfo = typeof(Dentist).GetProperty("Email");

        // Assert
        Assert.IsNotNull(propertyInfo);
        Assert.IsTrue(propertyInfo!.CanRead);
        Assert.IsFalse(propertyInfo.SetMethod?.IsPublic ?? false);
    }
}