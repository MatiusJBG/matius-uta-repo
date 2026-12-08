class LoginResponse {
  final String token;
  final String usuario;
  final String expiracion;

  LoginResponse({
    required this.token,
    required this.usuario,
    required this.expiracion,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    final usuarioJson = json["usuario"];
    final usuarioNombre = usuarioJson is Map
        ? (usuarioJson["usuarioNombre"] ??
                usuarioJson["UsuarioNombre"] ??
                "")
            .toString()
        : usuarioJson.toString();

    return LoginResponse(
      token: json["token"].toString(),
      usuario: usuarioNombre,
      expiracion: json["expiracion"].toString(),
    );
  }
}
