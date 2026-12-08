using Matematicas;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace ClienteMatematicas
{
    internal class Program
    {
        static void Main(string[] args)
        {
            Factorial factorial = new Factorial();
            
            Console.WriteLine("Factorial de 0 es:" + factorial.CalcularFactorial(0));
            Console.WriteLine("Factorial de 1 es:" + factorial.CalcularFactorial(1));
            Console.WriteLine("Factorial de 5 es:" + factorial.CalcularFactorial(5));
            Console.WriteLine("Factorial de 6 es:" + factorial.CalcularFactorial(6));
            Console.WriteLine("Factorial de -6 es:" + factorial.CalcularFactorial(-6));

            Console.Read();
        }
    
    }
   


}
