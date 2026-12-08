

namespace CleanTeeth.Application.Exceptions;

public class NotFoundException : Exception
{
    public NotFoundException() 
        : base("La entidad solicitada no fue encontrada en el sistema.")
    {
    }

    public NotFoundException(string message) 
        : base(message)
    {
    }

    public NotFoundException(string message, Exception innerException)
        : base(message, innerException)
    {
    }
}
