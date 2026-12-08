# Auditoría y Refactorización de la Capa Application

## 1. OBJETIVO DE LA REFACTORIZACIÓN
Se ha realizado una migración completa de la capa Application de un patrón basado en CQRS/MediatR a un enfoque puramente orientado a **Casos de Uso (Use Cases)**. Se han eliminado todas las dependencias de mediadores y se ha estructurado el código para maximizar la separación de preocupaciones y la testabilidad.

## 2. REGISTRO DE CAMBIOS (CHANGE LOG)
- **Carpetas y archivos eliminados**: Se han removido las referencias a `MediatR` y los archivos de interfaces `ICreateDentalOfficeUseCase` e `IGetDentalOfficeDetailUseCase` que seguían un patrón antiguo.
- **Carpetas y archivos añadidos**: 
  - Estructura `Application/UseCases/{Entidad}/{Acción}/` para todas las entidades.
  - Implementación completa de 5 casos de uso para `DentalOffice`.
- Creación de 15 esqueletos para `Patients`, `Dentists` y `Appointmqents`.
- **Modificaciones en DI**: Se ha actualizado `RegisterApplicationServices.cs` para registrar manualmente los casos de uso sin depender de escaneo automático de handlers.
- **Correcciones de Compilación**:
  - Unificación de métodos asíncronos en repositorios (`AddAsync`, `GetByIdAsync`, `UpdateAsync`, `DeleteAsync`).
  - Ajuste en el lanzamiento de `NotFoundException` para mensajes personalizados.
  - Sincronización de llamadas en `GetDentalOfficeDetailUseCase` tras el renombre de interfaces.

## 3. EXPLICACIÓN DEL FLUJO DE EJECUCIÓN (HTTP POST CreateDentalOffice)
1. **Controller**: Recibe el `CreateDentalOfficeInput` (DTO).
2. **UseCase**: El controlador invoca `CreateDentalOfficeUseCase.ExecuteAsync(input)`.
3. **Validación**: El caso de uso valida que los datos de entrada cumplan con las reglas mínimas (ej. nombre no vacío).
4. **Dominio**: Se crea la entidad `DentalOffice` protegiendo sus invariantes.
5. **Repositorio**: Se llama a `IDentalOfficeRepository.Add(entity)`.
6. **Persistencia**: Se invoca `IUnitOfWork.SaveChangesAsync()` para confirmar la transacción.
7. **Salida**: El caso de uso retorna un `CreateDentalOfficeOutput` con los datos de la entidad creada.

## 4. COMPARACIÓN ARQUITECTÓNICA

| Criterio | CQRS (MediatR) | Use Cases (Actual) |
| :--- | :--- | :--- |
| **Organización** | Por Commands/Queries | Por Entidad y Acción |
| **Clase Central** | Handler | UseCase |
| **Mediador** | Sí (Acoplamiento indirecto) | No (Inyección directa) |
| **Granularidad** | Alta (Una clase por operación) | Alta (Una clase por operación) |
| **Acoplamiento** | Bajo (vía eventos/mensajes) | Bajo (vía interfaces/DI) |
| **Facilidad de Prueba** | Media (requiere mock de mediator) | Alta (inyección directa de mocks) |

**Análisis**: Aunque CQRS es potente para sistemas complejos con alta carga de lectura/escritura, para este proyecto de gestión dental con operaciones CRUD estándar, el enfoque de **Casos de Uso** proporciona una claridad superior sin la sobrecarga de un framework de mediación.

## 5. VENTAJAS Y DESVENTAJAS DEL ENFOQUE DE CASOS DE USO
**Ventajas**:
1. **Claridad**: Cada archivo describe exactamente qué hace el sistema (Screaming Architecture).
2. **Sin dependencias mágicas**: No hay "magia" de MediatR; el flujo de ejecución es explícito y fácil de seguir (F12 funciona siempre).
3. **Mantenibilidad**: Los cambios en un caso de uso no afectan a otros.

**Desventajas**:
1. **Verbocidad**: Requiere más archivos y carpetas que un servicio de aplicación tradicional.
2. **Registro de DI**: Requiere un registro manual o por convención de cada clase.

## 6. JUSTIFICACIÓN TÉCNICA
Se ha elegido el enfoque de **Casos de Uso** sobre *Application Services* tradicionales porque 
permite cumplir estrictamente con el 
**Principio de Responsabilidad Única (SRP)**. 
Al tener una clase por operación, evitamos que los servicios de aplicación 
se conviertan en clases "dios" que contienen cientos de líneas de código. 
Además, al eliminar MediatR, reducimos la complejidad cognitiva y facilitamos 
el mantenimiento para desarrolladores que no estén familiarizados con patrones de mensajería, 
manteniendo una arquitectura limpia y desacoplada.

## 7. ESTRUCTURA DE DIRECTORIOS GENERADA
```text
Application/
├── UseCases/
│   ├── DentalOffices/
│   │   ├── CreateDentalOffice/
│   │   │   ├── CreateDentalOfficeUseCase.cs (IMPLEMENTADO)
│   │   │   ├── CreateDentalOfficeInput.cs
│   │   │   └── CreateDentalOfficeOutput.cs
│   │   ├── GetDentalOfficeById/
│   │   │   ├── GetDentalOfficeByIdUseCase.cs (IMPLEMENTADO)
│   │   │   └── GetDentalOfficeByIdOutput.cs
│   │   ├── GetAllDentalOffices/
│   │   │   ├── GetAllDentalOfficesUseCase.cs (IMPLEMENTADO)
│   │   │   └── GetAllDentalOfficesOutput.cs
│   │   ├── UpdateDentalOffice/
│   │   │   ├── UpdateDentalOfficeUseCase.cs (IMPLEMENTADO)
│   │   │   ├── UpdateDentalOfficeInput.cs
│   │   │   └── UpdateDentalOfficeOutput.cs
│   │   └── DeleteDentalOffice/
│   │       ├── DeleteDentalOfficeUseCase.cs (IMPLEMENTADO)
│   │       └── DeleteDentalOfficeInput.cs
│   ├── Patients/ (SKELETONS)
│   │   ├── CreatePatient/CreatePatientUseCase.cs
│   │   ├── GetPatientById/GetPatientByIdUseCase.cs
│   │   ├── GetAllPatients/GetAllPatientsUseCase.cs
│   │   ├── UpdatePatient/UpdatePatientUseCase.cs
│   │   └── DeletePatient/DeletePatientUseCase.cs
│   ├── Dentists/ (SKELETONS)
│   │   └── ... (5 archivos)
│   └── Appointments/ (SKELETONS)
│       └── ... (5 archivos)
```
