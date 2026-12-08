using Microsoft.VisualStudio.TestTools.UnitTesting;
using CleanTeeth.Domain.Exceptions;
using CleanTeeth.Domain.ValueObjects;

namespace CleanTeeth.Domain.Tests.ValueObjects
{
    [TestClass]
    public class EmailTests
    {
        [TestMethod]
        public void Constructor_ValidEmail_CreatesEmailSuccessfully()
        {
            // Arrange
            var validEmail = "test@example.com";

            // Act
            var email = new Email(validEmail);

            // Assert
            Assert.IsNotNull(email);
            Assert.AreEqual(validEmail, email.Value);
        }

        [TestMethod]
        public void Constructor_NullEmail_ThrowsBusinessRuleException()
        {
            // Arrange
            string? nullEmail = null;

            // Act
            var exception = Assert.Throws<BusinessRuleException>(() =>
            {
                new Email(nullEmail!);
            });

            // Assert
            StringAssert.Contains(exception.Message.ToLower(), "email");
        }

        [TestMethod]
        public void Constructor_EmptyEmail_ThrowsBusinessRuleException()
        {
            // Arrange
            var emptyEmail = string.Empty;

            // Act
            var exception = Assert.Throws<BusinessRuleException>(() =>
            {
                new Email(emptyEmail);
            });

            // Assert
            StringAssert.Contains(exception.Message.ToLower(), "email");
        }

        [TestMethod]
        public void Constructor_EmailWithoutAt_ThrowsBusinessRuleException()
        {
            // Arrange
            var invalidEmail = "testexample.com";

            // Act
            var exception = Assert.Throws<BusinessRuleException>(() =>
            {
                new Email(invalidEmail);
            });

            // Assert
            StringAssert.Contains(exception.Message.ToLower(), "válido");
        }

        [TestMethod]
        [DataRow("simple@example.com")]
        [DataRow("user.name@example.com")]
        [DataRow("user+tag@example.co.uk")]
        [DataRow("admin@localhost")]
        public void Constructor_VariousValidEmails_CreatesSuccessfully(string validEmail)
        {
            // Act
            var email = new Email(validEmail);

            // Assert
            Assert.IsNotNull(email);
            Assert.AreEqual(validEmail, email.Value);
        }

        [TestMethod]
        public void Equality_SameValue_AreEqual()
        {
            // Arrange
            var email1 = new Email("test@test.com");
            var email2 = new Email("test@test.com");

            // Assert
            Assert.AreEqual(email1, email2);
        }

        [TestMethod]
        public void Equality_DifferentValues_AreNotEqual()
        {
            // Arrange
            var email1 = new Email("one@test.com");
            var email2 = new Email("two@test.com");

            // Assert
            Assert.AreNotEqual(email1, email2);
        }
    }
}