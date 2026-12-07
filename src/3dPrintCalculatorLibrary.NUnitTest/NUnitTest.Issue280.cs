using AndreasReitberger.Print3d.Core;
using AndreasReitberger.Print3d.Core.Enums;
using AndreasReitberger.Print3d.Core.Interfaces;
using NUnit.Framework;

namespace AndreasReitberger.NUnitTest
{
    /// <summary>
    /// #280: print infos that use the same file must only price and add a margin on their own lines.
    /// </summary>
    public class Issue280SameFileTests
    {
        static Print3dInfo Info(File3d file, double machineHourRate) => new()
        {
            Printer = new Printer3d
            {
                Model = $"Printer {machineHourRate}",
                HourlyMachineRate = new HourlyMachineRate { FixMachineHourRate = machineHourRate },
            },
            // Material is free, so only machine costs count
            Materials = [new Material3dUsage { Material = new Material3d { Name = "PLA", UnitPrice = 0 } }],
            FileUsage = new File3dUsage { File = file, Quantity = 1 },
        };

        static Calculation3dEnhanced CreateCalculation()
        {
            // The same file (1 h) printed on two printers: 1 €/h and 2 €/h
            File3d file = new() { FileName = "part.gcode", PrintTime = 1 };
            return new()
            {
                Rates =
                [
                    new CalculationAttribute { Type = CalculationAttributeType.Margin, Value = 10, IsPercentageValue = true },
                ],
                PrintInfos = [Info(file, 1), Info(file, 2)],
            };
        }

        static double Sum(IEnumerable<ICalculationAttribute> lines, CalculationAttributeType type) =>
            lines.Where(line => line.Type == type).Sum(line => line.Value);

        [Test]
        public void EachPrintInfoPricesOnlyItsOwnPrintTime()
        {
            Calculation3dEnhanced calculation = CreateCalculation();
            calculation.CalculateCosts();

            // 1 h × 1 €/h + 1 h × 2 €/h. Before the fix: 1 + (1 + 1) × 2 = 5 €
            Assert.That(Sum(calculation.OverallPrinterCosts, CalculationAttributeType.Machine), Is.EqualTo(3).Within(1e-9));
            Assert.That(calculation.OverallPrinterCosts.Count(line => line.Type == CalculationAttributeType.Machine), Is.EqualTo(2));
        }

        [Test]
        public void EachPrintInfoGetsTheMarginOnItsOwnCosts()
        {
            Calculation3dEnhanced calculation = CreateCalculation();
            calculation.CalculateCosts();

            // 10 % of 1 € + 10 % of 2 €. Before the fix: 0.1 + 10 % of (1 + 0.1 + 4) = 0.61 €
            Assert.That(Sum(calculation.Costs, CalculationAttributeType.Margin), Is.EqualTo(0.3).Within(1e-9));
            Assert.That(calculation.TotalCosts, Is.EqualTo(3.3).Within(1e-9));
        }

        [Test]
        public void DistinctFilesAreNotChanged()
        {
            Calculation3dEnhanced calculation = new()
            {
                Rates =
                [
                    new CalculationAttribute { Type = CalculationAttributeType.Margin, Value = 10, IsPercentageValue = true },
                ],
                PrintInfos =
                [
                    Info(new File3d { FileName = "a.gcode", PrintTime = 1 }, 1),
                    Info(new File3d { FileName = "b.gcode", PrintTime = 1 }, 2),
                ],
            };
            calculation.CalculateCosts();
            Assert.That(calculation.TotalCosts, Is.EqualTo(3.3).Within(1e-9));
        }
    }
}
