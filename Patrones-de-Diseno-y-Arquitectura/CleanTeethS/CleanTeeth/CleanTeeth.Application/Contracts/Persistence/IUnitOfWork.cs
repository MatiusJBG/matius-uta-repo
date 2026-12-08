using System;
using System.Collections.Generic;
using System.Text;

namespace CleanTeeth.Application.Contracts.Persistence;
//======================================================
//7.Definir el contrato para confirmar o revertir
//transacciones de base de datos
//======================================================
public interface IUnitOfWork
{
    Task Commit(); 
    Task RollBack();
    Task SaveChangesAsync();
}
