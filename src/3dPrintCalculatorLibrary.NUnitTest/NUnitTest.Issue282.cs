using AndreasReitberger.Print3d.Core;
using AndreasReitberger.Print3d.Core.Enums;
using AndreasReitberger.Print3d.Core.Extension;
using AndreasReitberger.Print3d.Core.Utilities;
using NUnit.Framework;

namespace AndreasReitberger.NUnitTest
{
    /// <summary>
    /// #282: the chart lists of <c>GetAllCosts</c> must add up to <c>TotalCosts</c>: custom additions once,
    /// the handling fee included.
    /// </summary>
    public class Issue282ChartCostsTests
    {
        static Calculation3dEnhanced CreateCalculation(bool feePerFile)
        {
            File3d file = new() { FileName = "part.gcode", PrintTime = 2, Volume = 10 };
            return new()
            {
                FailRate = 5,
                ApplyEnergyCost = true,
                PowerLevel = 80,
                EnergyCostsPerkWh = 0.4,
                Rates =
                [
                    new CalculationAttribute { Attribute = "HandlingFee", Type = CalculationAttributeType.HandlingFee, Value = 5, ApplyPerFile = feePerFile },
                    new CalculationAttribute { Type = CalculationAttributeType.Margin, Value = 20, IsPercentageValue = true },
                    new CalculationAttribute { Type = CalculationAttributeType.Tax, Value = 19, IsPercentageValue = true },
                ],
                CustomAdditions =
                [
                    new CustomAddition { Name = "Pre", Percentage = 10, CalculationType = CustomAdditionCalculationType.BeforeApplingMargin },
                    new CustomAddition { Name = "Post", Percentage = 5, CalculationType = CustomAdditionCalculationType.AfterApplingMargin },
                ],
                WorkstepUsages =
                [
                    new WorkstepUsage
                    {
                        Workstep = new Workstep { Name = "Sanding", Price = 2, CalculationType = CalculationType.PerPiece },
                        UsageParameter = new WorkstepUsageParameter { Value = 1 },
                    },
                    new WorkstepUsage
                    {
                        Workstep = new Workstep { Name = "Packing", Price = 3, CalculationType = CalculationType.PerJob },
                        UsageParameter = new WorkstepUsageParameter { Value = 1 },
                    },
                ],
                AdditionalItems =
                [
                    new Item3dUsage { Item = new Item3d { Name = "Box", PackagePrice = 1.5, PackageSize = 1 }, Quantity = 1 },
                ],
                PrintInfos =
                [
                    new Print3dInfo
                    {
                        Printer = new Printer3d { Model = "MK4", PowerConsumption = 200, HourlyMachineRate = new HourlyMachineRate { FixMachineHourRate = 1.5 } },
                        Materials = [new Material3dUsage { Material = new Material3d { Name = "PLA", Density = 1.25, UnitPrice = 25, PackageSize = 1, Unit = Unit.Kilogram } }],
                        FileUsage = new File3dUsage { File = file, Quantity = 2 },
                    },
                ],
            };
        }

        [TestCase(true)]
        [TestCase(false)]
        public void AllCostsAddUpToTheTotal(bool feePerFile)
        {
            Calculation3dEnhanced calculation = CreateCalculation(feePerFile);
            calculation.CalculateCosts();

            List<Calculation3dChartItem> all = calculation.GetAllCosts();
            Assert.That(all.Sum(item => item.Value), Is.EqualTo(calculation.TotalCosts).Within(1e-9));
        }

        [Test]
        public void CustomAdditionsAreOnlyListedOnce()
        {
            Calculation3dEnhanced calculation = CreateCalculation(feePerFile: true);
            calculation.CalculateCosts();

            Assert.That(calculation.GetRatesCosts().Any(item => item.AttributeType == CalculationAttributeType.CustomAddition), Is.False);
            Assert.That(calculation.GetCustomAdditionsCosts(), Has.Count.EqualTo(2));
            Assert.That(calculation.GetAllCosts().Count(item => item.AttributeType == CalculationAttributeType.CustomAddition), Is.EqualTo(2));
        }

        [Test]
        public void HandlingFeeIsListedWithTheRates()
        {
            Calculation3dEnhanced calculation = CreateCalculation(feePerFile: true);
            calculation.CalculateCosts();

            // 5 € per piece, 2 pieces
            Assert.That(calculation.GetRatesCosts()
                .Where(item => item.AttributeType == CalculationAttributeType.FixCost)
                .Sum(item => item.Value), Is.EqualTo(10).Within(1e-9));
        }
    }
}
