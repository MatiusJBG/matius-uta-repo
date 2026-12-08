using CleanTeeth.Domain.Entities;

namespace CleanTeeth.Application.Contracts.Repositories;
//========================================================
//4. Crear una interfaz especifica para la entidad DentalOffice
//========================================================
public interface IDentalOfficeRepository : IRepository<DentalOffice>
{
   //AQUI SE AGREGAN LOS METODOS ESPECIFICOSS PARA ESTA ENTIDAD
    //Task<DentalOffice> GetByName();



}
