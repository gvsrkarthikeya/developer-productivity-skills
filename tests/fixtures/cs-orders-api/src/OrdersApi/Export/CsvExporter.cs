using System.Globalization;
using System.Reflection;
using OrdersApi.Orders;

namespace OrdersApi.Export;

public sealed class CsvExporter
{
    private readonly PropertyInfo[] _columns;

    public CsvExporter(IEnumerable<string> columns)
    {
        _columns = columns
            .Select(c => c.Trim())
            .Where(c => c.Length > 0)
            .Select(c => typeof(Order).GetProperty(c, BindingFlags.Public | BindingFlags.Instance)
                ?? throw new ArgumentException($"Unknown export column '{c}'.", nameof(columns)))
            .ToArray();
        if (_columns.Length == 0)
        {
            throw new ArgumentException("No export columns configured.", nameof(columns));
        }
    }

    public string Header => string.Join(',', _columns.Select(c => c.Name));

    public async Task WriteAsync(TextWriter writer, IEnumerable<Order> orders)
    {
        await writer.WriteLineAsync(Header);
        foreach (var order in orders)
        {
            var cells = _columns.Select(c => Format(c.GetValue(order)));
            await writer.WriteLineAsync(string.Join(',', cells));
        }
    }

    private static string Format(object? value)
    {
        var text = value switch
        {
            null => "",
            DateTimeOffset d => d.ToString("yyyy-MM-ddTHH:mm:ssZ", CultureInfo.InvariantCulture),
            IFormattable f => f.ToString(null, CultureInfo.InvariantCulture),
            _ => value.ToString() ?? "",
        };
        return text.Contains(',') || text.Contains('"')
            ? "\"" + text.Replace("\"", "\"\"") + "\""
            : text;
    }
}
