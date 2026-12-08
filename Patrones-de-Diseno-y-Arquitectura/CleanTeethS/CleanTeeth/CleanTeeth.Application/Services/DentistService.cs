namespace CleanTeeth.Application.Services;

public interface IDentistService
{
    Task GetByIdAsync(Guid id);
}

public class DentistService : IDentistService
{
    public Task GetByIdAsync(Guid id) => throw new NotImplementedException();
}
