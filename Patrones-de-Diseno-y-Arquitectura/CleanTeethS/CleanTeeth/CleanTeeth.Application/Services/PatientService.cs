namespace CleanTeeth.Application.Services;

public interface IPatientService
{
    Task GetByIdAsync(Guid id);
}

public class PatientService : IPatientService
{
    public Task GetByIdAsync(Guid id) => throw new NotImplementedException();
}
