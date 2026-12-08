using CleanTeeth.Application.Contracts.Persistence;
using CleanTeeth.Application.Contracts.Repositories;
using CleanTeeth.Application.Utilities;
using CleanTeeth.Domain.Entities;
namespace CleanTeeth.Application.Features.DentalOffices.Commands.CreateDentalOffice;

public class CreateDentalOfficeCommandHandler :
IRequestHandler<CreateDentalOfficeCommand, Guid>
{
    private readonly IDentalOfficeRepository _repository;
    private readonly IUnitOfWork _unitOfWork;
    public CreateDentalOfficeCommandHandler(IDentalOfficeRepository repository,
   IUnitOfWork unitOfWork)
    {
        _repository = repository;
        _unitOfWork = unitOfWork;
    }
    public async Task<Guid> Handle(CreateDentalOfficeCommand command)
    {
        var dentalOffice = new DentalOffice(command.Name);
        try
        {
            var result = await _repository.Add(dentalOffice);
            await _unitOfWork.Commit();
            return result.Id;
        }
        catch (Exception)
        {
            await _unitOfWork.Rollback();
            throw;
        }
    }
}

//Preguntas de nivel senior PASO 16 
//¿Por qué el Handler no debe validar reglas de negocio como if(name.Length< 3)?
//Porque rompe la separacion de responsabilidades: el handler debe orquestar el caso de uso
//y delegar las reglas al dominio o a validadores especializados.Asi las reglas quedan reutilizables,
//faciles de testear y no se mezcla logica de negocio con logica de aplicacion.

//¿Qué pasaría exactamente si Commit() falla después de que Add() ya ejecutó?
//Depende de la implementacion: si Add solo marca la entidad en memoria, un fallo en Commit
//evita la persistencia(la transaccion se revierte). Si Add ya produjo efectos externos
//(llamadas, eventos, archivos), puedes quedar en un estado inconsistente.Por eso usar transacciones,
//manejar excepciones y evitar efectos colaterales antes del commit.

//¿Por qué usar IUnitOfWork en lugar de guardar directamente en el repositorio?
//IUnitOfWork agrupa varias operaciones en una unica transaccion, controla el SaveChanges/commit
//centralizado, mejora rendimiento (un solo guardado), facilita pruebas y desacopla repositorios
//de la responsabilidad de persistir. Tambien facilita rollback y la publicacion de eventos tras el commit.
