// `Calculation3d` is obsolete, but old data still needs it until it is removed (#298).
#pragma warning disable CS0618
using AndreasReitberger.Print3d.Core.Enums;
using AndreasReitberger.Print3d.Core.Utilities;
using NUnit.Framework;
using System.Text.Json;
// This file is compiled twice: here for the Core library and in
// `3dPrintCalculatorLibrary.SQLite.NUnitTest` for the SQLite library.
#if SQL
using AndreasReitberger.Print3d.SQLite;
using AndreasReitberger.Print3d.SQLite.Extension;
#else
using AndreasReitberger.Print3d.Core;
using AndreasReitberger.Print3d.Core.Extension;
#endif

namespace AndreasReitberger.NUnitTest.Shared
{
    /// <summary>
    /// <see cref="Calculation3d"/>: two pieces of a file with 100 g and 3 h each,
    /// material for 20 per kg (= 4) and a printer for 2 per hour (= 12).
    /// </summary>
    public class SharedObsoleteCalculationTests
    {
        const double Tolerance = 1e-9;

        File3d _file = new();
        Calculation3d _calculation = new();

        [SetUp]
        public void SetUp()
        {
            _file = new() { FileName = "part.gcode", PrintTime = 3, Volume = 100, Quantity = 2 };
            Material3d material = new() { Name = "PLA", Density = 1, UnitPrice = 20, PackageSize = 1, Unit = Unit.Kilogram };
            Printer3d printer = new()
            {
                Model = "Printer",
                PowerConsumption = 100,
                HourlyMachineRate = new HourlyMachineRate { FixMachineHourRate = 2 },
            };
            _calculation = new()
            {
                Name = "Old",
                Files = [_file],
                Materials = [material],
                Printers = [printer],
            };
        }

        void AssertCosts(double expected, CalculationAttributeType type = CalculationAttributeType.All)
        {
            if (!_calculation.IsCalculated) _calculation.CalculateCosts();
            Assert.That(_calculation.GetTotalCosts(type), Is.EqualTo(expected).Within(Tolerance), type.ToString());
        }

        static CalculationAttribute Rate(CalculationAttributeType type, double value) => new()
        {
            Attribute = type.ToString(),
            Type = type,
            Value = value,
            IsPercentageValue = true,
        };

        [Test]
        public void MaterialAndMachine()
        {
            AssertCosts(4, CalculationAttributeType.Material);
            AssertCosts(12, CalculationAttributeType.Machine);
            AssertCosts(16);
            Assert.Multiple(() =>
            {
                Assert.That(_calculation.TotalCosts, Is.EqualTo(16).Within(Tolerance));
                Assert.That(_calculation.GetTotalCosts(_file.Id), Is.EqualTo(16).Within(Tolerance));
                Assert.That(_calculation.GetTotalCosts(Guid.NewGuid()), Is.Zero);
                Assert.That(_calculation.GetTotalQuantity(), Is.EqualTo(2));
                Assert.That(_calculation.GetTotalPrintTime(), Is.EqualTo(6).Within(Tolerance));
                // The volume of the files, without the quantity
                Assert.That(_calculation.GetTotalVolume(), Is.EqualTo(100).Within(Tolerance));
                Assert.That(_calculation.GetTotalMaterialUsed(), Is.EqualTo(200).Within(Tolerance));
                Assert.That(_calculation.CostsPerPiece, Is.EqualTo(8).Within(Tolerance));
            });
        }

        [Test]
        public async Task CalculateAsync()
        {
            await _calculation.CalculateCostsAsync();
            Assert.That(_calculation.TotalCosts, Is.EqualTo(16).Within(Tolerance));
        }

        [TestCase(100, Unit.Gram, 4)]
        [TestCase(0.1, Unit.Kilogram, 4)]
        [TestCase(-1, Unit.Gram, 0)]
        public void WeightWithoutVolume(double weight, Unit unit, double expected)
        {
            _file.Volume = 0;
            _file.Weight = new File3dWeight(weight, unit);
            AssertCosts(expected, CalculationAttributeType.Material);
        }

        [Test]
        public void FailRateAndEnergy()
        {
            _calculation.FailRate = 10;
            _calculation.ApplyEnergyCost = true;
            _calculation.PowerLevel = 50;
            _calculation.EnergyCostsPerkWh = 0.4;
            AssertCosts(4.4, CalculationAttributeType.Material);
            AssertCosts(13.2, CalculationAttributeType.Machine);
            // 100 W * 6.6 h * 50 % * 0.4 per kWh
            AssertCosts(0.132, CalculationAttributeType.Energy);
        }

        [Test]
        public void MarginAndTax()
        {
            _calculation.Rates = [Rate(CalculationAttributeType.Margin, 50), Rate(CalculationAttributeType.Tax, 20)];
            AssertCosts(8, CalculationAttributeType.Margin);
            AssertCosts(4.8, CalculationAttributeType.Tax);
            AssertCosts(28.8);
        }

        [Test]
        public void HandlingFeePerFile()
        {
            _calculation.Rates = [new CalculationAttribute { Attribute = "HandlingFee", Type = CalculationAttributeType.FixCost, Value = 5, ApplyPerFile = true }];
            AssertCosts(10, CalculationAttributeType.FixCost);
            AssertCosts(26);
        }

        [TestCase(true, 6, 22)]
        [TestCase(false, 3, 19)]
        public void WorkstepsAndItems(bool perPiece, double workstep, double total)
        {
            _calculation.WorkstepUsages =
            [
                new WorkstepUsage
                {
                    Workstep = new Workstep { Name = "Sanding", Price = 3, CalculationType = perPiece ? CalculationType.PerPiece : CalculationType.PerJob },
                    UsageParameter = new WorkstepUsageParameter { Value = 1 },
                },
            ];
            _calculation.AdditionalItems = [new Item3dUsage { Item = new Item3d { Name = "Screw", PackagePrice = 10, PackageSize = 10 }, Quantity = 2, File = _file, LinkedToFile = true }];
            AssertCosts(workstep, CalculationAttributeType.Workstep);
            AssertCosts(4, CalculationAttributeType.AdditionalItem);
            AssertCosts(total + 4);
        }

        [TestCase(CustomAdditionCalculationType.BeforeApplingMargin, 1.6, 26.4)]
        [TestCase(CustomAdditionCalculationType.AfterApplingMargin, 2.4, 26.4)]
        public void CustomAdditions(CustomAdditionCalculationType type, double addition, double total)
        {
            _calculation.Rates = [Rate(CalculationAttributeType.Margin, 50)];
            _calculation.CustomAdditions = [new CustomAddition { Name = "Extra", Percentage = 10, CalculationType = type }];
            AssertCosts(addition, CalculationAttributeType.CustomAddition);
            AssertCosts(total);
        }

        [Test]
        public void Charts()
        {
            Func<Calculation3d, List<Calculation3dChartItem>>[] charts =
            [
                Calculation3dExtension.GetAllCosts, Calculation3dExtension.GetCosts, Calculation3dExtension.GetMaterialUsage,
                Calculation3dExtension.GetMachineCosts, Calculation3dExtension.GetMaterialCosts, Calculation3dExtension.GetItemCosts,
                Calculation3dExtension.GetWorkstepCosts, Calculation3dExtension.GetCustomAdditionsCosts, Calculation3dExtension.GetRatesCosts,
            ];
            foreach (var chart in charts)
                Assert.That(chart(_calculation), Is.Empty, "Not calculated yet");

            _calculation.Rates = [Rate(CalculationAttributeType.Margin, 50), Rate(CalculationAttributeType.Tax, 20)];
            _calculation.CalculateCosts();
            Assert.Multiple(() =>
            {
                Assert.That(_calculation.GetAllCosts().Sum(item => item.Value), Is.EqualTo(28.8).Within(Tolerance));
                Assert.That(_calculation.GetMachineCosts().Sum(item => item.Value), Is.EqualTo(12).Within(Tolerance));
                Assert.That(_calculation.GetMaterialCosts().Sum(item => item.Value), Is.EqualTo(4).Within(Tolerance));
                Assert.That(_calculation.GetRatesCosts().Sum(item => item.Value), Is.EqualTo(12.8).Within(Tolerance));
                Assert.That(_calculation.GetMaterialUsage().Sum(item => item.Value), Is.EqualTo(200).Within(Tolerance));
                Assert.That(_calculation.GetMaterialCosts().Select(item => item.Name), Is.EqualTo(new[] { "PLA (part.gcode)" }));
            });
            _calculation.DifferFileCosts = false;
            Assert.That(_calculation.GetMaterialCosts().Select(item => item.Name), Is.EqualTo(new[] { "PLA" }));
        }

        [TestCase(false)]
        [TestCase(true)]
        public void SaveToAFile(bool enhanced)
        {
            string folder = Path.Combine(Path.GetTempPath(), Guid.NewGuid().ToString("N"));
            string path = Path.Combine(folder, "calculation.json");
            Calculation3d calculation = enhanced ? new Calculation3dEnhanced { Name = "Saved" } : _calculation;
            calculation.CalculateCosts();
            try
            {
                Assert.That(calculation.SaveAsXml(path), Is.True);
                using JsonDocument json = JsonDocument.Parse(File.ReadAllText(path));
                Assert.That(json.RootElement.TryGetProperty("PrintInfos", out _), Is.EqualTo(enhanced));
                Assert.That(json.RootElement.EnumerateObject().Select(property => property.Value.ToString()), Has.Member(enhanced ? "Saved" : "Old"));
            }
            finally
            {
                Directory.Delete(folder, true);
            }
        }
    }
}
