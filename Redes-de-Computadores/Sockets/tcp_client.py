from socket import *

serverName = 'localhost'  # o la IP del servidor
serverPort = 12000
clientSocket = socket(AF_INET, SOCK_STREAM)
clientSocket.connect((serverName, serverPort))

# Enviar frase al servidor
sentence = input('Ingresa una oración en minúsculas: ')
clientSocket.send(sentence.encode())

# Recibir frase modificada del servidor
modifiedSentence = clientSocket.recv(1024)
print('Desde el servidor:', modifiedSentence.decode())

# Enviar confirmación al servidor
confirmation = "Mensaje recibido correctamente"
clientSocket.send(confirmation.encode())

clientSocket.close()
