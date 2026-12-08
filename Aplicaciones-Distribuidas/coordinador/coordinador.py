import requests
from concurrent.futures import ThreadPoolExecutor

NODOS = [
    "http://10.79.27.255:5000"
    # "http://10.85.8.202:5000" #angox
]

TOTAL = 1000

def crear_tareas():
    if not NODOS:
        raise ValueError("La lista de NODOS no puede estar vacía.")
    
    cantidad = len(NODOS)
    tamano = TOTAL // cantidad
    
    tareas = []
    inicio = 1
    for i in range(cantidad):
        fin = inicio + tamano - 1 if i < cantidad - 1 else TOTAL
        tareas.append({
            "tarea": f"TAREA-{i+1}",
            "inicio": inicio,
            "fin": fin
        })
        inicio = fin + 1
    return tareas

def procesar(tarea, nodo):
    # Prioriza el nodo asignado y luego los demás como respaldo
    nodos_intento = [nodo] + [n for n in NODOS if n != nodo]
    
    for actual in nodos_intento:
        try:
            print(f"Enviando {tarea['tarea']} -> {actual}")
            respuesta = requests.post(
                f"{actual}/procesar",
                json=tarea,
                timeout=20
            )
            
            if respuesta.status_code == 200:
                return respuesta.json()
            
            print(f"{actual} respondió con estado HTTP {respuesta.status_code}")
            
        except requests.RequestException as e:
            print(f"{actual} NO RESPONDE ({e.__class__.__name__})")
        
        print(f"Reasignando {tarea['tarea']} a otro nodo...")
    
    print(f"ERROR: No se pudo procesar {tarea['tarea']} en ningún nodo.")
    return None

def main():
    tareas = crear_tareas()
    for tarea in tareas:
        print(tarea["tarea"], tarea["inicio"], tarea["fin"])
        
    print("\nProcesando tareas...\n")
    
    with ThreadPoolExecutor(max_workers=len(NODOS)) as executor:
        futuros = [
            executor.submit(procesar, tarea, nodo)
            for tarea, nodo in zip(tareas, NODOS)
        ]
        
        resultados = []
        for futuro in futuros:
            res = futuro.result()
            if res is not None:
                resultados.append(res)

    if len(resultados) < len(tareas):
        print(f"\nAdvertencia: Solo se completaron {len(resultados)}/{len(tareas)} tareas.")

    total = sum(r.get("cantidad", 0) for r in resultados)
    print("\nResultado Final")
    print(f"Total: {total}")

if __name__ == "__main__":
    main()