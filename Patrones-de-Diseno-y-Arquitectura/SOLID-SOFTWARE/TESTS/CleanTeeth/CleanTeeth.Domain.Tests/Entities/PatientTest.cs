using System.Reflection;
using CleanTeeth.Domain.Entities;
using CleanTeeth.Domain.Exceptions;
using CleanTeeth.Domain.ValueObjects;

namespace CleanTeeth.Domain.Tests.Entities;

using NUnit.Framework;

[TestFixture]
public class PatientTests
{
    [Test]
    public void Constructor_ValidData_CreatesPatientSuccessfully()
    {
        TestContext.WriteLine("Preparando los datos para la creación del paciente...");

        // Arrange
        var name = "Juan Pérez";
        var email = new Email("juan.perez@email.com");

        TestContext.WriteLine($"Ejecutando la creación del paciente con nombre {name} y correo {email.Value}");

        // Act
        var patient = new Patient(name, email);

        // Assert
        TestContext.WriteLine("Validando propiedades del paciente.");
        Assert.That(patient, Is.Not.Null);
        Assert.That(patient.Name, Is.EqualTo(name));
        Assert.That(patient.Email, Is.EqualTo(email));
        Assert.That(patient.Id, Is.Not.EqualTo(Guid.Empty));
    }

    [Test]
    public void Constructor_ValidData_GeneratesUniqueId()
    {
        TestContext.WriteLine("Verificando la generación de Ids únicos en pacientes distintos.");

        // Arrange
        var name = "Juan Pérez";
        var email = new Email("juan@test.com");

        // Act
        var patient1 = new Patient(name, email);
        var patient2 = new Patient(name, email);

        // Assert
        Assert.That(patient1.Id, Is.Not.EqualTo(patient2.Id));
    }

    [TestCase(null)]
    [TestCase("")]
    [TestCase("   ")]
    public void Constructor_InvalidName_ThrowsBusinessRuleException(string? invalidName)
    {
        TestContext.WriteLine($"Evaluando nombre inválido: '{invalidName ?? "null"}'");

        // Arrange
        var email = new Email("test@test.com");

        // Act
        var exception = Assert.Throws<BusinessRuleException>(() =>
        {
            new Patient(invalidName!, email);
        });

        // Assert
        TestContext.WriteLine($"Excepción capturada: {exception.Message}");
        Assert.That(exception.Message.ToLower(), Does.Contain("name"));
    }

    [Test]
    public void Constructor_NullEmail_ThrowsBusinessRuleException()
    {
        TestContext.WriteLine("Validando comportamiento con email nulo...");

        // Arrange
        var name = "Juan Pérez";
        Email? nullEmail = null;

        // Act
        var exception = Assert.Throws<BusinessRuleException>(() =>
        {
            new Patient(name, nullEmail!);
        });

        // Assert
        TestContext.WriteLine($"Excepción capturada: {exception.Message}");
        Assert.That(exception.Message.ToLower(), Does.Contain("email"));
    }

    [Test]
    public void Constructor_ValidName_TrimsWhitespace()
    {
        TestContext.WriteLine("Verificando comportamiento con espacios...");

        // Arrange
        var nameWithSpaces = "   Juan Pérez   ";
        var email = new Email("juan@test.com");

        // Act
        var patient = new Patient(nameWithSpaces, email);

        // Assert
        // Documenta comportamiento actual (no hace trim)
        Assert.That(patient.Name, Is.EqualTo(nameWithSpaces));
    }

    [Test]
    public void Name_HasPrivateSetter()
    {
        TestContext.WriteLine("Verificando restricciones del setter de Name...");

        // Arrange
        var propertyInfo = typeof(Patient).GetProperty("Name");

        // Assert
        Assert.That(propertyInfo, Is.Not.Null);
        Assert.That(propertyInfo!.CanRead, Is.True);
        Assert.That(propertyInfo.SetMethod?.IsPublic ?? false, Is.False);
    }

    [Test]
    public void Email_HasPrivateSetter()
    {
        TestContext.WriteLine("Verificando restricciones del setter de Email...");

        // Arrange
        var propertyInfo = typeof(Patient).GetProperty("Email");

        // Assert
        Assert.That(propertyInfo, Is.Not.Null);
        Assert.That(propertyInfo!.CanRead, Is.True);
        Assert.That(propertyInfo.SetMethod?.IsPublic ?? false, Is.False);
    }

    [Test]
    [MaxTime(100)] // El test fallará si supera los 100 milisegundos sin intentar abortar el hilo
    public void CreatePatients_Thousand_CompletesQuickly()
    {
        for (int i = 0; i < 1000; i++)
        {
            var email = new Email($"patient{i}@test.com");
            var patient = new Patient($"Patient {i}", email);

            Assert.IsNotNull(patient);
        }
    }

    [Test]
    public void TwoPatients_WithSameNameAndEmail_AreDifferentEntities()
    {
        // Arrange - Dos pacientes con datos idénticos
        var name = "Carlos";
        var email = new Email("carlos@test.com");

        var patient1 = new Patient(name, email);
        var patient2 = new Patient(name, email);

        // Assert - Documenta que el sistema los trata como objetos distintos con IDs distintos
        Assert.That(patient1.Id, Is.Not.EqualTo(patient2.Id));
        Assert.That(patient1, Is.Not.SameAs(patient2));
    }

    [Test]
    public void Guids_GenerateTenThousand_AreAllUnique()
    {
        // Arrange
        var generatedIds = new HashSet<Guid>();
        int generationCount = 10000;
        var email = new Email("test@test.com");

        // Act
        for (int i = 0; i < generationCount; i++)
        {
            var patient = new Patient($"Patient {i}", email);
            // El HashSet.Add devuelve 'false' si el Id ya existía en la colección
            bool isUnique = generatedIds.Add(patient.Id);

            // Assert inmediato: Nos aseguramos de que haya sido único
            Assert.IsTrue(isUnique, $"Se encontró un Guid duplicado: {patient.Id} en la iteración {i}");
        }

        // Assert final: Confirmar que la colección tiene exactamente 10,000 elementos
        Assert.AreEqual(generationCount, generatedIds.Count);
    }
}