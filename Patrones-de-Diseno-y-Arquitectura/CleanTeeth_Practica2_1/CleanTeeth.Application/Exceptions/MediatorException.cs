namespace CleanTeeth.Application.Exceptions;

//=================================================================
// 13. PERMITE QUE EL MIEDIADOR PUEDA LANZAR EXCEPCIONES PERSONALIZADAS PARA MANEJAR ERRORES DE NEGOCIO
// NO ENCONTRO UN HANDLER(USE CASE) REGISTRADO EN EL SISTEMA
//=================================================================
public class MediatorException : Exception
{
    public MediatorException(string message) :base(message)
    {

        
    }
}
