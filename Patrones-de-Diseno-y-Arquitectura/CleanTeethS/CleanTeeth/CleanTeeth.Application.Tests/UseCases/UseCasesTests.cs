using System;
using System.Linq;
using System.Collections.Generic;
using System.Threading.Tasks;
using Microsoft.VisualStudio.TestTools.UnitTesting;
using CleanTeeth.Application.UseCases.DentalOffices.CreateDentalOffice;
using CleanTeeth.Application.UseCases.DentalOffices.GetDentalOfficeById;
using CleanTeeth.Application.UseCases.DentalOffices.GetAllDentalOffices;
using CleanTeeth.Application.UseCases.DentalOffices.UpdateDentalOffice;
using CleanTeeth.Application.UseCases.DentalOffices.DeleteDentalOffice;
using CleanTeeth.Application.Contracts.Repositories;
using CleanTeeth.Application.Contracts.Persistence;
using CleanTeeth.Domain.Entities;

namespace CleanTeeth.Application.Tests.UseCases;

[TestClass]
public class UseCasesTests
{
    private FakeDentalOfficeRepository _fakeRepo = null!;
    private FakeUnitOfWork _fakeUow = null!;

    [TestInitialize]
    public void Setup()
    {
        _fakeRepo = new FakeDentalOfficeRepository();
        _fakeUow = new FakeUnitOfWork();
    }

    [TestMethod]
    public async Task CreateDentalOfficeUseCase_CreatesAndCommits()
    {
        var useCase = new CreateDentalOfficeUseCase(_fakeRepo, _fakeUow);
        var input = new CreateDentalOfficeInput("Clinica Uno");

        var output = await useCase.ExecuteAsync(input);

        Assert.AreEqual(1, _fakeRepo.AddCallCount);
        Assert.IsTrue(_fakeUow.SaveChangesAsyncCalled);
        Assert.AreEqual(output.Id, _fakeRepo.LastAdded?.Id);
    }

    [TestMethod]
    public async Task GetDentalOfficeByIdUseCase_ReturnsOutput()
    {
        var existing = new DentalOffice("Clinica Dos");
        _fakeRepo.Seed(existing);

        var useCase = new GetDentalOfficeByIdUseCase(_fakeRepo);

        var output = await useCase.ExecuteAsync(existing.Id);

        Assert.IsNotNull(output);
        Assert.AreEqual(existing.Id, output.Id);
        Assert.AreEqual(existing.Name, output.Name);
    }

    [TestMethod]
    public async Task GetAllDentalOfficesUseCase_ReturnsList()
    {
        _fakeRepo.Seed(new DentalOffice("Clinica 1"));
        _fakeRepo.Seed(new DentalOffice("Clinica 2"));

        var useCase = new GetAllDentalOfficesUseCase(_fakeRepo);

        var list = await useCase.ExecuteAsync();

        Assert.AreEqual(2, list.Count());
    }

    [TestMethod]
    public async Task UpdateDentalOfficeUseCase_UpdatesName()
    {
        var existing = new DentalOffice("Nombre Antiguo");
        _fakeRepo.Seed(existing);

        var useCase = new UpdateDentalOfficeUseCase(_fakeRepo, _fakeUow);
        var input = new UpdateDentalOfficeInput(existing.Id, "Nombre Nuevo");

        await useCase.ExecuteAsync(input);

        Assert.AreEqual("Nombre Nuevo", existing.Name);
        Assert.IsTrue(_fakeUow.SaveChangesAsyncCalled);
    }

    [TestMethod]
    public async Task DeleteDentalOfficeUseCase_RemovesEntity()
    {
        var existing = new DentalOffice("Para Borrar");
        _fakeRepo.Seed(existing);

        var useCase = new DeleteDentalOfficeUseCase(_fakeRepo, _fakeUow);
        var input = new DeleteDentalOfficeInput(existing.Id);

        await useCase.ExecuteAsync(input);

        var result = await _fakeRepo.GetByIdAsync(existing.Id);
        Assert.IsNull(result);
        Assert.IsTrue(_fakeUow.SaveChangesAsyncCalled);
    }

    // --- Fakes ---
    private class FakeDentalOfficeRepository : IDentalOfficeRepository
    {
        private readonly Dictionary<Guid, DentalOffice> _store = new();
        public int AddCallCount { get; private set; }
        public DentalOffice? LastAdded { get; private set; }

        public void Seed(DentalOffice office) => _store[office.Id] = office;

        public Task<DentalOffice> AddAsync(DentalOffice entity)
        {
            AddCallCount++;
            _store[entity.Id] = entity;
            LastAdded = entity;
            return Task.FromResult(entity);
        }

        public Task DeleteAsync(DentalOffice entity)
        {
            _store.Remove(entity.Id);
            return Task.CompletedTask;
        }

        public Task<IEnumerable<DentalOffice>> GetAllAsync() => Task.FromResult<IEnumerable<DentalOffice>>(_store.Values.ToList());

        public Task<DentalOffice?> GetByIdAsync(Guid id)
        {
            _store.TryGetValue(id, out var office);
            return Task.FromResult(office);
        }

        public Task UpdateAsync(DentalOffice entity)
        {
            _store[entity.Id] = entity;
            return Task.CompletedTask;
        }
    }

    private class FakeUnitOfWork : IUnitOfWork
    {
        public bool SaveChangesAsyncCalled { get; private set; }
        public Task Commit() => Task.CompletedTask;
        public Task RollBack() => Task.CompletedTask;
        public Task SaveChangesAsync()
        {
            SaveChangesAsyncCalled = true;
            return Task.CompletedTask;
        }
    }
}
