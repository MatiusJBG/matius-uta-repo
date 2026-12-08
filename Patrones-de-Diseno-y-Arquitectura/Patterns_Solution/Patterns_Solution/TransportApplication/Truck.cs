namespace TransportApplication;

// <summary>
// ConcreteProduct A
// </summary>

public class Truck : Transport
{
    // método factory
    public override string Deliver()
    {
        return "Entrega por camión";
    }
}
