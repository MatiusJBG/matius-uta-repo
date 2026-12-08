using Microsoft.VisualStudio.TestTools.UnitTesting;
using CleanTeeth.Domain.Entities;
using CleanTeeth.Domain.Exceptions;
using CleanTeeth.Domain.ValueObjects;
using System;
using System.Reflection;

namespace CleanTeeth.Domain.Tests.Entities
{
    [TestClass]
    public class PatientTests
    {
        [TestMethod]
        public void Constructor_ValidData_CreatesPatientSuccessfully()
        {
            // Arrange
            var name = "Juan Pérez";
            var email = new Email("juan@test.com");

            // Act
            var patient = new Patient(name, email);

            // Assert
            Assert.IsNotNull(patient);
            Assert.AreNotEqual(Guid.Empty, patient.Id);
            Assert.AreEqual(name, patient.Name);
            Assert.AreEqual(email, patient.Email);
        }

        [TestMethod]
        public void Constructor_SameData_CreatesPatientsWithDifferentIds()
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
            string? name = null;
            var email = new Email("juan@test.com");

            // Act
            var exception = Assert.Throws<BusinessRuleException>(() =>
            {
                new Patient(name!, email);
            });

            // Assert
            StringAssert.Contains(exception.Message.ToLower(), "name");
        }

        [TestMethod]
        public void Constructor_EmptyName_ThrowsBusinessRuleException()
        {
            // Arrange
            var name = string.Empty;
            var email = new Email("juan@test.com");

            // Act
            var exception = Assert.Throws<BusinessRuleException>(() =>
            {
                new Patient(name, email);
            });

            // Assert
            StringAssert.Contains(exception.Message.ToLower(), "name");
        }

        [TestMethod]
        public void Constructor_WhitespaceName_ThrowsBusinessRuleException()
        {
            // Arrange
            var name = "   ";
            var email = new Email("juan@test.com");

            // Act
            var exception = Assert.Throws<BusinessRuleException>(() =>
            {
                new Patient(name, email);
            });

            // Assert
            StringAssert.Contains(exception.Message.ToLower(), "name");
        }

        [TestMethod]
        public void Constructor_NullEmail_ThrowsBusinessRuleException()
        {
            // Arrange
            var name = "Juan Pérez";
            Email? email = null;

            // Act
            var exception = Assert.Throws<BusinessRuleException>(() =>
            {
                new Patient(name, email!);
            });

            // Assert
            StringAssert.Contains(exception.Message.ToLower(), "email");
        }

        [TestMethod]
        public void Constructor_NameWithSpaces_PreservesOriginalValue()
        {
            // Arrange
            var name = "  Juan Pérez  ";
            var email = new Email("juan@test.com");

            // Act
            var patient = new Patient(name, email);

            // Assert
            Assert.AreEqual(name, patient.Name);
        }

        [TestMethod]
        public void Id_Setter_IsNotPublic()
        {
            // Arrange
            var property = typeof(Patient).GetProperty("Id");

            // Assert
            Assert.IsNotNull(property);
            Assert.IsFalse(property.SetMethod?.IsPublic ?? false);
        }

        [TestMethod]
        public void Name_Setter_IsNotPublic()
        {
            // Arrange
            var property = typeof(Patient).GetProperty("Name");

            // Assert
            Assert.IsNotNull(property);
            Assert.IsFalse(property.SetMethod?.IsPublic ?? false);
        }

        [TestMethod]
        public void Email_Setter_IsNotPublic()
        {
            // Arrange
            var property = typeof(Patient).GetProperty("Email");

            // Assert
            Assert.IsNotNull(property);
            Assert.IsFalse(property.SetMethod?.IsPublic ?? false);
        }
    }
}