#if !SQL
using System.Text.Json.Serialization.Metadata;

namespace AndreasReitberger.Print3d.Core.SourceGenerator
{
    /// <summary>
    /// Reads and writes an interface type of the Core models as its model class (#284).
    /// System.Text.Json cannot create an interface, so without this converter a calculation
    /// could be serialized but not deserialized, and only the members of the interface were written.
    /// </summary>
    /// <typeparam name="TInterface">The interface used in the models, e.g. <see cref="IPrint3dInfo"/>.</typeparam>
    /// <typeparam name="TImplementation">The model class that implements it, e.g. <see cref="Print3dInfo"/>.</typeparam>
    public sealed class InterfaceJsonConverter<TInterface, TImplementation> : JsonConverter<TInterface>
        where TInterface : class
        where TImplementation : class, TInterface
    {
        static JsonTypeInfo<TImplementation> GetTypeInfo(JsonSerializerOptions options) =>
            (JsonTypeInfo<TImplementation>)options.GetTypeInfo(typeof(TImplementation));

        public override TInterface? Read(ref Utf8JsonReader reader, Type typeToConvert, JsonSerializerOptions options) =>
            JsonSerializer.Deserialize(ref reader, GetTypeInfo(options));

        public override void Write(Utf8JsonWriter writer, TInterface value, JsonSerializerOptions options)
        {
            if (value is TImplementation implementation)
                JsonSerializer.Serialize(writer, implementation, GetTypeInfo(options));
            else
                // Another implementation of the interface: write it with its own contract, if known
                JsonSerializer.Serialize(writer, value, options.GetTypeInfo(value.GetType()));
        }
    }
}
#endif
