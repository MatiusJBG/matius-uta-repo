

namespace CleanTeeth.Application.Exceptions;


//====================================================================
//13.Permite que indicar que el mediador no encontro un handler registrado en el sistema
//====================================================================
public class MediatorException : Exception
{
    public MediatorException(string message) : base(message)
    {

    }
}