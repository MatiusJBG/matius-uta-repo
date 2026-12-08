namespace MyLogExample;

internal class Program
{
    static void Main(string[] args)
    {
        Console.WriteLine("Patron Singleton !");

        #region Ejemplo 1
        /*
        //MySingleton mySingleton = MySingleton.GetInstance();
        MySingleton instance1 = MySingleton.GetInstance();
        Console.WriteLine($"Instancia 1 Id: {instance1.Id }");

        MySingleton instance2 = MySingleton.GetInstance();
        Console.WriteLine($"Instancia 2 Id: {instance2.Id}");

        MySingleton instance3 = MySingleton.GetInstance();
        Console.WriteLine($"Instancia 3 Id: {instance3.Id}");

        MySingleton instance4 = MySingleton.GetInstance();
        Console.WriteLine($"Instancia 4 Id: {instance4.Id}");

        MySingleton instance5 = MySingleton.GetInstance();
        Console.WriteLine($"Instancia 5 Id: {instance5.Id}");

        MySingleton instance6 = MySingleton.GetInstance();
        Console.WriteLine($"Instancia 6 Id: {instance6.Id}");
        */
        #endregion

        #region Ejemplo 2
        
        Log log1 = Log.GetInstance();
        log1.SaveFile("Martes 19 de Mayo del 2026, 09h47");
        log1.SaveFile("Esto es una prueba del patron Singleton");

        Log log2 = Log.GetInstance();
        log2.SaveFile("Martes 19 de Mayo del 2026, 09h50");
        log2.SaveFile("Esto es una segunda prueba del patron Singleton");

        Log log3 = Log.GetInstance();
        log3.SaveFile("Martes 19 de Mayo del 2026, 09h51");
        log3.SaveFile("Esto es una tercera prueba del patron Singleton");

        Log log4 = Log.GetInstance();
        log4.SaveFile("Martes 19 de Mayo del 2026, 09h52");
        log4.SaveFile("Esto es una cuarta prueba del patron Singleton");

        Log log5 = Log.GetInstance();
        log5.SaveFile("Martes 19 de Mayo del 2026, 09h53");
        log5.SaveFile("Esto es una quinta prueba del patron Singleton");

        Log log6 = Log.GetInstance();
        log6.SaveFile("Martes 19 de Mayo del 2026, 09h54");
        log6.SaveFile("Esto es una sexta prueba del patron Singleton");

        #endregion
    }
}
