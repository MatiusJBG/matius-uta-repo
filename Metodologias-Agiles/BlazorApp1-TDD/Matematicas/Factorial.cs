using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace Matematicas
{
    public class Factorial
    {
        public double CalcularFactorial(int numero)
        {
            if (numero < 0)
            {
                return double.NaN;
            }


            int resultado = 1;
            if (numero == 0 || numero == 1)
                return 1;

            for (int i=1; i<=numero; i++)
            {
                resultado = resultado * i;
            }
            return resultado;
        }
    }
}
