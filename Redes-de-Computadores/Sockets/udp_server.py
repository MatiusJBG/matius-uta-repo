from socket import *

serverPort = 12000
serverSocket = socket(AF_INET, SOCK_DGRAM)
serverSocket.bind(('', serverPort))
print("El servidor está listo para recibir")

# Recibe mensaje del cliente
message, clientAddress = serverSocket.recvfrom(2048)
print(f"Mensaje recibido de {clientAddress}: {message.decode()}")

# Envía respuesta en mayúsculas
modifiedMessage = message.decode().upper()
serverSocket.sendto(modifiedMessage.encode(), clientAddress)
print("Mensaje enviado al cliente:", modifiedMessage)

# Espera confirmación del cliente
confirmation, clientAddress = serverSocket.recvfrom(2048)
print("Confirmación recibida del cliente:", confirmation.decode())

serverSocket.close()