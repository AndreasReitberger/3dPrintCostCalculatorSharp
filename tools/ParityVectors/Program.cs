using System.Globalization;
using System.Text.Json;
using System.Text.Json.Nodes;
using AndreasReitberger.Print3d.Core;
using AndreasReitberger.Print3d.Core.Enums;
using AndreasReitberger.Print3d.Core.Interfaces;

// Reads the scenarios of dart/packages/print3d_core/test/parity/scenarios.json,
// calculates them with the C# library and writes the expected results.
// The JSON format is the one of the Dart models (camelCase keys, Dart enum names).
// With a third path it also writes a Customer3d as the C# library serializes it,
// to check that print3d_core reads C# customer JSON.
if (args.Length is not (2 or 3))
{
    Console.Error.WriteLine("Usage: ParityVectors <scenarios.json> <expected.json> [customer_csharp.json]");
    return 2;
}
CultureInfo.DefaultThreadCurrentCulture = CultureInfo.InvariantCulture;
CultureInfo.CurrentCulture = CultureInfo.InvariantCulture;

JsonArray scenarios = JsonNode.Parse(File.ReadAllText(args[0]))!["scenarios"]!.AsArray();
JsonArray results = [];
foreach (JsonNode? scenario in scenarios)
{
    string name = scenario!["name"]!.GetValue<string>();
    JsonObject entry = new() { ["name"] = name };
    try
    {
        Calculation3dEnhanced calc = Map.Calculation(scenario["calculation"]!.AsObject());
        calc.CalculateCosts();
        entry["result"] = new JsonObject
        {
            ["printTimes"] = Map.Attributes(calc.PrintTimes),
            ["materialUsages"] = Map.Attributes(calc.MaterialUsages),
            ["overallMaterialCosts"] = Map.Attributes(calc.OverallMaterialCosts),
            ["overallPrinterCosts"] = Map.Attributes(calc.OverallPrinterCosts),
            ["costs"] = Map.Attributes(calc.Costs),
            ["totalCosts"] = calc.TotalCosts,
            ["totalPrintTime"] = calc.GetTotalPrintTime(),
            ["totalMaterialUsed"] = calc.GetTotalMaterialUsed(),
            ["totalVolume"] = calc.GetTotalVolume(),
            ["totalQuantity"] = calc.GetTotalQuantity(),
            ["machineHourRates"] = Map.MachineHourRates(calc),
        };
    }
    catch (ArgumentOutOfRangeException)
    {
        entry["error"] = "MaterialShareException";
    }
    results.Add(entry);
}
JsonObject output = new()
{
    ["generator"] = "tools/ParityVectors (C# 3dPrintCalculatorLibrary.Core)",
    ["results"] = results,
};
File.WriteAllText(args[1], output.ToJsonString(new JsonSerializerOptions { WriteIndented = true }) + "\n");
Console.WriteLine($"Wrote {results.Count} results to {args[1]}");
if (args.Length == 3)
{
    File.WriteAllText(args[2], Samples.Customer().ToString().ReplaceLineEndings("\n") + "\n");
    Console.WriteLine($"Wrote the customer sample to {args[2]}");
}
return 0;

static class Samples
{
    /// A customer with every property set, serialized by the Core library itself.
    public static Customer3d Customer() => new()
    {
        Id = Guid.Parse("00000000-0000-4000-8000-0000000000c1"),
        CustomerId = "K-1001",
        IsCompany = true,
        Salutation = "Firma",
        Name = "Muster GmbH",
        LastName = "",
        VAT = "DE123456789",
        Handler = "lexware:4711",
        ContactPerson = new ContactPerson
        {
            Id = Guid.Parse("00000000-0000-4000-8000-0000000000c2"),
            Salutation = "Frau",
            FirstName = "Erika",
            LastName = "Mustermann",
            Email = "erika@example.com",
            PhoneNumber = "+49 30 123456",
            ShowOnDocuments = false,
        },
        Addresses =
        [
            new Address
            {
                Id = Guid.Parse("00000000-0000-4000-8000-0000000000c3"),
                Street = "Hauptstraße 1",
                Supplement = "Gebäude B",
                Zip = "10115",
                City = "Berlin",
                CountryCode = "DE",
            },
            new Address
            {
                Id = Guid.Parse("00000000-0000-4000-8000-0000000000c4"),
                Street = "Bahnhofstrasse 5",
                Zip = "8001",
                City = "Zürich",
                CountryCode = "CH",
            },
        ],
        EmailAddresses =
        [
            new Email { Id = Guid.Parse("00000000-0000-4000-8000-0000000000c5"), EmailAddress = "info@example.com" },
        ],
        PhoneNumbers =
        [
            new PhoneNumber { Id = Guid.Parse("00000000-0000-4000-8000-0000000000c6"), Phone = "+49 30 654321" },
        ],
    };
}

static class Map
{
    // Dart enum names that do not map to the C# member by a case-insensitive match.
    static readonly Dictionary<string, string> Renamed = new()
    {
        ["defaultItem"] = "Default",
        ["beforeApplyingMargin"] = "BeforeApplingMargin",
        ["afterApplyingMargin"] = "AfterApplingMargin",
        ["milliliters"] = "Mililiters",
    };

    static T E<T>(JsonObject o, string key, T fallback) where T : struct, Enum
    {
        if (o[key] is not JsonNode n) return fallback;
        string name = n.GetValue<string>();
        return Enum.Parse<T>(Renamed.TryGetValue(name, out string? r) ? r : name, ignoreCase: true);
    }
    static double D(JsonObject o, string key, double fallback = 0) => o[key] is JsonNode n ? n.GetValue<double>() : fallback;
    static int I(JsonObject o, string key, int fallback = 0) => o[key] is JsonNode n ? (int)n.GetValue<double>() : fallback;
    static bool B(JsonObject o, string key, bool fallback = false) => o[key] is JsonNode n ? n.GetValue<bool>() : fallback;
    static string S(JsonObject o, string key) => o[key] is JsonNode n ? n.GetValue<string>() : string.Empty;
    static Guid G(JsonObject o, string key) => o[key] is JsonNode n ? Guid.Parse(n.GetValue<string>()) : Guid.NewGuid();
    static JsonObject? O(JsonObject o, string key) => o[key] as JsonObject;
    static IEnumerable<JsonObject> L(JsonObject o, string key) =>
        o[key] is JsonArray a ? a.Select(x => x!.AsObject()) : [];

    public static Calculation3dEnhanced Calculation(JsonObject o)
    {
        Calculation3dEnhanced c = new()
        {
            Id = G(o, "id"),
            Name = S(o, "name"),
            PowerLevel = D(o, "powerLevel"),
            FailRate = D(o, "failRate"),
            EnergyCostsPerkWh = D(o, "energyCostsPerkWh"),
            ApplyEnergyCost = B(o, "applyEnergyCost"),
            ApplyEnhancedMarginSettings = B(o, "applyEnhancedMarginSettings"),
            ExcludePrinterCostsFromMarginCalculation = B(o, "excludePrinterCostsFromMarginCalculation"),
            ExcludeMaterialCostsFromMarginCalculation = B(o, "excludeMaterialCostsFromMarginCalculation"),
            ExcludeWorkstepsFromMarginCalculation = B(o, "excludeWorkstepsFromMarginCalculation"),
            ApplyMarginToProjectCosts = B(o, "applyMarginToProjectCosts"),
            ApplyProcedureSpecificAdditions = B(o, "applyProcedureSpecificAdditions"),
            Procedure = E(o, "procedure", Material3dFamily.Misc),
        };
        c.Rates = [.. L(o, "rates").Select(Rate)];
        c.PrintInfos = [.. L(o, "printInfos").Select(PrintInfo)];
        c.WorkstepUsages = [.. L(o, "workstepUsages").Select(WorkstepUsage)];
        c.AdditionalItems = [.. L(o, "additionalItems").Select(ItemUsage)];
        c.CustomAdditions = [.. L(o, "customAdditions").Select(x => (ICustomAddition)new CustomAddition
        {
            Id = G(x, "id"),
            Name = S(x, "name"),
            Percentage = D(x, "percentage", 1),
            Order = I(x, "order"),
            CalculationType = E(x, "calculationType", CustomAdditionCalculationType.BeforeApplingMargin),
        })];
        c.ProcedureAttributes = [.. L(o, "procedureAttributes").Select(x => (ICalculationProcedureAttribute)new CalculationProcedureAttribute
        {
            Family = E(x, "family", Material3dFamily.Filament),
            Attribute = E(x, "attribute", ProcedureAttribute.Custom),
            Level = E(x, "level", CalculationLevel.Printer),
            PerPiece = B(x, "perPiece"),
            PerFile = B(x, "perFile"),
            Parameters = [.. L(x, "parameters").Select(p => (ICalculationProcedureParameter)new CalculationProcedureParameter
            {
                Type = E(p, "type", ProcedureParameter.Custom),
                Value = D(p, "value"),
            })],
        })];
        c.ProcedureAdditions = [.. L(o, "procedureAdditions").Select(x => (IProcedureAddition)new ProcedureAddition
        {
            Id = G(x, "id"),
            Name = S(x, "name"),
            Enabled = B(x, "enabled", true),
            TargetFamily = E(x, "targetFamily", Material3dFamily.Filament),
            Target = E(x, "target", ProcedureAdditionTarget.General),
            Parameters = [.. L(x, "parameters").Select(p => (IProcedureCalculationParameter)new ProcedureCalculationParameter
            {
                Name = S(p, "name"),
                Type = E(p, "type", ProcedureCalculationType.ReplacementCosts),
                QuantityInPackage = D(p, "quantityInPackage", 1),
                AmountTakenForCalculation = D(p, "amountTakenForCalculation", 1),
                WearFactor = D(p, "wearFactor"),
                Price = D(p, "price"),
            })],
        })];
        return c;
    }

    static ICalculationAttribute Rate(JsonObject x) => new CalculationAttribute
    {
        Attribute = S(x, "attribute"),
        Type = E(x, "type", CalculationAttributeType.All),
        Item = E(x, "item", CalculationAttributeItem.Default),
        Target = E(x, "target", CalculationAttributeTarget.PrintTime),
        Value = D(x, "value"),
        IsPercentageValue = B(x, "isPercentageValue"),
        ApplyPerFile = B(x, "applyPerFile"),
        SkipForCalculation = B(x, "skipForCalculation"),
        SkipForMargin = B(x, "skipForMargin"),
    };

    static IManufacturer? Manufacturer(JsonObject? x) => x is null ? null : new Manufacturer { Id = G(x, "id"), Name = S(x, "name") };

    static IFile3d File(JsonObject x)
    {
        File3d f = new()
        {
            Id = G(x, "id"),
            Name = S(x, "name"),
            FileName = S(x, "fileName"),
            Volume = D(x, "volume"),
            PrintTime = D(x, "printTime"),
        };
        if (O(x, "weight") is JsonObject w)
            f.Weight = new File3dWeight(D(w, "weight"), E(w, "unit", Unit.Gram));
        return f;
    }

    static IMaterial3d Material(JsonObject x) => new Material3d
    {
        Id = G(x, "id"),
        Name = S(x, "name"),
        Unit = E(x, "unit", Unit.Kilogram),
        PackageSize = D(x, "packageSize", 1),
        Density = D(x, "density", 1),
        FactorLToKg = D(x, "factorLToKg", 1),
        MaterialFamily = E(x, "materialFamily", Material3dFamily.Filament),
        UnitPrice = D(x, "unitPrice"),
        Manufacturer = Manufacturer(O(x, "manufacturer")),
        ProcedureAttributes = [.. L(x, "procedureAttributes").Select(a => (IMaterial3dProcedureAttribute)new Material3dProcedureAttribute
        {
            Family = E(a, "family", Material3dFamily.Filament),
            Attribute = E(a, "attribute", ProcedureAttribute.Custom),
            Value = D(a, "value"),
        })],
    };

    static IHourlyMachineRate Rate(JsonObject x, bool _) => new HourlyMachineRate
    {
        Id = G(x, "id"),
        Name = S(x, "name"),
        PerYear = B(x, "perYear", true),
        MachineHours = D(x, "machineHours"),
        ReplacementCosts = D(x, "replacementCosts"),
        UsefulLifeYears = I(x, "usefulLifeYears", 4),
        InterestRate = D(x, "interestRate", 3),
        MaintenanceCosts = D(x, "maintenanceCosts"),
        LocationCosts = D(x, "locationCosts"),
        EnergyCosts = D(x, "energyCosts"),
        AdditionalCosts = D(x, "additionalCosts"),
        MaintenanceCostsVariable = D(x, "maintenanceCostsVariable"),
        EnergyCostsVariable = D(x, "energyCostsVariable"),
        AdditionalCostsVariable = D(x, "additionalCostsVariable"),
        FixMachineHourRate = D(x, "fixMachineHourRate", -1),
    };

    static IPrinter3d Printer(JsonObject x) => new Printer3d
    {
        Id = G(x, "id"),
        Model = S(x, "model"),
        Type = E(x, "type", Printer3dType.FDM),
        Manufacturer = Manufacturer(O(x, "manufacturer")),
        MaterialType = E(x, "materialType", Material3dFamily.Filament),
        PowerConsumption = D(x, "powerConsumption"),
        Width = D(x, "width", 1),
        Depth = D(x, "depth", 1),
        Height = D(x, "height", 1),
        HourlyMachineRate = O(x, "hourlyMachineRate") is JsonObject r ? Rate(r, true) : null,
    };

    static IItem3dUsage ItemUsage(JsonObject x)
    {
        Item3dUsage u = new()
        {
            Id = G(x, "id"),
            Quantity = D(x, "quantity"),
        };
        if (O(x, "item") is JsonObject i)
            u.Item = new Item3d
            {
                Id = G(i, "id"),
                Name = S(i, "name"),
                PackageSize = D(i, "packageSize", 1),
                PackagePrice = D(i, "packagePrice"),
            };
        if (O(x, "file") is JsonObject f)
            u.File = File(f);
        if (x["linkedToFile"] is JsonNode)
            u.LinkedToFile = B(x, "linkedToFile");
        return u;
    }

    static IWorkstepUsage WorkstepUsage(JsonObject x)
    {
        WorkstepUsage u = new() { Id = G(x, "id") };
        if (O(x, "workstep") is JsonObject w)
            u.Workstep = new Workstep
            {
                Id = G(w, "id"),
                Name = S(w, "name"),
                Price = D(w, "price"),
                CalculationType = E(w, "calculationType", CalculationType.PerHour),
                Type = E(w, "type", WorkstepType.Pre),
            };
        if (O(x, "usageParameter") is JsonObject p)
            u.UsageParameter = new WorkstepUsageParameter
            {
                ParameterType = E(p, "parameterType", WorkstepUsageParameterType.Quantity),
                Value = D(p, "value"),
            };
        return u;
    }

    static IPrint3dInfo PrintInfo(JsonObject x)
    {
        Print3dInfo info = new()
        {
            Id = G(x, "id"),
            Name = S(x, "name"),
            Printer = O(x, "printer") is JsonObject p ? Printer(p) : null,
            Items = [.. L(x, "items").Select(ItemUsage)],
            Materials = [.. L(x, "materials").Select(m => (IMaterial3dUsage)new Material3dUsage
            {
                Id = G(m, "id"),
                Material = O(m, "material") is JsonObject mat ? Material(mat) : null,
                PercentageValue = D(m, "percentageValue", 1),
            })],
        };
        if (O(x, "fileUsage") is JsonObject fu)
            info.FileUsage = new File3dUsage
            {
                Id = G(fu, "id"),
                File = O(fu, "file") is JsonObject f ? File(f) : null,
                Quantity = I(fu, "quantity", 1),
                MultiplyPrintTimeWithQuantity = B(fu, "multiplyPrintTimeWithQuantity", true),
                PrintTimeQuantityFactor = D(fu, "printTimeQuantityFactor", 1),
            };
        return info;
    }


    public static JsonArray Attributes(IEnumerable<ICalculationAttribute> list) =>
        [.. list.Select(a => (JsonNode)new JsonObject
        {
            ["attribute"] = a.Attribute,
            ["type"] = (int)a.Type,
            ["item"] = (int)a.Item,
            ["target"] = (int)a.Target,
            ["value"] = a.Value,
            ["fileId"] = a.FileId.ToString(),
            ["fileName"] = a.FileName,
            ["linkedId"] = a.LinkedId.ToString(),
        })];

    public static JsonObject MachineHourRates(Calculation3dEnhanced c)
    {
        JsonObject o = [];
        foreach (IPrint3dInfo info in c.PrintInfos)
        {
            if (info.Printer?.HourlyMachineRate is IHourlyMachineRate r && !o.ContainsKey(info.Printer.Id.ToString()))
                o[info.Printer.Id.ToString()] = new JsonObject
                {
                    ["machineHourRate"] = r.CalcMachineHourRate,
                    ["totalCosts"] = r.TotalCosts,
                    ["printerName"] = info.Printer.Name,
                    ["printerVolume"] = info.Printer.Volume,
                };
        }
        return o;
    }
}
