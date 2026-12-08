**Guía de estudio — Refactorización CleanTeeth.Application (CQRS → Use Cases)**

**Propósito**: Este documento explica, paso a paso, la refactorización que convierte la capa `CleanTeeth.Application` de un diseño CQRS (MediatR) a Use Cases (una clase = un caso de uso). Está pensado para aprender los motivos, el flujo y cómo probar y extender la capa Application.

- **Proyecto**: [CleanTeeth.Application](CleanTeeth.Application#L1)
- **Entrega resumen**: [REFactor_Deliverables.md](CleanTeeth.Application/REFactor_Deliverables.md#L1)

**1. Conceptos clave (rápido)**
- **Use Case**: una clase que implementa un caso de uso del sistema (ej.: `CreateDentalOfficeUseCase`).
- **Repository Pattern**: abstracción de acceso a datos (`IDentalOfficeRepository`).
- **Unit of Work**: controla commit/rollback (`IUnitOfWork`).
- **Validación**: reglas con FluentValidation (validadores escaneados en DI).
- **Excepciones de dominio/application**: `NotFoundException`, `CustomValidationException`, etc.

**2. Qué cambió y por qué**
- Se eliminó MediatR y los artefactos CQRS (Commands/Queries/Handlers, `IRequest`, `IRequestHandler`, `IMediator`, `SimpleMediator`).
- Se mantuvo el dominio intacto y se implementaron Use Cases por operación para mejorar trazabilidad y pruebas.
- Motivo: el enunciado pedía retirar CQRS; Use Cases favorecen claridad didáctica y alineación con Clean Architecture.

**3. Estructura importante (donde mirar)**
- `CleanTeeth.Application/RegisterApplicationServices.cs` — registro de Use Cases y validadores.
- `CleanTeeth.Application/UseCases/DentalOffices/CreateDentalOffice/` — `ICreateDentalOfficeUseCase`, `CreateDentalOfficeRequest`, `CreateDentalOfficeValidator`, `CreateDentalOfficeUseCase`.
  - Ver: [CreateDentalOfficeUseCase.cs](CleanTeeth.Application/UseCases/DentalOffices/CreateDentalOffice/CreateDentalOfficeUseCase.cs#L1)
- `CleanTeeth.Application/UseCases/DentalOffices/GetDentalOfficeDetail/` — `IGetDentalOfficeDetailUseCase`, `GetDentalOfficeDetailRequest`, `DentalOfficeDetailDto`, `GetDentalOfficeDetailUseCase`.
  - Ver: [GetDentalOfficeDetailUseCase.cs](CleanTeeth.Application/UseCases/DentalOffices/GetDentalOfficeDetail/GetDentalOfficeDetailUseCase.cs#L1)
- Tests: `CleanTeeth.Application.Tests/UseCases/UseCasesTests.cs` (tests unitarios de ejemplo).

**4. Flujo de ejecución (resumido)**
- Create
  - Llamada: `ICreateDentalOfficeUseCase.Execute(CreateDentalOfficeRequest)`
  - Validar request → crear entidad de dominio → `_dentalRepo.Add(...)` → `_transaction.Commit()` → devolver Id.
- Read (Get by Id)
  - Llamada: `IGetDentalOfficeDetailUseCase.Execute(GetDentalOfficeDetailRequest)`
  - Consultar `_dentalRepo.GetById(id)` → si null lanzar `NotFoundException` → mapear a DTO → devolver.

**5. Cómo ejecutar y probar (local)**
- Desde la raíz del repositorio:

```powershell
cd "c:\Users\Lenovo\OneDrive\Desktop\Practica-Patrones\CleanTeeth"
# Compilar
dotnet build CleanTeeth.slnx -c Debug
# Ejecutar todos los tests (incluye Application.Tests)
dotnet test CleanTeeth.slnx -c Debug --no-build
```

**6. Ejercicios para estudiar (sugeridos)**
- E1: Abrir `CreateDentalOfficeUseCase` y seguir el flujo de validación y transacción. Intentar cambiar el validador para añadir una regla nueva (por ejemplo, longitud mínima del nombre) y ejecutar tests.
- E2: Implementar un test adicional que verifique que `CreateDentalOfficeUseCase` llama a `RollBack()` cuando el repositorio lanza una excepción (usa un fake que lance excepción en `Add`).
- E3: Añadir un nuevo caso de uso `UpdateDentalOfficeName` en `UseCases/DentalOffices/` y crear tests para él.

**7. Cómo extender (guía práctica)**
- No modificar la capa Domain para cambiar Application: reutiliza las entidades y Value Objects.
- Registrar implementaciones concretas de `IDentalOfficeRepository` e `IUnitOfWork` en la capa Infrastructure (no en Application).
- Para integrar con una API, el controller debe inyectar los Use Cases y no acceder directamente a repositorios.

**8. Comparación simplificada (estudio)**
- CQRS+MediatR: +pipeline, +separación, -más clases/abstracciones.
- Use Cases: +claro para pruebas y seguimiento, +alineado con Clean Architecture, -más clases por operación.

**9. Recursos recomendados**
- Patrón Repository + Unit of Work: Microsoft docs y patrones de Martin Fowler.
- Clean Architecture y Use Cases: artículos y vídeos de Uncle Bob y ejemplos en .NET.

**10. Archivos relacionados (rápida referencia)**
- `CleanTeeth.Application/REFactor_Deliverables.md` — memoria técnica.
- `CleanTeeth.Application/RegisterApplicationServices.cs` — registro DI.
- `CleanTeeth.Application.Tests/UseCases/UseCasesTests.cs` — ejemplos de fakes y tests.


---
Si quieres, genero:
- un PDF listo para imprimir del README, o
- un `README_final.md` con la comparación formal lista para entregar en la práctica.

Dime cuál prefieres y lo creo.