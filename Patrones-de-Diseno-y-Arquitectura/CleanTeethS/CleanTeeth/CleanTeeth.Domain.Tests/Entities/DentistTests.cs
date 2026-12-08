using Microsoft.VisualStudio.TestTools.UnitTesting;
using CleanTeeth.Domain.Entities;
using CleanTeeth.Domain.Exceptions;
using CleanTeeth.Domain.ValueObjects;
using System;

namespace CleanTeeth.Domain.Tests.Entities
{
    [TestClass]
    public class DentistTests
    {
        [TestMethod]
        public void Constructor_ValidData_CreatesDentistSuccessfully()
        {
            // Arrange
            var name = "Dr. García";
            var email = new Email("dentist@test.com");

            // Act
            var dentist = new Dentist(name, email);

            // Assert
            Assert.IsNotNull(dentist);
            Assert.AreNotEqual(Guid.Empty, dentist.Id);
            Assert.AreEqual(name, dentist.Name);
            Assert.AreEqual(email, dentist.Email);
        }

        [TestMethod]
        public void Constructor_SameData_CreatesDentistsWithDifferentIds()
        {
            // Arrange
            var name = "Dr. García";
            var email = new Email("dentist@test.com");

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
            string? name = null;
            var email = new Email("dentist@test.com");

            // Act
            var exception = Assert.Throws<BusinessRuleException>(() =>
            {
                new Dentist(name!, email);
            });

            // Assert
            StringAssert.Contains(exception.Message.ToLower(), "name");
        }

        [TestMethod]
        public void Constructor_EmptyName_ThrowsBusinessRuleException()
        {
            // Arrange
            var name = string.Empty;
            var email = new Email("dentist@test.com");

            // Act
            var exception = Assert.Throws<BusinessRuleException>(() =>
            {
                new Dentist(name, email);
            });

            // Assert
            StringAssert.Contains(exception.Message.ToLower(), "name");
        }

        [TestMethod]
        public void Constructor_WhitespaceName_ThrowsBusinessRuleException()
        {
            // Arrange
            var name = "   ";
            var email = new Email("dentist@test.com");

            // Act
            var exception = Assert.Throws<BusinessRuleException>(() =>
            {
                new Dentist(name, email);
            });

            // Assert
            StringAssert.Contains(exception.Message.ToLower(), "name");
        }

        [TestMethod]
        public void Constructor_NullEmail_ThrowsBusinessRuleException()
        {
            // Arrange
            var name = "Dr. García";
            Email? email = null;

            // Act
            var exception = Assert.Throws<BusinessRuleException>(() =>
            {
                new Dentist(name, email!);
            });

            // Assert
            StringAssert.Contains(exception.Message.ToLower(), "email");
        }

        [TestMethod]
        public void Constructor_NameWithSpaces_PreservesOriginalValue()
        {
            // Arrange
            var name = "  Dr. García  ";
            var email = new Email("dentist@test.com");

            // Act
            var dentist = new Dentist(name, email);

            // Assert
            Assert.AreEqual(name, dentist.Name);
        }

        [TestMethod]
        public void Id_Setter_IsNotPublic()
        {
            // Arrange
            var property = typeof(Dentist).GetProperty("Id");

            // Assert
            Assert.IsNotNull(property);
            Assert.IsFalse(property.SetMethod?.IsPublic ?? false);
        }

        [TestMethod]
        public void Name_Setter_IsNotPublic()
        {
            // Arrange
            var property = typeof(Dentist).GetProperty("Name");

            // Assert
            Assert.IsNotNull(property);
            Assert.IsFalse(property.SetMethod?.IsPublic ?? false);
        }

        [TestMethod]
        public void Email_Setter_IsNotPublic()
        {
            // Arrange
            var property = typeof(Dentist).GetProperty("Email");

            // Assert
            Assert.IsNotNull(property);
            Assert.IsFalse(property.SetMethod?.IsPublic ?? false);
        }
    }
}