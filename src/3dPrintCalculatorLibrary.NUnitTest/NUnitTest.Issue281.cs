using AndreasReitberger.Print3d.Core;
using AndreasReitberger.Print3d.Core.Enums;
using NUnit.Framework;

namespace AndreasReitberger.NUnitTest
{
    /// <summary>
    /// #281: the margin on a handling fee applied once per project must respect
    /// <c>SkipForCalculation</c> of the margin.
    /// </summary>
    public class Issue281ProjectFeeMarginTests
    {
        static Calculation3dEnhanced CreateCalculation(bool skipMargin) => new()
        {
            Rates =
            [
                // 5 € once per project
                new CalculationAttribute
                {
                    Attribute = "HandlingFee",
                    Type = CalculationAttributeType.HandlingFee,
                    Value = 5,
                    ApplyPerFile = false,
                },
                new CalculationAttribute
                {
                    Type = CalculationAttributeType.Margin,
                    Value = 50,
                    IsPercentageValue = true,
                    SkipForCalculation = skipMargin,
                },
            ],
            PrintInfos =
            [
                new Print3dInfo
                {
                    // 2 h at 1.5 €/h: 3 € machine costs, free material
                    Printer = new Printer3d { Model = "MK4", HourlyMachineRate = new HourlyMachineRate { FixMachineHourRate = 1.5 } },
                    Materials = [new Material3dUsage { Material = new Material3d { Name = "PLA", UnitPrice = 0 } }],
                    FileUsage = new File3dUsage { File = new File3d { FileName = "part.gcode", PrintTime = 2 }, Quantity = 1 },
                },
            ],
        };

        static double MarginOf(Calculation3dEnhanced calculation) => calculation.Costs
            .Where(cost => cost.Type == CalculationAttributeType.Margin)
            .Sum(cost => cost.Value);

        [Test]
        public void SkippedMarginIsNotAddedToTheProjectFee()
        {
            Calculation3dEnhanced calculation = CreateCalculation(skipMargin: true);
            calculation.CalculateCosts();
            // Before the fix: 50 % of the 5 € fee = 2.50 €
            Assert.That(MarginOf(calculation), Is.EqualTo(0));
            Assert.That(calculation.TotalCosts, Is.EqualTo(8).Within(1e-9));
        }

        [Test]
        public void MarginIsAddedToTheProjectFee()
        {
            Calculation3dEnhanced calculation = CreateCalculation(skipMargin: false);
            calculation.CalculateCosts();
            // 50 % of 3 € (file) + 50 % of 5 € (project fee)
            Assert.That(MarginOf(calculation), Is.EqualTo(4).Within(1e-9));
            Assert.That(calculation.TotalCosts, Is.EqualTo(12).Within(1e-9));
        }
    }
}
