using CleanTeeth.Domain.ValueObjects;
using SOLIDPrinciples.Application.Interfaces;
namespace SOLIDPrinciples.Infrastructure.Notifications.Emails;

public class SmtpEmailService : IEmailService
{

    public void Send(Email email)
    {
        // Aquí iría la lógica para enviar el correo electrónico utilizando SMTP
        Console.WriteLine($"Enviando correo a: {email.Value}");
    }
}
