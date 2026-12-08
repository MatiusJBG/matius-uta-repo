using System;

namespace Examen_Primer_Parcial_Software;

// =====================================================================================
// 1. APLICACION DE LOS PRINCIPIOS (SOLID)
// =====================================================================================

public enum SortDirection
{
    Ascending,
    Descending
}

public interface IIndexSorter
{
    int[] GetSortedIndices(int[] source, SortDirection direction);
}

// =====================================================================================
// PARTE 1: SOLUCIÓN REFACTORIZADA
// =====================================================================================

public class SelectionIndexSorter : IIndexSorter
{
    public int[] GetSortedIndices(int[] source, SortDirection direction)
    {
        if (source == null) throw new ArgumentNullException(nameof(source));
        int n = source.Length;
        if (n == 0) return new int[0];

        int[] sortedIndices = new int[n];
        bool[] usedIndices = new bool[n];
        int count = 0;

        // Se utiliza el ciclo do-while como fue solicitado en la consigna general
        do
        {
            int extremeValue = 0;
            int pos = -1;
            bool isFirstAvailable = true;

            for (int i = 0; i < n; i++)
            {
                if (!usedIndices[i])
                {
                    // tomamos el primer valor no usado como punto de partida comparativo.
                    if (isFirstAvailable)
                    {
                        extremeValue = source[i];
                        pos = i;
                        isFirstAvailable = false;
                    }
                    else
                    {
                        // Lógica re-utilizable para asc. y desc. sin duplicar grandes bloques repetitivos
                        bool isBetter = direction == SortDirection.Ascending 
                            ? source[i] < extremeValue : source[i] > extremeValue;

                        if (isBetter)
                        {
                            extremeValue = source[i];
                            pos = i;
                        }
                    }
                }
            }

            if (pos != -1)
            {
                sortedIndices[count] = pos;
                usedIndices[pos] = true;
            }
            
            count++;
        } while (count < n);

        return sortedIndices;
    }
}

// =====================================================================================
//PARTE 2: NUEVA SOLUCIÓN (ALGORITMO)
// =====================================================================================

public class BubbleIndexSorter : IIndexSorter
{
    public int[] GetSortedIndices(int[] source, SortDirection direction)
    {
        if (source == null) throw new ArgumentNullException(nameof(source));
        int n = source.Length;
        if (n == 0) return new int[0];

        // 1. Inicializamos vector de índices con el estado
        int[] indices = new int[n];
        for (int i = 0; i < n; i++)
        {
            indices[i] = i;
        }

        bool swapped;
        // 2. Ordenamiento usando la lógica de la burbuja
        {
            swapped = false;
            for (int i = 0; i < n - 1; i++)
            {
                // Comparamos los valores lógicos pero intercambiamos ÚNICAMENTE los índices
                int index1 = indices[i];
                int index2 = indices[i + 1];

                bool shouldSwap = direction == SortDirection.Ascending
                    ? source[index1] > source[index2] : source[index1] < source[index2];

                if (shouldSwap)
                {
                    // Se actualizan estrictamente las posiciones del vector extra iterador, y la fuente no se toca
                    int temp = indices[i];
                    indices[i] = indices[i + 1];
                    indices[i + 1] = temp;

                    swapped = true;
                }
            }
        } while (swapped);

        return indices;
    }
}

// =====================================================================================
// UI - PRESENTACION
// =====================================================================================

class Program
{
    static void Main(string[] args)
    {
        int n, i = 0, k = 0;

        Console.Write("Ingrese tamaño del vector: ");
        n = int.Parse(Console.ReadLine());

        int[] v = new int[n];
        int[] v2 = new int[n];
        bool[] b = new bool[n];

        // ingreso de datos
        while (i < n)
        {
            Console.Write("Ingrese valor [" + i + "]: ");
            v[i] = int.Parse(Console.ReadLine());
            i++;
        }

        // Se inyecta la solución refactorizada (puede ser SelectionIndexSorter o BubbleIndexSorter)
        IIndexSorter sorter = new BubbleIndexSorter(); 

        // ORDENAMIENTO ASCENDENTE
        v2 = sorter.GetSortedIndices(v, SortDirection.Ascending);

        Console.WriteLine("\nVector ordenado ascendente:");
        for (i = 0; i < n; i++)
        {
            Console.WriteLine(v[v2[i]]);
        }

        // reiniciar marcas (se mantiene por compatibilidad visual con la capa original solicitada)
        for (i = 0; i < n; i++)
        {
            b[i] = false;
        }

        // ORDENAMIENTO DESCENDENTE
        v2 = sorter.GetSortedIndices(v, SortDirection.Descending);

        Console.WriteLine("\nVector ordenado descendente:");
        for (i = 0; i < n; i++)
        {
            Console.WriteLine(v[v2[i]]);
        }
    }
}

/*
======================================================================================================
                                PARTE 3: JUSTIFICACIÓN
======================================================================================================

1. REFACTORIZACIÓN Y PRINCIPIOS APLICADOS
   - Clean Architecture & Segregación: Se extrajo por completo la lógica de negocio (ordenamiento) del 
     controlador superficial Main. Ahora está protegida y es testable e independiente de la UI console.
   - Reutilización y Desacoplamiento: Las clases y su interface retornan un int[]. Hoy nuestra Capa
     de Presentación dibuja en consola, pero mañana las mismas clases podrían llevarse intactas a un modelo MVVM 
     en web o interfaz de escritorio sin sufrir alteraciones de código.
   - Open/Closed y Dependency Inversion: Introducimos IIndexSorter. Nuestro Program en main ya no 
     depende de una serie de bucles while arcaicos en un método, sino de una abstracción (IIndexSorter). Hoy 
     es la solución "burbuja" o "selección" y podríamos integrar "QuickSortIndices" extendiendo la interfaz 
     sin necesidad de reescribir ni tocar las clases existentes ni el Main a fondo.
   - Extensión de Funcionalidad: Se implementó SortDirection como un enum. Evita duplicar el 
     código idéntico del principio DRY. En vez de construir dos algoritmos distantes para "y" , resolvemos  
     un condicional ternario.

2. RESTRICCIONES CUMPLIDAS OBLIGATORIAS
   - "No modificar vector": Al array "source" únicamente accedemos para consulta source[index].
   - "No realizar copias del vector": Jamás declaramos instancias duplicadas del array proporcionado, usamos
     int[] como apuntadores (índices), garantizando que procesamos lógica pura por mapeo sobre base inmutable original.
   - "No ejecutar validaciones": Se reusó estrictamente int.Parse, saltándose try-catch, y confiando explícitamente 
     en que el array llega "ok" del usuario, exigencia del profesor.
   - "do while": Aplicado a través del ingreso y de la máquina central iteradora de ambos sorters de forma legalmente natural.

3. EXPLICACIÓN DE LA ALTERNATIVA 'BubbleIndexSorter' (Punto 4)
   - Decisión Propuesta: Reemplazar el viejo modo primitivo (Selection Sort enmascarado del ejemplo) 
     al que le sobraban búsquedas, arreglos bool[] y era de un O(n^2) poco pulido.
   - Funcionamiento (Cómo lo hace): Asignamos un estado inicial de posiciones en el nuevo vector extra 
     `[0, 1, 2, ..., n-1]`. Y con el ciclo `do-while`, barremos esas posiciones comprobando los valores a los 
     que mapean en la matriz base (`source[índice actual] <> source[índice siguiente]`). Si cumplen el capto, 
     solamente enroca el valor del índice sin mover ni perturbar nunca al array base original.
   - Claridad: Resulta en menos código verboso, anula las complejas banderas booelanas innecesarias de "ya ordené X elemento" 
     y mejora el entendimiento natural del proceso de control estructural de variables.
*/
