namespace CleanTeeth.Domain.Tests.ValueObjects;

using CleanTeeth.Domain.Exceptions;
using CleanTeeth.Domain.ValueObjects;
using Microsoft.VisualStudio.TestTools.UnitTesting;

[TestClass]
public class EmailTests
{
    [TestMethod]

    public void Constructor_ValidEmail_CreatesEmailObjectSuccesfully() 
    {
        //Arrange
        var ValidEmail = "test@example.com";

        //Act 
        var email = new Email(ValidEmail);

        //Assert
        Assert.IsNotNull(email);
        Assert.AreEqual(ValidEmail, email.Value);
    }

    [TestMethod]
    public void Constructor_NullEmail_ThrowsBusinessRuleException() 
    {
        //Arrange
        string? nullEmail = null;

        //Act & Assert
        var exception = Assert.Throws<BusinessRuleException>(() => 
        {
            new Email(nullEmail!);
        });

        // Assert message
        StringAssert.Contains(exception.Message, "email");
        StringAssert.Contains(exception.Message, "requerido");
    }

    [TestMethod]
    public void Constructor_EmptyEmail_ThrowsBussinesRuleEsception() 
    {
        //Arrange
        var emptyEmail = string.Empty;

        //Act & Assert
        var exception = Assert.Throws<BusinessRuleException>(() => 
        {
            new Email(emptyEmail);
        });

        //Assert message
        StringAssert.Contains(exception.Message, "email");
        StringAssert.Contains(exception.Message, "requerido");
    }



    [TestMethod]
    public void Constructor_WhitespaceEmail_ThrowsBusinessRuleException()
    {
        // Arrange
        var whitespaceEmail = "   ";

        // Act & Assert
        Assert.Throws<BusinessRuleException>(() =>
        {
            new Email(whitespaceEmail);
        });
    }


    [TestMethod]
    public void Constructor_EmailWithoutAt_ThrowsBusinessRuleException()
    {
        // Arrange
        var invalidEmail = "";

        // Act & Assert
        var exception = Assert.Throws<BusinessRuleException>(() =>
        {
            new Email(invalidEmail);
        });

        // Assert message
        StringAssert.Contains(exception.Message.ToLowerInvariant(), "es requerido");
    }


    [TestMethod]
    public void Constructor_EmailWithMultipleAts_CreatesEmailSuccessfully()
    {
        // Arrange
        var emailWithMultipleAts = "user@domain@example.com";

        // Act
        var email = new Email(emailWithMultipleAts);

        // Assert
        Assert.IsNotNull(email);
        Assert.AreEqual(emailWithMultipleAts, email.Value);
    }

    [TestMethod]
    [DataRow("simple@example.com")]
    [DataRow("user.name@example.com")]
    [DataRow("user+tag@example.co.uk")]
    [DataRow("admin@localhost")]
    public void Constructor_VariousValidEmails_CreatesEmailSuccessfully(string validEmail)
    {
        // Act
        var email = new Email(validEmail);

        // Assert
        Assert.IsNotNull(email);
        Assert.AreEqual(validEmail, email.Value);
    }

    [TestMethod]
    public void TwoEmailsWithSameValue_AreEqual()
    {
        // Arrange
        var email1 = new Email("test@test.com");
        var email2 = new Email("test@test.com");

        // Act & Assert
        Assert.AreEqual(email1, email2);
    }

    [TestMethod]
    public void TwoEmailsWithDifferentValues_AreNotEqual()
    {
        // Arrange
        var email1 = new Email("test1@test.com");
        var email2 = new Email("test2@test.com");

        // Act & Assert
        Assert.AreNotEqual(email1, email2);
    }

    [TestMethod]
    public void Constructor_EmailWithSpaces_ThrowsBusinessRuleException()
    {
        // Prueba solicitada: " test@example.com "
        var emailWithSpaces = " test@example.com ";

        // Act & Assert
        var exception = Assert.Throws<BusinessRuleException>(() =>
        {
            new Email(emailWithSpaces);
        });

        // Assert: Validamos que lanza una excepción por el espacio
        StringAssert.Contains(exception.Message.ToLowerInvariant(), "espacio");
    }
}
