namespace CleanTeeth.Application.Services;

public interface IAppointmentService
{
    Task GetByIdAsync(Guid id);
}

public class AppointmentService : IAppointmentService
{
    public Task GetByIdAsync(Guid id) => throw new NotImplementedException();
}
