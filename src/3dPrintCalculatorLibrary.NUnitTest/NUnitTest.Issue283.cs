using AndreasReitberger.Print3d.Core;
using AndreasReitberger.Print3d.Core.Enums;
using NUnit.Framework;

namespace AndreasReitberger.NUnitTest
{
    /// <summary>
    /// #283: material shares that add up to 100 % must not fail because of a rounding error.
    /// </summary>
    public class Issue283MaterialShareTests
    {
        static Calculation3dEnhanced CreateCalculation(params double[] shares) => new()
        {
            PrintInfos =
            [
                new Print3dInfo
                {
                    Printer = new Printer3d { Model = "MK4", HourlyMachineRate = new HourlyMachineRate { FixMachineHourRate = 1 } },
                    Materials = [.. shares.Select((share, i) => new Material3dUsage
                    {
                        PercentageValue = share,
                        Material = new Material3d { Name = $"M{i}", Density = 1, UnitPrice = 10, PackageSize = 1, Unit = Unit.Kilogram },
                    })],
                    // 100 cm³ at 1 g/cm³ = 100 g
                    FileUsage = new File3dUsage { File = new File3d { FileName = "part.gcode", PrintTime = 1, Volume = 100 }, Quantity = 1 },
                },
            ],
        };

        [Test]
        public void SharesWithARoundingErrorAreAccepted()
        {
            Assert.That(0.34 + 0.56 + 0.1, Is.GreaterThan(1), "precondition: the sum exceeds 1 by a rounding error");
            Calculation3dEnhanced calculation = CreateCalculation(0.34, 0.56, 0.1);

            Assert.DoesNotThrow(calculation.CalculateCosts);
            // 100 g at 10 €/kg = 1 € material, 1 € machine
            Assert.That(calculation.GetTotalMaterialUsed(), Is.EqualTo(100).Within(1e-9));
            Assert.That(calculation.TotalCosts, Is.EqualTo(2).Within(1e-9));
        }

        [TestCase(0.7, 0.5)]
        [TestCase(1.001)]
        public void SharesAboveOneAreRejected(params double[] shares)
        {
            Calculation3dEnhanced calculation = CreateCalculation(shares);
            ArgumentOutOfRangeException? exception = Assert.Throws<ArgumentOutOfRangeException>(calculation.CalculateCosts);
            Assert.That(exception?.Message, Does.Contain("at most 1"));
        }

        [Test]
        public void MissingSharesAreRejected()
        {
            Calculation3dEnhanced calculation = CreateCalculation();
            Assert.Throws<ArgumentOutOfRangeException>(calculation.CalculateCosts);
        }
    }
}
