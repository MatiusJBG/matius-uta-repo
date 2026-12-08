using CleanTeeth.Domain.Entities;
using CleanTeeth.Domain.ValueObjects;
using SOLIDPrinciples.Application.Interfaces;

namespace SOLIDPrinciples.Infrastructure.Notifications.SMS;

public class TwilioSmService : ISmsService
{
    public void Send(Patient patient)
    {
        Console.WriteLine($"SMS enviado con  Twilio {patient.Name}");

    }
}
