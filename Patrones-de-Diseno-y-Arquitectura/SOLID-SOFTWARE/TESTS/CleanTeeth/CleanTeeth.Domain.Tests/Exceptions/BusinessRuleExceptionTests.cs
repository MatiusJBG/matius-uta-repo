namespace CleanTeeth.Domain.Tests.Exceptions;

using CleanTeeth.Domain.Exceptions;
using Microsoft.VisualStudio.TestTools.UnitTesting; // <-- Asegúrate de incluir este using si no lo tienes global

[TestClass]
public class BusinessRuleExceptionTests
{
    [TestMethod]
    public void Constructor_WithMessage_CreatesExceptionWithMessage()
    {
        // Arrange
        var expectedMessage = "Esta es una violacion de una regla de negocio.";
        // Act
        var exception = new BusinessRuleException(expectedMessage);
        // Assert
        Assert.AreEqual(expectedMessage, exception.Message);
    }

    [TestMethod]
    public void Constructor_WithMessage_CreatesExceptionOfCorrectType()
    {
        // Arrange
        var message = "Mensaje de prueba.";
        // Act
        var exception = new BusinessRuleException(message);
        // Assert
        Assert.IsInstanceOfType(exception, typeof(BusinessRuleException));
        Assert.IsInstanceOfType(exception, typeof(Exception));
    }

    [TestMethod]

    public void Exception_InheritsFromBaseException() 
    {
        var exception = new BusinessRuleException("Mensaje de prueba.");
        Assert.IsTrue(exception is Exception);
    }
        
}
