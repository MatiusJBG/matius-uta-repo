using Microsoft.AspNetCore.Mvc;
using Practica001.DTOs;
using Practica001.Interfaces;
using Practica001.Models;

namespace Practica001.Controllers;

[Route("api/[controller]")]
[ApiController]
public class ProductController : ControllerBase
{
    private readonly IProductoService _service;

    public ProductController(IProductoService service)
    {
        _service = service;
    }

    [HttpGet]
    public async Task<ActionResult<List<DTOProductos>>> GetAll()
    {
        var productos = await _service.GetAllAsync();

        var result = productos.Select(p => new DTOProductos
        {
            Id = p.Id,
            Nombre = p.Nombre,
            Precio = p.Precio,
            Stock = p.Stock,
            Versions = p.Versions != null ? Convert.ToBase64String(p.Versions) : ""
        }).ToList();

        return Ok(result);
    }

    [HttpGet("{id}")]
    public async Task<ActionResult> GetById(int id)
    {
        var producto = await _service.GetByIdAsync(id);

        if (producto == null)
            return NotFound();

        var dto = new DTOProductos
        {
            Id = producto.Id,
            Nombre = producto.Nombre,
            Precio = producto.Precio,
            Stock = producto.Stock,
            Versions = producto.Versions != null ? Convert.ToBase64String(producto.Versions) : ""
        };

        return Ok(dto);
    }

    [HttpPost]
    public async Task<ActionResult> Create([FromBody] DTOProductos dto)
    {
        try
        {
            var producto = new Product
            {
                Nombre = dto.Nombre,
                Precio = dto.Precio,
                Stock = dto.Stock
            };
            await _service.AddAsync(producto);
            return CreatedAtAction(nameof(GetById), new { id = producto.Id }, new DTOProductos
            {
                Id = producto.Id,
                Nombre = producto.Nombre,
                Precio = producto.Precio,
                Stock = producto.Stock,
                Versions = producto.Versions != null ? Convert.ToBase64String(producto.Versions) : ""
            });
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new { error = ex.Message });
        }
    }

    [HttpPut("{id}")]
    public async Task<IActionResult> Update(int id, [FromBody] DTOProductos dto)
    {
        try
        {
            dto.Id = id;

            if (string.IsNullOrWhiteSpace(dto.Versions))
            {
                return BadRequest(new { error = "El campo 'versions' es obligatorio para el control de concurrencia." });
            }

            string cleanVersion = dto.Versions.Trim().Trim('"');
            byte[] versionBytes = Convert.FromBase64String(cleanVersion);
            var producto = new Product
            {
                Id = id,
                Nombre = dto.Nombre,
                Precio = dto.Precio,
                Stock = dto.Stock,
                Versions = versionBytes
            };

            await _service.UpdateAsync(id, producto, versionBytes);
            return Ok(new { mensaje = "Producto actualizado correctamente" });
        }
        catch (FormatException)
        {
            return BadRequest(new { error = "El formato de 'versions' debe ser una cadena Base64 válida." });
        }
        catch (InvalidOperationException ex)
        {
            return Conflict(new
            {
                error = "Conflicto de concurrencia",
                msg = ex.Message
            });
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new { error = ex.Message });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { error = "Error al actualizar", msg = ex.Message });
        }
    }

    [HttpDelete("{id}")]
    public async Task<IActionResult> Delete(int id)
    {
        try
        {
            await _service.DeleteAsync(id);
            return Ok(new { mensaje = "Producto eliminado correctamente" });
        }
        catch (Exception ex)
        {
            return BadRequest(new { error = ex.Message });
        }
    }
}
