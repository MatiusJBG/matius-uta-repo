namespace MyLogExample;

internal class Program
{
    static void Main(string[] args)
    {
        Console.WriteLine("Hello, World!");

        //MySingleton mySingleton = MySingleton.GetInstance();
        MySingleton instance1 = MySingleton.GetInstance();
        Console.WriteLine($"Instancia 1 Id: {instance1.Id}");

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
    }
}