namespace Practica001.DTOs;

public class DTOProductos
{
    public int Id { get; set; }
    public string Nombre { get; set; } = "";
    public decimal Precio { get; set; }
    public int Stock { get; set; }
    public string Versions { get; set; } = "";
}
