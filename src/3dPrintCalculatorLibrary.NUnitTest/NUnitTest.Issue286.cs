using AndreasReitberger.Print3d.Core;
using AndreasReitberger.Print3d.Core.Enums;
using NUnit.Framework;

namespace AndreasReitberger.NUnitTest
{
    /// <summary>
    /// #286: a package size or package quantity of 0 must not divide by zero.
    /// </summary>
    public class Issue286DivisionByZeroTests
    {
        [Test]
        public void MaterialWithoutPackageSizeHasNoPrice()
        {
            Calculation3dEnhanced calculation = new()
            {
                PrintInfos =
                [
                    new Print3dInfo
                    {
                        Printer = new Printer3d { Model = "MK4", HourlyMachineRate = new HourlyMachineRate { FixMachineHourRate = 1 } },
                        Materials = [new Material3dUsage { Material = new Material3d { Name = "PLA", Density = 1, UnitPrice = 25, PackageSize = 0 } }],
                        FileUsage = new File3dUsage { File = new File3d { FileName = "part.gcode", PrintTime = 2, Volume = 10 }, Quantity = 1 },
                    },
                ],
            };
            calculation.CalculateCosts();

            Assert.That(calculation.GetTotalCosts(CalculationAttributeType.Material), Is.EqualTo(0));
            // 2 h at 1 €/h; before the fix: Infinity
            Assert.That(calculation.TotalCosts, Is.EqualTo(2).Within(1e-9));
        }

        [Test]
        public void ProcedureParameterWithoutPackageQuantityHasNoCosts()
        {
            ProcedureAddition addition = new()
            {
                Parameters =
                [
                    new ProcedureCalculationParameter { Type = ProcedureCalculationType.ConsumableGoods, Price = 4, QuantityInPackage = 0, AmountTakenForCalculation = 1 },
                    new ProcedureCalculationParameter { Type = ProcedureCalculationType.ReplacementCosts, Price = 0, QuantityInPackage = 0, WearFactor = 1 },
                    // 20 € / 2 / 100 × 1
                    new ProcedureCalculationParameter { Type = ProcedureCalculationType.ReplacementCosts, Price = 20, QuantityInPackage = 2, WearFactor = 1 },
                ],
            };
            Assert.That(addition.CalculateCosts(), Is.EqualTo(0.1).Within(1e-12));
        }

        [Test]
        public void ItemWithoutPackageSizeHasNoPrice()
        {
            Item3d item = new() { Name = "Sample", PackagePrice = 3, PackageSize = 0 };
            Assert.That(item.PricePerPiece, Is.EqualTo(0));
            Assert.That(new Item3d { PackagePrice = 3, PackageSize = 2 }.PricePerPiece, Is.EqualTo(1.5));
        }
    }
}
