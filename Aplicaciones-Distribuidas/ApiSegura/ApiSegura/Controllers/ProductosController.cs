using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

[ApiController]
[Route("api/productos")]
public class ProductosController : ControllerBase
{
    private readonly AppDbContext _context;

    public ProductosController(AppDbContext context)
    {
        _context = context;
    }

    [HttpGet]
    public async Task<IActionResult> GetProductos()
    {
        var authHeader = Request.Headers["Authorization"].ToString();

        if (string.IsNullOrEmpty(authHeader) || !authHeader.StartsWith("Bearer "))
        {
            return Unauthorized(new { error = "Token no enviado" });
        }

        var tokenRecibido = authHeader.Replace("Bearer ", "");

        var tokenValido = await _context.Tokens
            .FirstOrDefaultAsync(t =>
                t.Token == tokenRecibido &&
                t.Activo == true &&
                t.FechaExpiracion > DateTime.Now);

        if (tokenValido == null)
        {
            return Unauthorized(new { error = "Token inválido o expirado" });
        }

        var productos = await _context.Productos.ToListAsync();

        return Ok(productos);
    }

    [HttpPost]
    public async Task<IActionResult> PostProducto(Producto producto)
    {
        var authHeader = Request.Headers["Authorization"].ToString();

        if (string.IsNullOrEmpty(authHeader) || !authHeader.StartsWith("Bearer "))
        {
            return Unauthorized(new { error = "Token no enviado" });
        }

        var tokenRecibido = authHeader.Replace("Bearer ", "");

        var tokenValido = await _context.Tokens
            .FirstOrDefaultAsync(t =>
                t.Token == tokenRecibido &&
                t.Activo == true &&
                t.FechaExpiracion > DateTime.Now);

        if (tokenValido == null)
        {
            return Unauthorized(new { error = "Token inválido o expirado" });
        }

        _context.Productos.Add(producto);
        await _context.SaveChangesAsync();

        return Ok(producto);
    }

    [HttpPut("{id}")]
    public async Task<IActionResult> PutProducto(int id, Producto producto)
    {
        var authHeader = Request.Headers["Authorization"].ToString();

        if (string.IsNullOrEmpty(authHeader) || !authHeader.StartsWith("Bearer "))
        {
            return Unauthorized(new { error = "Token no enviado" });
        }

        var tokenRecibido = authHeader.Replace("Bearer ", "");

        var tokenValido = await _context.Tokens
            .FirstOrDefaultAsync(t =>
                t.Token == tokenRecibido &&
                t.Activo == true &&
                t.FechaExpiracion > DateTime.Now);

        if (tokenValido == null)
        {
            return Unauthorized(new { error = "Token inválido o expirado" });
        }

        var existente = await _context.Productos.FindAsync(id);
        if (existente == null)
        {
            return NotFound();
        }

        existente.Nombre = producto.Nombre;
        existente.Precio = producto.Precio;
        existente.Imagen = producto.Imagen;
        existente.Stock = producto.Stock;
        await _context.SaveChangesAsync();

        return Ok(existente);
    }

    [HttpDelete("{id}")]
    public async Task<IActionResult> DeleteProducto(int id)
    {
        var authHeader = Request.Headers["Authorization"].ToString();

        if (string.IsNullOrEmpty(authHeader) || !authHeader.StartsWith("Bearer "))
        {
            return Unauthorized(new { error = "Token no enviado" });
        }

        var tokenRecibido = authHeader.Replace("Bearer ", "");

        var tokenValido = await _context.Tokens
            .FirstOrDefaultAsync(t =>
                t.Token == tokenRecibido &&
                t.Activo == true &&
                t.FechaExpiracion > DateTime.Now);

        if (tokenValido == null)
        {
            return Unauthorized(new { error = "Token inválido o expirado" });
        }

        var producto = await _context.Productos.FindAsync(id);
        if (producto == null)
        {
            return NotFound();
        }

        _context.Productos.Remove(producto);
        await _context.SaveChangesAsync();

        return Ok();
    }
}
