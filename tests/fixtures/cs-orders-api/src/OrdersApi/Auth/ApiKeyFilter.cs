using System.Security.Cryptography;
using System.Text;

namespace OrdersApi.Auth;

public sealed class ApiKeyFilter : IEndpointFilter
{
    public const string HeaderName = "X-Api-Key";

    private readonly byte[] _expected;

    public ApiKeyFilter(IConfiguration configuration)
    {
        _expected = Encoding.UTF8.GetBytes(configuration["Auth:ApiKey"] ?? "");
    }

    public ValueTask<object?> InvokeAsync(EndpointFilterInvocationContext context, EndpointFilterDelegate next)
    {
        var supplied = context.HttpContext.Request.Headers[HeaderName].ToString();
        var ok = _expected.Length > 0
            && CryptographicOperations.FixedTimeEquals(Encoding.UTF8.GetBytes(supplied), _expected);
        return ok
            ? next(context)
            : ValueTask.FromResult<object?>(Results.Problem(
                statusCode: StatusCodes.Status401Unauthorized,
                title: "Missing or invalid API key."));
    }
}
