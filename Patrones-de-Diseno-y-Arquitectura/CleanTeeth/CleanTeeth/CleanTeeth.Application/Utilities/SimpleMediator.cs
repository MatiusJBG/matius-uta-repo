using CleanTeeth.Application.Exceptions;
using FluentValidation;
using FluentValidation.Results;
namespace CleanTeeth.Application.Utilities;

public class SimpleMediator : IMediator
{
    private readonly IServiceProvider _serviceProvider;
    public SimpleMediator(IServiceProvider serviceProvider)
    {
        _serviceProvider = serviceProvider;
    }
    public async Task<TResponse> Send<TResponse>(IRequest<TResponse> request)
    {
        var validatorType = typeof(IValidator<>).MakeGenericType(request.GetType());
        var validator = _serviceProvider.GetService(validatorType);
        if (validator is not null)
        {
            var validateMethod = validatorType.GetMethod("ValidateAsync");
            var taskToValidate = (Task)validateMethod!.Invoke(validator, new object[] { request, CancellationToken.None })!;
            await taskToValidate;
            var result = taskToValidate.GetType().GetProperty("Result");
            var validationResult =
           (ValidationResult)result!.GetValue(taskToValidate)!;
            if (!validationResult.IsValid)
            {
                throw new CustomValidationException(validationResult);
            }
        }
        var handlerType = typeof(IRequestHandler<,>)
        .MakeGenericType(request.GetType(), typeof(TResponse));
        var handler = _serviceProvider.GetService(handlerType);
        if (handler is null)
        {
            throw new MediatorException($"Handler was not found for { request.GetType().Name }");
        }
        var method = handlerType.GetMethod("Handle")!;
        return await (Task<TResponse>)method.Invoke(handler, new object[]
       { request })!;
    }

}

//Preguntas paso 18 
//¿Por qué SimpleMediator usa Reflexión en lugar de llamadas directas a los Handlers?
//SimpleMediator usa reflexion para resolver e invocar handlers en tiempo de ejecucion sin depender de tipos genericos en compilacion.
//Esto facilita un diseño muy generico que busca e invoca el metodo Handle segun el tipo del mensaje y evita mucho codigo boilerplate;
//tambien se usa si no hay o no se quiere un contenedor DI.

//¿Qué impacto tiene el uso de Reflexión en el performance y mantenibilidad del sistema?
//En performance, la invocacion por reflexion es mas lenta que la llamada directa y puede ser notable por llamada si no hay caching.
//Se mitiga cacheando MethodInfo, creando delegates dinamicos o compilando expresiones. En mantenibilidad reduce la seguridad de tipos,
//complica refactors y la depuracion, pero aporta flexibilidad y menos acoplamiento explicito.

//¿Qué diferencia concreta aportaría agregar Pipeline behaviors como en MediatR real?
//Agregar pipeline behaviors (como en MediatR) permite insertar middleware ordenado alrededor del handler para validacion, autorizacion,
//logging, transacciones o caching. Esto separa responsabilidades y evita repetir codigo en cada handler, permite short-circuit y composabilidad.
//Concreto: menos duplicacion y mayor control, a cambio de algo mas de complejidad y coste por etapa en el pipeline.