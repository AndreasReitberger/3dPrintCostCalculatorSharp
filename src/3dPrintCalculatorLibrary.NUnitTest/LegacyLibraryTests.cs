using AndreasReitberger.Print3d;
using AndreasReitberger.Print3d.Enums;
using AndreasReitberger.Print3d.Models;
using AndreasReitberger.Print3d.Models.CalculationAdditions;
using AndreasReitberger.Print3d.Models.FileAdditions;
using AndreasReitberger.Print3d.Models.MaterialAdditions;
using AndreasReitberger.Print3d.Models.StorageAdditions;
using AndreasReitberger.Print3d.Models.WorkstepAdditions;
using AndreasReitberger.Print3d.ProcedureAdditions;
using AndreasReitberger.Print3d.Utilities;
using NUnit.Framework;

namespace AndreasReitberger.NUnitTest
{
    /// <summary>
    /// The library without Core gives the same results as `SharedCalculationTests`:
    /// two pieces with 100 g and 3 h each, material for 20 per kg (= 4), printer for 2 per hour (= 12).
    /// </summary>
    public class LegacyLibraryTests
    {
        const double Tolerance = 1e-9;

        File3d _file = new();
        Print3dInfo _info = new();
        Calculation3dEnhanced _calculation = new();
        readonly Material3d _material = new() { Name = "PLA", Density = 1, UnitPrice = 20, PackageSize = 1, Unit = Unit.Kilogram };
        Storage3d _storage = new();
        Storage3dLocation _location = new();

        [SetUp]
        public void SetUp()
        {
            _file = new() { FileName = "part.gcode", PrintTime = 3, Volume = 100 };
            _info = new()
            {
                FileUsage = new File3dUsage { File = _file, Quantity = 2 },
                Printer = new Printer3d { Model = "Printer", PowerConsumption = 100, HourlyMachineRate = new HourlyMachineRate { FixMachineHourRate = 2 } },
                MaterialUsages = [new Material3dUsage { Material = _material, PercentageValue = 1 }],
            };
            _calculation = new() { Name = "Legacy" };
            _calculation.PrintInfos.Add(_info);
            _location = new();
            _storage = new() { Locations = [_location] };
        }

        void AssertCosts(double expected, CalculationAttributeType type = CalculationAttributeType.All)
        {
            if (!_calculation.IsCalculated) _calculation.CalculateCosts();
            Assert.That(_calculation.GetTotalCosts(type), Is.EqualTo(expected).Within(Tolerance), type.ToString());
        }

        static CalculationAttribute Rate(CalculationAttributeType type, double value) => new() { Attribute = type.ToString(), Type = type, Value = value, IsPercentageValue = true };

        #region Calculation
        [Test]
        public async Task MaterialAndMachine()
        {
            await _calculation.CalculateCostsAsync();
            AssertCosts(4, CalculationAttributeType.Material);
            AssertCosts(12, CalculationAttributeType.Machine);
            AssertCosts(16);
            Assert.Multiple(() =>
            {
                Assert.That(_calculation.GetTotalCosts(_file.Id), Is.EqualTo(16).Within(Tolerance));
                Assert.That(_calculation.GetTotalQuantity(), Is.EqualTo(2));
                Assert.That(_calculation.GetTotalPrintTime(), Is.EqualTo(6).Within(Tolerance));
                // The volume of the files, without the quantity
                Assert.That(_calculation.GetTotalVolume(), Is.EqualTo(100).Within(Tolerance));
                Assert.That(_calculation.GetTotalMaterialUsed(), Is.EqualTo(200).Within(Tolerance));
                Assert.That(_calculation.CostsPerPiece, Is.EqualTo(8).Within(Tolerance));
            });
        }

        [Test]
        public void EmptyCalculation()
        {
            Calculation3dEnhanced calculation = new();
            calculation.CalculateCosts();
            Assert.That(calculation.TotalCosts, Is.Zero);
            Assert.That(calculation.CostsPerPiece, Is.Zero);
        }

        [TestCase(100, 4)]
        [TestCase(-1, 0)]
        public void WeightWithoutVolume(double weight, double expected)
        {
            _file.Volume = 0;
            _file.Weight = new ModelWeight(weight, Unit.Gram);
            AssertCosts(expected, CalculationAttributeType.Material);
        }

        [Test]
        public void SharesWithRoundingError()
        {
            // The sum is 1.0000000000000002 (#283)
            _info.MaterialUsages = [.. new[] { 0.34, 0.56, 0.1 }.Select(share => new Material3dUsage { Material = _material, PercentageValue = share })];
            AssertCosts(4, CalculationAttributeType.Material);
            _info.MaterialUsages = [new Material3dUsage { Material = _material, PercentageValue = 1.01 }];
            Assert.That(_calculation.CalculateCosts, Throws.InstanceOf<ArgumentOutOfRangeException>());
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
            AssertCosts(0.132, CalculationAttributeType.Energy);
        }

        [Test]
        public void WorkstepUsesTheCurrentPrice()
        {
            WorkstepUsage usage = new() { Workstep = new Workstep { Name = "Sanding", Price = 1, CalculationType = CalculationType.PerPiece }, UsageParameter = new WorkstepUsageParameter { Value = 1 } };
            _calculation.WorkstepUsages.Add(usage);
            AssertCosts(2, CalculationAttributeType.Workstep);
            usage.Workstep.Price = 3;
            _calculation.CalculateCosts();
            AssertCosts(6, CalculationAttributeType.Workstep);
        }

        [Test]
        public void ProcedureParameterWithoutWearFactor()
        {
            ProcedureCalculationParameter parameter = new() { Price = 10 };
            Assert.That(parameter.CalculatedCosts, Is.Zero);
            parameter.WearFactor = 5;
            Assert.That(parameter.CalculatedCosts, Is.EqualTo(2));
            parameter.WearFactor = 0;
            Assert.That(parameter.CalculatedCosts, Is.Zero);
        }

        [Test]
        public void Charts()
        {
            Func<Calculation3dEnhanced, List<Calculation3dChartItem>>[] charts =
            [
                PrintCalculator3d.GetCosts, PrintCalculator3d.GetMaterialUsage, PrintCalculator3d.GetMachineCosts, PrintCalculator3d.GetMaterialCosts,
                PrintCalculator3d.GetWorkstepCosts, PrintCalculator3d.GetCustomAdditionsCosts, PrintCalculator3d.GetRatesCosts,
            ];
            foreach (var chart in charts)
                Assert.That(chart(_calculation), Is.Empty, "Not calculated yet");

            _calculation.WorkstepUsages.Add(new WorkstepUsage { Workstep = new Workstep { Name = "Sanding", Price = 2, CalculationType = CalculationType.PerPiece }, UsageParameter = new WorkstepUsageParameter { Value = 1 } });
            _calculation.CustomAdditions.Add(new CustomAddition { Percentage = 10, CalculationType = CustomAdditionCalculationType.BeforeApplingMargin });
            _calculation.Rates = [Rate(CalculationAttributeType.Margin, 50), Rate(CalculationAttributeType.Tax, 20)];
            // Worksteps 4, addition 10 % of 20, margin 50 % of 22, tax 20 % of 33
            AssertCosts(39.6);
            // Usage, machine, material, worksteps, addition, rates with addition
            double[] expected = [200, 12, 4, 4, 2, 11 + 6.6 + 2];
            Assert.That(charts.Skip(1).Select(chart => chart(_calculation).Sum(item => item.Value)), Is.EqualTo(expected).Within(Tolerance));
        }
        #endregion

        #region Storage
        [Test]
        public void Storage()
        {
            Assert.Multiple(() =>
            {
                Assert.That(_location.AddToStock(_material, 1, Unit.Kilogram)?.Amount, Is.EqualTo(1));
                Assert.That(_storage.AddToStock(_location, _material, 500, Unit.Gram, calculationId: null)?.Amount, Is.EqualTo(0.5).Within(Tolerance));
                Assert.That(_location.TakeFromStock(_material, 100, Unit.Gram, false)?.Amount, Is.EqualTo(-0.1).Within(Tolerance));
                Assert.That(_storage.TakeFromStock(_location, _location.Items[0], 100, Unit.Gram), Is.True);
                Assert.That(_location.TakeFromStock(_material, 2, Unit.Kilogram, false), Is.Null);
                Assert.That(_storage.TakeFromStock(_location, _location.Items[0], 2, Unit.Kilogram), Is.False);
                Assert.That(() => _location.TakeFromStock(_material, 2, Unit.Kilogram, true), Throws.InstanceOf<ArgumentOutOfRangeException>());
                Assert.That(_location.Items.Single().Amount, Is.EqualTo(1.3).Within(Tolerance));
            });
        }

        [Test]
        public void TheWholeStockCanBeTaken()
        {
            _location.AddToStock(_material, 0.1, Unit.Kilogram);
            _location.AddToStock(_material, 0.7, Unit.Kilogram);
            Assert.That(_location.TakeFromStock(_material, 0.8, Unit.Kilogram, false), Is.Not.Null);
        }
        #endregion
    }
}
