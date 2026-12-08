namespace CleanTeeth.Application.Contracts.Persistence;
//========================================================
//7  PATRON DE TRABAJO UNITARIO (UNIT OF WORK) PARA CONFIRMA 
//  O REVERTIR LOS CAMBIOS EN LA BASE DE DATOS
//========================================================
public interface IUnitOfWork
{
    Task Commit();
    Task Rollback();
}


 