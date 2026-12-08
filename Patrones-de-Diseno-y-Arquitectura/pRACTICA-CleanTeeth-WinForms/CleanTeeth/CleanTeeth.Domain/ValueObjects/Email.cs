namespace CleanTeeth.Domain.ValueObjects;

    public record Email
    {
    public string Value { get; private set; } = null!;
    public Email(string email)
    {
        if (string.IsNullOrWhiteSpace(Value))
        {
            if (!email.Contains("@"))
            {
                return;
            }
            throw new ArgumentException($"El {nameof(Value)} del correo electrónico debe ser un correo electrónico válido");
        }
        else
        {
            throw new ArgumentException($"El {nameof(Value)} del correo electrónico es obligatorio");
        }
    }
}
