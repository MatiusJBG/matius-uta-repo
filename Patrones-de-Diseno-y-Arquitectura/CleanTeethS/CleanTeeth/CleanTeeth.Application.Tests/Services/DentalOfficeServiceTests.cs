using CleanTeeth.Application.Contracts.Persistence;
using CleanTeeth.Application.Contracts.Repositories;
using CleanTeeth.Application.Exceptions;
using CleanTeeth.Application.Services;
using CleanTeeth.Application.Services.Dtos;
using CleanTeeth.Domain.Entities;
using Moq;

namespace CleanTeeth.Application.Tests.Services;

[TestClass]
public class DentalOfficeServiceTests
{
    private readonly Mock<IDentalOfficeRepository> _repoMock;
    private readonly Mock<IUnitOfWork> _uowMock;
    private readonly DentalOfficeService _service;

    public DentalOfficeServiceTests()
    {
        _repoMock = new Mock<IDentalOfficeRepository>();
        _uowMock = new Mock<IUnitOfWork>();
        _service = new DentalOfficeService(_repoMock.Object, _uowMock.Object);
    }

    [TestMethod]
    public async Task CreateAsync_ValidInput_ReturnsDto()
    {
        // Arrange
        var input = new CreateDentalOfficeInput("Clinica Moq", "Calle 1", "123", "moq@test.com");
        _repoMock.Setup(r => r.AddAsync(It.IsAny<DentalOffice>()))
                 .ReturnsAsync((DentalOffice o) => o);

        // Act
        var result = await _service.CreateAsync(input);

        // Assert
        Assert.IsNotNull(result);
        Assert.AreEqual(input.Name, result.Name);
        _repoMock.Verify(r => r.AddAsync(It.IsAny<DentalOffice>()), Times.Once);
        _uowMock.Verify(u => u.SaveChangesAsync(), Times.Once);
    }

    [TestMethod]
    [ExpectedException(typeof(NotFoundException))]
    public async Task CreateAsync_EmptyName_ThrowsException()
    {
        // Arrange
        var input = new CreateDentalOfficeInput("", null, null, null);

        // Act
        await _service.CreateAsync(input);
    }

    [TestMethod]
    public async Task GetByIdAsync_ExistingId_ReturnsDto()
    {
        // Arrange
        var id = Guid.NewGuid();
        var entity = new DentalOffice("Existente");
        _repoMock.Setup(r => r.GetByIdAsync(id)).ReturnsAsync(entity);

        // Act
        var result = await _service.GetByIdAsync(id);

        // Assert
        Assert.AreEqual(entity.Name, result.Name);
    }

    [TestMethod]
    [ExpectedException(typeof(NotFoundException))]
    public async Task GetByIdAsync_NonExistingId_ThrowsNotFound()
    {
        // Arrange
        _repoMock.Setup(r => r.GetByIdAsync(It.IsAny<Guid>())).ReturnsAsync((DentalOffice?)null);

        // Act
        await _service.GetByIdAsync(Guid.NewGuid());
    }

    [TestMethod]
    public async Task GetAllAsync_ReturnsList()
    {
        // Arrange
        var list = new List<DentalOffice> { new("C1"), new("C2") };
        _repoMock.Setup(r => r.GetAllAsync()).ReturnsAsync(list);

        // Act
        var result = await _service.GetAllAsync();

        // Assert
        Assert.AreEqual(2, result.Count());
    }

    [TestMethod]
    public async Task UpdateAsync_ExistingId_ReturnsUpdatedDto()
    {
        // Arrange
        var id = Guid.NewGuid();
        var entity = new DentalOffice("Antiguo");
        _repoMock.Setup(r => r.GetByIdAsync(id)).ReturnsAsync(entity);
        var input = new UpdateDentalOfficeInput("Nuevo", "Dir", "Tel", "Mail");

        // Act
        var result = await _service.UpdateAsync(id, input);

        // Assert
        Assert.AreEqual("Nuevo", result.Name);
        _uowMock.Verify(u => u.SaveChangesAsync(), Times.Once);
    }

    [TestMethod]
    public async Task DeleteAsync_ExistingId_CallsDelete()
    {
        // Arrange
        var id = Guid.NewGuid();
        var entity = new DentalOffice("Borrar");
        _repoMock.Setup(r => r.GetByIdAsync(id)).ReturnsAsync(entity);

        // Act
        await _service.DeleteAsync(id);

        // Assert
        _repoMock.Verify(r => r.DeleteAsync(entity), Times.Once);
        _uowMock.Verify(u => u.SaveChangesAsync(), Times.Once);
    }
}
