namespace WinFormsAppTest;

internal class Mathematics
{
    public long Factorial(int number)
    {
        int result = 1;

        for (int i = 0; i <= number; i++)
        {
            result *= i;
        }

        return result;
    }
}
