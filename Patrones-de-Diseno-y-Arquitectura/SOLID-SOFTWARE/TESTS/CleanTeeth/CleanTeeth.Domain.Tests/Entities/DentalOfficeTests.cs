using CleanTeeth.Domain.Entities;
using CleanTeeth.Domain.Exceptions;

namespace CleanTeeth.Domain.Tests.Entities;
using NUnit.Framework;

[TestFixture]
public class DentalOfficeTests
{
    [Test]
    public void Constructor_ValidName_CreatesDentalOfficeSuccessfully()
    {
        // Arrange
        var name = "Consultorio Principal";

        // Act
        var office = new DentalOffice(name);

        // Assert
        Assert.IsNotNull(office);
        Assert.AreEqual(name, office.Name);
        Assert.AreNotEqual(Guid.Empty, office.Id);
    }

    [Test]
    public void Constructor_ValidName_GeneratesUniqueId()
    {
        // Arrange
        var name = "Consultorio 1";

        // Act
        var office1 = new DentalOffice(name);
        var office2 = new DentalOffice(name);

        // Assert
        Assert.AreNotEqual(office1.Id, office2.Id);
    }

    [Test]
    public void Constructor_NullName_ThrowsBusinessRuleException()
    {
        // Arrange
        string? nullName = null;

        // Act & Assert
        var exception = Assert.Throws<BusinessRuleException>(() =>
        {
            new DentalOffice(nullName!);
        });

        // Assert message
        StringAssert.Contains(exception.Message, "name");
        StringAssert.Contains(exception.Message, "requerido");
    }

    [Test]
    public void Constructor_EmptyName_ThrowsBusinessRuleException()
    {
        // Arrange
        var emptyName = string.Empty;

        // Act & Assert
        var exception = Assert.Throws<BusinessRuleException>(() =>
        {
            new DentalOffice(emptyName);
        });
        StringAssert.Contains(exception.Message.ToLower(), "name");
        StringAssert.Contains(exception.Message.ToLower(), "requerido");
    }

    [Test]
    public void Constructor_WhitespaceName_ThrowsBusinessRuleException()
    {
        // Arrange
        var whitespaceName = "   ";

        // Act & Assert
        var exception = Assert.Throws<BusinessRuleException>(() =>
        {
            new DentalOffice(whitespaceName);
        });
        StringAssert.Contains(exception.Message, "name");
        StringAssert.Contains(exception.Message, "requerido");
    }

    [Test]
    [TestCase("Consultorio A")]
    [TestCase("Sala Principal")]
    [TestCase("Oficina 123")]
    [TestCase("C")]
    public void Constructor_VariousValidNames_CreatesSuccessfully(string name)
    {
        // Act
        var office = new DentalOffice(name);

        // Assert
        Assert.IsNotNull(office);
        Assert.AreEqual(name, office.Name);
    }

    [Test]
    public void Id_HasPrivateSetter()
    {
        // Arrange
        var office = new DentalOffice("Test");
        var propertyInfo = typeof(DentalOffice).GetProperty("Id");

        // Assert
        Assert.IsNotNull(propertyInfo);
        Assert.IsTrue(propertyInfo!.CanRead);
        Assert.IsFalse(propertyInfo.SetMethod?.IsPublic ?? false);
    }

    [Test]
    public void Name_HasPrivateSetter()
    {
        // Arrange
        var propertyInfo = typeof(DentalOffice).GetProperty("Name");

        // Assert
        Assert.IsNotNull(propertyInfo);
        Assert.IsTrue(propertyInfo!.CanRead);
        Assert.IsFalse(propertyInfo.SetMethod?.IsPublic ?? false);
    }

    [Test]
    public void Constructor_SingleCharacterName_CreatesSuccessfully()
    {
        // Documenta que el sistema es permisivo y permite consultorios de 1 sola letra
        // Act
        var office = new DentalOffice("A");

        // Assert
        Assert.IsNotNull(office);
        Assert.AreEqual("A", office.Name);
    }

}