namespace TransportApplication;

// <summary>
// Creator: Interfaz de la fábrica
// </summary>

public interface ITransportFactory
{
    Transport Create(string type);
}
