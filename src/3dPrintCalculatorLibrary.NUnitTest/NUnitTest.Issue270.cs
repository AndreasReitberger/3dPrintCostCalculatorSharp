using AndreasReitberger.Print3d.Core;
using AndreasReitberger.Print3d.Core.Enums;
using AndreasReitberger.Print3d.Core.Interfaces;
using NUnit.Framework;

namespace AndreasReitberger.NUnitTest
{
    /// <summary>
    /// #270: a per-file handling fee flagged <c>SkipForMargin</c> must be excluded from the
    /// margin base with the cost it produced for the file (value × quantity).
    /// </summary>
    public class Issue270MarginSkipTests
    {
        static Calculation3dEnhanced CreateCalculation(bool skipForMargin) => new()
        {
            Rates =
            [
                // 2 € per piece, 5 pieces: 10 € handling fee for the file
                new CalculationAttribute
                {
                    Attribute = "HandlingFee",
                    Type = CalculationAttributeType.HandlingFee,
                    Value = 2,
                    ApplyPerFile = true,
                    SkipForMargin = skipForMargin,
                },
                new CalculationAttribute
                {
                    Type = CalculationAttributeType.Margin,
                    Value = 10,
                    IsPercentageValue = true,
                },
            ],
            PrintInfos =
            [
                new Print3dInfo
                {
                    // 2 h at a fixed machine hour rate of 1.5 €/h: 3 € machine costs
                    Printer = new Printer3d
                    {
                        Model = "MK4",
                        HourlyMachineRate = new HourlyMachineRate { FixMachineHourRate = 1.5 },
                    },
                    // Material is free, so only machine costs and the handling fee count
                    Materials = [new Material3dUsage { Material = new Material3d { Name = "PLA", UnitPrice = 0 } }],
                    FileUsage = new File3dUsage
                    {
                        File = new File3d { FileName = "part.gcode", PrintTime = 2 },
                        Quantity = 5,
                        MultiplyPrintTimeWithQuantity = false,
                    },
                },
            ],
        };

        static double MarginOf(Calculation3dEnhanced calculation) => calculation.Costs
            .Where(cost => cost.Type == CalculationAttributeType.Margin)
            .Sum(cost => cost.Value);

        [Test]
        public void HandlingFeeCostIsExcludedFromMargin()
        {
            Calculation3dEnhanced calculation = CreateCalculation(skipForMargin: true);
            calculation.CalculateCosts();

            double handlingFee = calculation.Costs
                .Where(cost => cost.Attribute == "HandlingFee" && cost.Type == CalculationAttributeType.FixCost)
                .Sum(cost => cost.Value);
            Assert.That(handlingFee, Is.EqualTo(10).Within(1e-9));
            // Margin on the 3 € machine costs only. Before the fix: (3 + 10 - 2) × 10 % = 1.10 €
            Assert.That(MarginOf(calculation), Is.EqualTo(0.30).Within(1e-9));
        }

        [Test]
        public void HandlingFeeWithoutSkipGetsMargin()
        {
            Calculation3dEnhanced calculation = CreateCalculation(skipForMargin: false);
            calculation.CalculateCosts();
            // (3 + 10) × 10 %
            Assert.That(MarginOf(calculation), Is.EqualTo(1.30).Within(1e-9));
        }

        [Test]
        public void OtherFlaggedRatesDoNotChangeTheMargin()
        {
            Calculation3dEnhanced calculation = CreateCalculation(skipForMargin: true);
            // A rate with these flags that creates no cost line for the file
            calculation.Rates.Add(new CalculationAttribute
            {
                Attribute = "Unused",
                Type = CalculationAttributeType.FixCost,
                Value = 1,
                ApplyPerFile = true,
                SkipForMargin = true,
            });
            calculation.CalculateCosts();
            Assert.That(MarginOf(calculation), Is.EqualTo(0.30).Within(1e-9));
        }
    }
}
