import socket

HOST = '10.85.3.166'  
PORT = 5001
MENSAJE = 'Hola desde el cliente'

cliente = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
try:
	cliente.settimeout(5)
	cliente.connect((HOST, PORT))
except (ConnectionRefusedError, TimeoutError):
	print(f"No se pudo conectar a {HOST}:{PORT}. Verifica que el servidor este iniciado.")
	cliente.close()
	raise SystemExit(1)

print(f"Conectado a {HOST}:{PORT}")
cliente.sendall(MENSAJE.encode())
print("Mensaje enviado:", MENSAJE)

respuesta = cliente.recv(1024)
print("Matius JBG:", respuesta.decode())

cliente.close()
