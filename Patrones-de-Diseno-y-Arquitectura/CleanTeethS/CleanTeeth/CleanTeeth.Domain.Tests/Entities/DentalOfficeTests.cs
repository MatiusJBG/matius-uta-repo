using Microsoft.VisualStudio.TestTools.UnitTesting;
using CleanTeeth.Domain.Entities;
using CleanTeeth.Domain.Exceptions;
using System;

namespace CleanTeeth.Domain.Tests.Entities
{
    [TestClass]
    public class DentalOfficeTests
    {
        [TestMethod]
        public void Constructor_ValidName_CreatesDentalOfficeSuccessfully()
        {
            // Arrange
            var name = "Consultorio Central";

            // Act
            var office = new DentalOffice(name);

            // Assert
            Assert.IsNotNull(office);
            Assert.AreNotEqual(Guid.Empty, office.Id);
            Assert.AreEqual(name, office.Name);
        }

        [TestMethod]
        public void Constructor_SameName_CreatesDentalOfficesWithDifferentIds()
        {
            // Arrange
            var name = "Consultorio Central";

            // Act
            var office1 = new DentalOffice(name);
            var office2 = new DentalOffice(name);

            // Assert
            Assert.AreNotEqual(office1.Id, office2.Id);
        }

        [TestMethod]
        public void Constructor_NullName_ThrowsBusinessRuleException()
        {
            // Arrange
            string? name = null;

            // Act
            var exception = Assert.Throws<BusinessRuleException>(() =>
            {
                new DentalOffice(name!);
            });

            // Assert
            StringAssert.Contains(exception.Message.ToLower(), "name");
        }

        [TestMethod]
        public void Constructor_EmptyName_ThrowsBusinessRuleException()
        {
            // Arrange
            var name = string.Empty;

            // Act
            var exception = Assert.Throws<BusinessRuleException>(() =>
            {
                new DentalOffice(name);
            });

            // Assert
            StringAssert.Contains(exception.Message.ToLower(), "name");
        }

        [TestMethod]
        public void Constructor_WhitespaceName_ThrowsBusinessRuleException()
        {
            // Arrange
            var name = "   ";

            // Act
            var exception = Assert.Throws<BusinessRuleException>(() =>
            {
                new DentalOffice(name);
            });

            // Assert
            StringAssert.Contains(exception.Message.ToLower(), "name");
        }

        [TestMethod]
        public void Constructor_NameWithSpaces_PreservesOriginalValue()
        {
            // Arrange
            var name = "  Consultorio Norte  ";

            // Act
            var office = new DentalOffice(name);

            // Assert
            Assert.AreEqual(name, office.Name);
        }

        [TestMethod]
        [DataRow("A")]
        [DataRow("C")]
        [DataRow("Consultorio 1")]
        [DataRow("Clínica Dental Norte")]
        [DataRow("Consultorio Odontológico Principal")]
        public void Constructor_VariousValidNames_CreatesSuccessfully(string validName)
        {
            // Act
            var office = new DentalOffice(validName);

            // Assert
            Assert.IsNotNull(office);
            Assert.AreEqual(validName, office.Name);
        }

        [TestMethod]
        public void Id_Setter_IsNotPublic()
        {
            // Arrange
            var property = typeof(DentalOffice).GetProperty("Id");

            // Assert
            Assert.IsNotNull(property);
            Assert.IsFalse(property.SetMethod?.IsPublic ?? false);
        }

        [TestMethod]
        public void Name_Setter_IsNotPublic()
        {
            // Arrange
            var property = typeof(DentalOffice).GetProperty("Name");

            // Assert
            Assert.IsNotNull(property);
            Assert.IsFalse(property.SetMethod?.IsPublic ?? false);
        }
    }
}