using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Security.Cryptography;

[ApiController]
[Route("api/auth")]
public class AuthController : ControllerBase
{
    private readonly AppDbContext _context;

    public AuthController(AppDbContext context)
    {
        _context = context;
    }

    [HttpPost("login")]
    public async Task<IActionResult> Login(LoginRequest request)
    {
        var usuario = await _context.Usuarios
            .FirstOrDefaultAsync(u =>
                u.UsuarioNombre == request.Usuario &&
                u.Password == request.Password &&
                u.Estado == true);

        if (usuario == null)
        {
            return Unauthorized(new
            {
                error = "Usuario o contraseña incorrectos"
            });
        }

        string tokenGenerado = Convert.ToHexString(RandomNumberGenerator.GetBytes(32));

        var token = new TokenUsuario
        {
            UsuarioId = usuario.Id,
            Token = tokenGenerado,
            FechaCreacion = DateTime.Now,
            FechaExpiracion = DateTime.Now.AddSeconds(5),
            Activo = true
        };
        _context.Tokens.Add(token);
        await _context.SaveChangesAsync();

        return Ok(new
        {
            mensaje = "Login correcto",
            usuario = new
            {
                usuario.Id,
                usuario.UsuarioNombre,
                usuario.NombreCompleto,
                usuario.Rol
            },
            token = tokenGenerado,
            expiracion = token.FechaExpiracion
        });
    }
}
