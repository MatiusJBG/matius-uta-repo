namespace TransportApplication;

// ConcreteCreator: la fábrica concreta

public class TransportFactory : ITransportFactory
{
    public Transport Create(string type)
    {
        switch (type)
        {
            case "road": return new Truck();
                //break;

            case "sea": return new Ship();
                //break;

            default:
                throw new ArgumentException("Tipo de transporte no válido");
        }
    }
}
