using CleanTeeth.Domain.Exceptions;
using CleanTeeth.Domain.ValueObjects;

namespace CleanTeeth.Domain.Tests.ValueObjects;

[TestClass]
public class EmailTestsTest
{
  [TestMethod]
  //[ExpectedException(typeof(BusinessRuleException))]
  public void Constructor_EmailNulo_LanzaExcepcion()
  {
    // Arrange & Act & Assert
    Assert.Throws<BusinessRuleException>(() => new Email(null!));
  }

  [TestMethod]
  //[ExpectedException(typeof(BusinessRuleException))]
  public void Constructor_EmailSinArroba_LanzaExcepcion()
  {
    //new Email("felipe.com");

    // Arrange & Act & Assert
    Assert.Throws<BusinessRuleException>(() => new Email("felipe.com"));
  }

  [TestMethod]
  public void Constructor_EmailValido_NoLanzaExcepcion()
  {
    //new Email("felipe@ejemplo.com");

    // Arrange
    var emailValido = "felipe@ejemplo.com";

    // Act
    var email = new Email(emailValido);

    // Assert
    Assert.IsNotNull(email);
  }
}
