using AndreasReitberger.Print3d.Core.Enums;
using AndreasReitberger.Print3d.Core.Utilities;
using CommunityToolkit.Mvvm.ComponentModel;
using NUnit.Framework;
using System.Reflection;
using System.Text.Json;
using System.Text.Json.Serialization;
// This file is compiled twice: here for the Core library and in
// `3dPrintCalculatorLibrary.SQLite.NUnitTest` for the SQLite library.
#if SQL
using AndreasReitberger.Print3d.SQLite;
#else
using AndreasReitberger.Print3d.Core;
#endif

namespace AndreasReitberger.NUnitTest.Shared
{
    /// <summary>
    /// What all model classes have in common, found by reflection, so new models are tested as well.
    /// </summary>
    public class SharedModelTests
    {
        const double Tolerance = 1e-9;

        internal static readonly Type[] Models = [.. typeof(Calculation3dEnhanced).Assembly.GetTypes()
            .Where(type => type is { IsClass: true, IsPublic: true, IsAbstract: false }
                && type.Namespace == typeof(Calculation3dEnhanced).Namespace
                && typeof(ObservableObject).IsAssignableFrom(type)
                // A line of a G-code file, which is not stored
                && type != typeof(GcodeCommand)
                && type.GetProperty("Id", BindingFlags.Public | BindingFlags.Instance | BindingFlags.DeclaredOnly)?.PropertyType == typeof(Guid)
                && type.GetConstructor(Type.EmptyTypes) is not null)
            .OrderBy(type => type.Name)];

        /// <summary>Models that are equal if they have the same id. The others are compared by reference.</summary>
        static IEnumerable<Type> ComparedModels => Models.Where(type => type.GetMethod(nameof(Equals), [typeof(object)])!.DeclaringType != typeof(object));

        static IEnumerable<Type> CloneableModels => Models.Where(type => type.GetMethod("Clone", Type.EmptyTypes) is not null);

        static JsonSerializerOptions Options => ((JsonSerializerContext)typeof(Calculation3dEnhanced).Assembly.GetTypes()
            .Single(type => type.Name == "SourceGenerationContext")
            .GetProperty("Default", BindingFlags.Public | BindingFlags.Static)!.GetValue(null)!).Options;

        internal static object New(Type type) => Activator.CreateInstance(type)!;

        /// <summary>The plain values of a model (no references to other models).</summary>
        internal static PropertyInfo[] Values(Type type) => [.. type.GetProperties(BindingFlags.Public | BindingFlags.Instance)
            // `Calculation3dEnhanced` hides some properties of its base class
            .GroupBy(property => property.Name).Select(group => group.First(property => property.DeclaringType == type || group.Count() == 1))
            .Where(property => property.CanWrite && Value(property.PropertyType, 1) is not null
                // Only tells that the weight in gram has to be calculated
                && property.Name != nameof(File3dWeight.RecalculateWeightInGramm))];

        internal static object? Value(Type type, int seed) =>
            type == typeof(string) ? $"Text ä€\"' {seed}" :
            type == typeof(double) ? seed + 0.25 :
            type == typeof(int) ? seed :
            type == typeof(bool) ? true :
            type == typeof(Guid) ? new Guid(seed, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10) :
            type == typeof(DateTimeOffset) ? new DateTimeOffset(2026, 12, 1, 10, 30, seed % 60, TimeSpan.FromHours(1)) :
            type == typeof(byte[]) ? new byte[] { 1, 2, (byte)seed } :
            type.IsEnum ? Enum.GetValues(type).GetValue(1) :
            null;

        /// <summary>Sets all plain values. Some setters change other values, so they are set twice.</summary>
        internal static object Fill(object model)
        {
            for (int round = 0; round < 2; round++)
            {
                int seed = 1;
                foreach (PropertyInfo property in Values(model.GetType()))
                    property.SetValue(model, Value(property.PropertyType, seed++));
            }
            // The path sets the name of the file
            if (model is File3d file) file.FilePath = $"{file.FilePath}.gcode";
            return model;
        }

        [Test]
        public void ModelsAreFound() => Assert.That(Models, Has.Length.GreaterThan(35));

        [TestCaseSource(nameof(Models))]
        public void NewModelHasItsOwnId(Type type)
        {
            PropertyInfo id = type.GetProperty("Id", BindingFlags.Public | BindingFlags.Instance | BindingFlags.DeclaredOnly)!;
            Guid first = (Guid)id.GetValue(New(type))!;
            Assert.That(first, Is.Not.EqualTo(Guid.Empty));
            Assert.That(first, Is.Not.EqualTo(id.GetValue(New(type))));
        }

        [TestCaseSource(nameof(Models))]
        public void SettersNotify(Type type)
        {
            foreach (PropertyInfo property in Values(type))
            {
                ObservableObject model = (ObservableObject)New(type);
                object? value = Value(property.PropertyType, 5);
                if (property.PropertyType == typeof(bool)) value = !(bool)property.GetValue(model)!;
                if (property.PropertyType.IsEnum && Equals(value, property.GetValue(model))) value = Enum.GetValues(property.PropertyType).GetValue(0);
                List<string?> changed = [];
                model.PropertyChanged += (_, e) => changed.Add(e.PropertyName);
                property.SetValue(model, value);
                Assert.That(property.GetValue(model), Is.EqualTo(value), property.Name);
                Assert.That(changed, Does.Contain(property.Name));
            }
        }

        [TestCaseSource(nameof(Models))]
        public void ToStringIsJson(Type type)
        {
            object model = Fill(New(type));
            foreach (string? json in new[] { New(type).ToString(), model.ToString() })
                Assert.That(() => JsonDocument.Parse(json!), Throws.Nothing);
        }

        [TestCaseSource(nameof(Models))]
        public void JsonKeepsAllValues(Type type)
        {
            object model = Fill(New(type));
            object copy = JsonSerializer.Deserialize(model.ToString()!, Options.GetTypeInfo(type))!;
            Assert.Multiple(() =>
            {
                foreach (PropertyInfo property in Values(type).Where(property => property.GetCustomAttribute<JsonIgnoreAttribute>() is null))
                    Assert.That(property.GetValue(copy), Is.EqualTo(property.GetValue(model)), property.Name);
            });
        }

        [TestCaseSource(nameof(ComparedModels))]
        public void EqualById(Type type)
        {
            PropertyInfo id = type.GetProperty("Id", BindingFlags.Public | BindingFlags.Instance | BindingFlags.DeclaredOnly)!;
            object first = New(type);
            object second = Fill(New(type));
            Assert.That(first, Is.Not.EqualTo(second));
            Assert.That(first.Equals("text"), Is.False);
            id.SetValue(second, id.GetValue(first));
            Assert.That(first, Is.EqualTo(second));
            Assert.That(first.GetHashCode(), Is.EqualTo(second.GetHashCode()));
        }

        [TestCaseSource(nameof(CloneableModels))]
        public void CloneIsACopy(Type type)
        {
            object model = Fill(New(type));
            object copy = type.GetMethod("Clone", Type.EmptyTypes)!.Invoke(model, null)!;
            Assert.That(copy, Is.Not.SameAs(model));
            Assert.That(copy, Is.InstanceOf(type));
            foreach (PropertyInfo property in Values(type))
                Assert.That(property.GetValue(copy), Is.EqualTo(property.GetValue(model)), property.Name);
        }

        #region Calculated values
        [Test]
        public void HourlyMachineRate()
        {
            HourlyMachineRate rate = new()
            {
                ReplacementCosts = 1000,
                UsefulLifeYears = 4,
                InterestRate = 3,
                MachineHours = 1000,
                MaintenanceCosts = 10,
                LocationCosts = 20,
                EnergyCosts = 30,
                AdditionalCosts = 40,
                MaintenanceCostsVariable = 1,
                EnergyCostsVariable = 2,
                AdditionalCostsVariable = 3,
            };
            Assert.Multiple(() =>
            {
                Assert.That(rate.CalcDepreciation, Is.EqualTo(250).Within(Tolerance));
                Assert.That(rate.CalcInterest, Is.EqualTo(15).Within(Tolerance));
                Assert.That(rate.CalcMachineHourRate, Is.EqualTo((250 + 15 + 106) / 1000.0).Within(Tolerance));
                Assert.That(rate.TotalCosts, Is.EqualTo(1000 + (15 + 106) * 4).Within(Tolerance));
                // Costs and hours per month
                rate.PerYear = false;
                Assert.That(rate.CalcMachineHourRate, Is.EqualTo((250 + 15 + 106 * 12) / 12000.0).Within(Tolerance));
                Assert.That(rate.TotalCosts, Is.EqualTo(1000 + (15 + 106 * 12) * 4).Within(Tolerance));
                rate.MachineHours = 0;
                Assert.That(rate.CalcMachineHourRate, Is.Zero);
                rate.FixMachineHourRate = 7;
                Assert.That(rate.CalcMachineHourRate, Is.EqualTo(7));
                Assert.That(new HourlyMachineRate { ReplacementCosts = 10, UsefulLifeYears = 0, InterestRate = 0 }.CalcDepreciation, Is.Zero);
                Assert.That(new HourlyMachineRate { ReplacementCosts = 10, InterestRate = 0 }.CalcInterest, Is.Zero);
            });
        }

        [Test]
        public void FileWeight()
        {
            File3dWeight weight = new(1.5, Unit.Kilogram);
            Assert.That(weight.WeightInGramm, Is.EqualTo(1500));
            weight.Unit = Unit.Gram;
            Assert.That(weight.WeightInGramm, Is.EqualTo(1.5));
            weight.Weight = 2;
            Assert.That(weight.WeightInGramm, Is.EqualTo(2));
        }

        [Test]
        public void FileName()
        {
            string path = Path.Combine("folder", "part.gcode");
            File3d file = new() { FilePath = path };
            Assert.That((file.Name, file.FileName), Is.EqualTo(("part.gcode", "part.gcode")));
            Assert.That(new File3d { Name = "Own", FilePath = path }.Name, Is.EqualTo("Own"));
        }

        [Test]
        public void ProcessedPrintFile()
        {
            PrintFileProcessingInfo info = new() { FileName = "a", FilePath = Path.Combine("x", "b.gcode"), PrintDuration = 2, Volume = 3, Progress = 99 };
            Assert.That(info.IsDone, Is.False);
            info.Progress = 100;
            Assert.That(info.IsDone, Is.True);
            File3d file = info.ToFile();
            Assert.That((file.Name, file.FileName, file.PrintTime, file.Volume), Is.EqualTo(("a", "b.gcode", 2.0, 3.0)));
        }

        [Test]
        public void Customer()
        {
            Customer3d customer = new() { Name = "Anna", LastName = "Muster" };
            Assert.That(customer.FullName, Is.EqualTo("Muster, Anna"));
            Assert.That(customer.MainAddress, Is.Empty);
            customer.IsCompany = true;
            Assert.That(customer.FullName, Is.EqualTo("Anna"));
            customer.Addresses.Add(new Address { Street = "Street 1", Zip = "12345", City = "City", CountryCode = "DE" });
            customer.Addresses.Add(new Address { Street = "Street 2", Supplement = "Floor 3", Zip = "1", City = "Town", CountryCode = "AT" });
            Assert.That(customer.MainAddress, Is.EqualTo("Street 1\n12345 City\nDE"));
            Assert.That(customer.GetAddress(1), Is.EqualTo("Street 2\nFloor 3\n1 Town\nAT"));
            Assert.That(customer.GetAddress(5), Is.EqualTo(customer.GetAddress(1)));
        }

        [Test]
        public void PrinterItemAndMaintenance()
        {
            Printer3d printer = new(Printer3dType.SLA) { Model = "Two", Width = 2, Depth = 3, Height = 4.111 };
            Assert.That((printer.Type, printer.Name, printer.Volume), Is.EqualTo((Printer3dType.SLA, "Two", 24.67)));
            printer.Manufacturer = new Manufacturer { Name = "Maker" };
            Assert.That(printer.Name, Is.EqualTo("Maker, Two"));
            Assert.That(new Item3d { PackagePrice = 5, PackageSize = 10 }.PricePerPiece, Is.EqualTo(0.5));
            Assert.That(new Item3d { PackagePrice = 5, PackageSize = 0 }.PricePerPiece, Is.Zero);
            Assert.That(new Material3dUsage { PercentageValue = 0.5 }.Percentage, Is.EqualTo(50));
            Assert.That(new Maintenance3d { AdditionalCosts = 5, Spareparts = [new Sparepart { Costs = 2 }, new Sparepart { Costs = 3 }] }.Costs, Is.EqualTo(10));
        }

        [Test]
        public void ItemUsageIsLinkedToItsFile()
        {
            Item3dUsage usage = new() { File = new File3d() };
            Assert.That(usage.LinkedToFile, Is.True);
            usage.File = null;
            Assert.That(usage.LinkedToFile, Is.False);
        }

        [Test]
        public void CostsOfAProcedureParameterAreAlwaysANumber()
        {
            ProcedureCalculationParameter parameter = new() { Price = 10 };
            Assert.That(parameter.CalculatedCosts, Is.Zero);
            parameter.WearFactor = 4;
            Assert.That(parameter.CalculatedCosts, Is.EqualTo(2.5));
            parameter.Price = 20;
            Assert.That(parameter.CalculatedCosts, Is.EqualTo(5));
            parameter.WearFactor = 0;
            Assert.That(parameter.CalculatedCosts, Is.Zero);
        }

        [TestCase(Unit.Gram, 1)]
        [TestCase(Unit.Kilogram, 1000)]
        [TestCase(Unit.MetricTons, 1000000)]
        [TestCase(Unit.Mililiters, 1)]
        [TestCase(Unit.Liters, 1000)]
        [TestCase((Unit)99, 1)]
        public void Units(Unit unit, int factor) => Assert.That(UnitFactor.GetUnitFactor(unit), Is.EqualTo(factor));

        [Test]
        public void Constructors()
        {
            Guid id = Guid.NewGuid();
            Material3dType type = new(id, Material3dFamily.Resin, "Standard", "Acrylate");
            Assert.That((type.Id, type.Family, type.Material, type.Polymer), Is.EqualTo((id, Material3dFamily.Resin, "Standard", "Acrylate")));
            Assert.That(new Material3dType(id, Material3dFamily.Resin, "Standard"), Is.EqualTo(type));
            Assert.That(new Material3dType(Material3dFamily.Resin, "Standard").Material, Is.EqualTo("Standard"));
            Material3dColor color = new(id, "Red", "#FF0000");
            Assert.That((color.Id, color.Name, color.HexColorCode), Is.EqualTo((id, "Red", "#FF0000")));
            Assert.That(new Material3dColor("Red", "#FF0000").HexColorCode, Is.EqualTo("#FF0000"));
            Calculation3dChartItem item = new("Tax", 2, CalculationAttributeType.Tax);
            Assert.That((item.Name, item.Value, item.AttributeType), Is.EqualTo(("Tax", 2.0, CalculationAttributeType.Tax)));
            Assert.That(new Calculation3dChartItem("Tax", 2).Value, Is.EqualTo(2));
        }
        #endregion
    }
}
