using CleanTeeth.Domain.Exceptions;

namespace CleanTeeth.Domain.Tests.Exceptions;

[TestClass]
public class BusinessRuleExceptionTests
{
    [TestMethod]
    public void Constructor_WithMessage_CreatesExceptionWithMessage()
    {
        // Arrange
        var expectedMessage = "Esta violación de una regla de negocio";

        // Act
        var exception = new BusinessRuleException(expectedMessage);

        // Assert
        Assert.AreEqual(expectedMessage, exception.Message);
    }

    [TestMethod]
    public void Constructor_WithMessage_CreatesExceptionOfCorrectType()
    {
        // Arrange
        var message = "Mensaje de prueba";

        // Act
        var exception = new BusinessRuleException(message);

        // Assert
        Assert.IsInstanceOfType(exception, typeof(BusinessRuleException));
        Assert.IsInstanceOfType(exception, typeof(Exception));
    }

    [TestMethod]
    public void Exception_InheritsFromBaseException()
    {
        // Arrange & Act
        var exception = new BusinessRuleException("Test");

        // Assert
        Assert.IsTrue(exception is Exception);
    }
}
