# Refactorización de Capa Application - Enfoque Application Services

## 1. DESCRIPCIÓN
Este proyecto ha sido refactorizado para migrar de un enfoque basado en **Casos de Uso (Use Cases)** y **CQRS/MediatR** hacia un enfoque de **Servicios de Aplicación (Application Services)**. Se ha consolidado la lógica de negocio por entidad en servicios centralizados, facilitando el mantenimiento y la inyección de dependencias directa.

## 2. REQUISITOS
- .NET 10 SDK (Versión actual del proyecto).
- Visual Studio 2022 o VS Code.
- Moq (para pruebas unitarias).

## 3. ESTRUCTURA DEL PROYECTO
- **Domain**: Entidades, interfaces de repositorio y lógica de negocio pura.
- **Application**: Servicios de aplicación (`Services/`), DTOs y lógica de orquestación.
- **Application.Tests**: Pruebas unitarias utilizando Moq para simular dependencias.

## 4. REGISTRO DE CAMBIOS (CHANGE LOG)
- **Eliminación**: Se removió la carpeta `UseCases/` y todos sus archivos asociados.
- **Adición**:
  - Carpeta `Application/Services/` con interfaces y clases.
  - Carpeta `Application/Services/Dtos/` para centralizar la transferencia de datos.
  - Implementación de `DentalOfficeService` con CRUD completo.
  - Creación de interfaces y servicios para `Patient`, `Dentist` y `Appointment` (Skeletons).
- **Modificaciones**:
  - `RegisterApplicationServices.cs`: Se eliminó el registro de casos de uso y se añadieron los servicios de aplicación.
  - `CleanTeeth.Domain`: Se expandió la entidad `DentalOffice` con campos adicionales (Address, Phone, Email) según el nuevo requerimiento.

## 5. INSTRUCCIONES DE EJECUCIÓN
Para compilar el proyecto:
```bash
dotnet build
```

## 6. INSTRUCCIONES DE PRUEBAS
Para ejecutar las pruebas unitarias (Service Tests):
```bash
dotnet test
```

## 7. COMPARACIÓN ARQUITECTÓNICA

| Criterio | CQRS / MediatR | Use Cases | Application Services (Actual) |
| :--- | :--- | :--- | :--- |
| **Organización** | Por Commands/Queries | Por Acción (SRP estricto) | Por Entidad (Agrupado) |
| **Clase Central** | Handler | UseCase | Service |
| **Mediador** | Sí | No | No |
| **Popularidad** | Alta en sistemas grandes | Creciente en Clean Arch | Estándar en .NET |
| **Granularidad** | Muy alta | Muy alta | Media |
| **Facilidad de Prueba** | Media | Alta | Alta |

## 8. JUSTIFICACIÓN TÉCNICA
Se ha elegido el enfoque de **Application Services** para este proyecto debido a que el sistema maneja operaciones CRUD relativamente simples sobre 4 entidades principales. Agrupar estas acciones en servicios por entidad reduce la dispersión de archivos (evitando tener 20 archivos de casos de uso) y proporciona una interfaz más cohesiva para los controladores de la API, manteniendo la separación de preocupaciones y la testabilidad sin la sobrecarga de un mediador.

## 9. FLUJO DE EJECUCIÓN (POST Create)
1. **Controller**: Recibe `CreateDentalOfficeInput`.
2. **Service**: Invoca `_service.CreateAsync(input)`.
3. **Validación**: El servicio verifica los datos (ej. Nombre no vacío).
4. **Mapeo**: Se crea la entidad `DentalOffice` a partir del input.
5. **Persistencia**: Se llama al repositorio `AddAsync` y a `SaveChangesAsync` del Unit of Work.
6. **Mapeo Out**: Se convierte la entidad a `DentalOfficeDto` y se retorna al controlador (201 Created).

---
**Autor**: Equipo de Desarrollo Senior - Refactorización Clean Architecture.
