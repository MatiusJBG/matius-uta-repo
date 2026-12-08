using Microsoft.VisualStudio.TestTools.UnitTesting;
using CleanTeeth.Domain.Exceptions;
using System;

namespace CleanTeeth.Domain.Tests.Exceptions
{
    [TestClass]
    public class BusinessRuleExceptionTests
    {
        [TestMethod]
        public void Constructor_WithMessage_SetsMessageCorrectly()
        {
            // Arrange
            var message = "Regla de negocio violada";

            // Act
            var exception = new BusinessRuleException(message);

            // Assert
            Assert.AreEqual(message, exception.Message);
        }

        [TestMethod]
        public void BusinessRuleException_ShouldInheritFromException()
        {
            // Arrange & Act
            var exception = new BusinessRuleException("Error");

            // Assert
            Assert.IsInstanceOfType(exception, typeof(Exception));
        }
    }
}