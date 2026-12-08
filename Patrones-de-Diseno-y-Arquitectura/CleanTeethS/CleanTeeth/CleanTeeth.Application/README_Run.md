# Guía de Ejecución y Pruebas - CleanTeeth

Esta guía detalla los pasos para compilar, probar y verificar el funcionamiento del sistema tras la refactorización a **Casos de Uso**.

## 1. Requisitos Previos
- .NET 10 SDK instalado.
- Visual Studio 2022 o VS Code.

## 2. Compilación del Proyecto
Para asegurar que todas las dependencias y la nueva estructura son correctas, ejecuta:

```bash
dotnet build
```

## 3. Ejecución de Pruebas Unitarias (Verificación de Lógica)
Dado que la capa de aplicación es puramente lógica y no depende de una base de datos real (usa interfaces), la mejor forma de probar los **Casos de Uso** es a través de los tests unitarios actualizados.

Para ejecutar todos los tests:
```bash
dotnet test
```

### ¿Qué se está probando?
Se han actualizado y expandido los tests en `CleanTeeth.Application.Tests` para cubrir el CRUD completo de `DentalOffice`:
- **Create**: Verifica que se cree la entidad y se llame a `SaveChangesAsync`.
- **GetById**: Verifica la recuperación correcta de datos.
- **GetAll**: Verifica que se listen todas las entidades seedeadas.
- **Update**: Verifica que el cambio de nombre se persista en el dominio.
- **Delete**: Verifica la eliminación lógica/física de la entidad.

## 4. Pruebas Manuales (Integración Futura)
Si deseas integrar estos casos de uso en un controlador de API, el flujo de prueba sería:

1. **POST `/api/dentaloffices`**: Envía un JSON con `{ "name": "Clinica Central" }`. Esto disparará `CreateDentalOfficeUseCase`.
2. **GET `/api/dentaloffices/{id}`**: Recuperará los detalles usando `GetDentalOfficeByIdUseCase`.
3. **PUT `/api/dentaloffices`**: Enviará el ID y el nuevo nombre para `UpdateDentalOfficeUseCase`.
4. **DELETE `/api/dentaloffices/{id}`**: Eliminará el registro vía `DeleteDentalOfficeUseCase`.

## 5. Estructura de Datos para Pruebas
Los DTOs (Inputs/Outputs) están diseñados para ser simples:

- **Input de Creación/Actualización**:
  ```csharp
  public record CreateDentalOfficeInput(string Name);
  public record UpdateDentalOfficeInput(Guid Id, string Name);
  ```
- **Output**:
  ```csharp
  public record CreateDentalOfficeOutput(Guid Id, string Name);
  ```

## 6. Solución de Problemas
- **Error de Compilación**: Asegúrate de que los namespaces en `RegisterApplicationServices.cs` coincidan con la nueva ubicación de los archivos en `UseCases/`.
- **Test Fallido**: Verifica que los "Fakes" en el proyecto de tests implementen la interfaz `IRepository` con los nuevos nombres de métodos asíncronos (`Async`).
