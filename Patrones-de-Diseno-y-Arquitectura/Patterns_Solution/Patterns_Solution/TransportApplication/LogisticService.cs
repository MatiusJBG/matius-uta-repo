namespace TransportApplication;

// Cliente: solo conoce la interfaz

public class LogisticService
{
    private readonly ITransportFactory _factory;

    //inyección por constructor
    public LogisticService(ITransportFactory factory)
    {
        _factory = factory;
    }

    public string ProcessDelivery(string type)
    {
        var transport = _factory.Create(type);
        return transport.Deliver();
    }
}
