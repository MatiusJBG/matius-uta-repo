using System;
using System.Collections.Generic;
using System.Text;

namespace MyLogExample;

public class MySingleton
{
    private static MySingleton _instance;
    public Guid Id { get; private set; } // para que
    private MySingleton()
    {
        Id = Guid.NewGuid(); // para que
    }
    public static MySingleton GetInstance()
    {
        if (_instance == null)
        {
            _instance = new MySingleton();
        }

        return _instance;
    }
}
