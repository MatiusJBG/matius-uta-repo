# Refactorización — CleanTeeth.Application (CQRS -> Use Cases)

## Resumen
Se ha eliminado el enfoque CQRS y el uso de MediatR en la capa `CleanTeeth.Application`. La capa ahora expone *Use Cases* (Option B) que implementan la funcionalidad obligatoria: crear consultorio dental y consultar consultorio por Id.

## Cambios realizados (código)
- Eliminados: `IRequest`, `IRequestHandler`, `IMediator`, `SimpleMediator`, `Commands`, `Queries`, `Handlers`, y la referencia a `MediatR` en `CleanTeeth.Application.csproj`.
- Conservados: `Repository Pattern`, `IUnitOfWork`, validaciones (FluentValidation), excepciones, DTOs, `async/await`, y DI.
- Se mantiene la carpeta `UseCases/` con las implementaciones:
  - `UseCases/DentalOffices/CreateDentalOffice/` (request, validator, use case, interfaz)
  - `UseCases/DentalOffices/GetDentalOfficeDetail/` (request, dto, use case, interfaz)
- Actualizado: `RegisterApplicationServices.cs` registra los Use Cases y los validadores del ensamblado.

## Flujo de ejecución (CreateDentalOffice)
1. La capa de presentación (o controller) crea un `CreateDentalOfficeRequest` y solicita al `ICreateDentalOfficeUseCase.Execute(request)`.
2. El Use Case valida el request mediante el `IValidator<CreateDentalOfficeRequest>` (FluentValidation).
3. Si es válido, el Use Case crea la entidad `DentalOffice`, llama al `IDentalOfficeRepository.Add(...)` y luego a `IUnitOfWork.Commit()`.
4. En caso de excepción, el Use Case invoca `IUnitOfWork.RollBack()` y re-lanza la excepción.
5. Devuelve el `Guid` del consultorio creado.

## Flujo de ejecución (GetDentalOfficeDetail)
1. La capa de presentación solicita `IGetDentalOfficeDetailUseCase.Execute(request)`.
2. El Use Case consulta el `IDentalOfficeRepository.GetById(request.Id)`.
3. Si no existe, lanza `NotFoundException`.
4. Convierte la entidad a `DentalOfficeDetailDto` y la retorna.

## Cambios arquitectónicos y motivos
- Reemplazo de CQRS/MediatR por *Use Cases*: facilita la lectura y hace explícito el contrato por cada caso de uso, evita indireccionamientos y complejidad innecesaria para este tamaño de proyecto.
- Separación de responsabilidades: la lógica de orquestación (validación, persistencia, transacciones) está en Use Cases; ningún acceso a infraestructura (DbContext, repositorios concretos) se introduce en la capa Application.
- DI centralizada: `RegisterApplicationServices.cs` registra Use Cases y validadores; la aplicación anfitriona debe registrar las implementaciones concretas de `IDentalOfficeRepository` y `IUnitOfWork` (en Infrastructure).

## Comparación breve
- CQRS (MediatR): +muy popular en .NET, buen desacoplo entre petición y handler, útil en sistemas complejos; -añade más clases y sobre-indirección para proyectos pequeños/medianos.
- Application Services: +menos clases, agrupa operaciones relacionadas; -puede crecer en tamaño y perder fine-grained separation por caso de uso.
- Use Cases: +claro, una clase por caso de uso, buena trazabilidad y pruebas; -más archivos pero mejor alineado con Clean Architecture.

## Ventajas/Desventajas del enfoque elegido (Use Cases)
- Ventajas:
  - Claridad y cohesión: una clase = un caso de uso.
  - Fácil de probar (unit tests independientes por caso de uso).
  - Mantiene principios de Clean Architecture y SRP.
- Desventajas:
  - Más archivos/boilerplate por operación.
  - Para escenarios con muchos cross-cutting handlers, MediatR puede facilitar pipelines (pero aquí se evita intencionalmente).

## Justificación técnica
- Requerimiento explícito: eliminar CQRS/MediatR.
- Mantener desacoplamiento y evitar lógica de infraestructura en Application requiere una capa que orqueste sin introducir frameworks adicionales. Use Cases cumple exactamente ese propósito.

## Cómo probar localmente
Desde la raíz del repo:

```powershell
cd "c:\Users\Lenovo\OneDrive\Desktop\Practica-Patrones\CleanTeeth"
# Build
dotnet build CleanTeeth.slnx -c Debug
# Ejecutar tests de dominio
dotnet test CleanTeeth.Domain.Tests\CleanTeeth.Domain.Tests.csproj -c Debug
```

## Siguientes pasos sugeridos
- Verificar que `Infrastructure` registra `IDentalOfficeRepository` e `IUnitOfWork` en el contenedor.
- Añadir tests unitarios para los Use Cases (si no existen).
- Actualizar la capa de presentación para invocar directamente los Use Cases.

---

Si quieres, genero un README resumido adicional con la comparación en formato entregable para la práctica (texto listo para pegar en el informe).