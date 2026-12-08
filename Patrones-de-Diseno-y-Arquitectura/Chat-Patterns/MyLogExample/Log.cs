using System;
using System.Collections.Generic;
using System.Text;

namespace MyLogExample;

public class Log
{
    private static Log _instance;

    private string _nameFile = "log.txt";

    private Log()
    {
        // Private constructor to prevent instantiation
    }

    public static Log GetInstance()
    {
        if (_instance == null)
        {
            _instance = new Log();
        }
        return _instance;
    }
}
