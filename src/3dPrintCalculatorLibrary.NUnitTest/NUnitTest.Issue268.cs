using AndreasReitberger.Print3d.Core;
using AndreasReitberger.Print3d.Core.Enums;
using AndreasReitberger.Print3d.Core.Interfaces;
using NUnit.Framework;

namespace AndreasReitberger.NUnitTest
{
    /// <summary>
    /// #268: each material of a file must price only its own usage.
    /// </summary>
    public class Issue268MultiMaterialTests
    {
        static Calculation3dEnhanced CreateCalculation(double failRate = 0)
        {
            Material3d pla = new() { Name = "PLA", Density = 1.25, UnitPrice = 25 };
            Material3d petg = new() { Name = "PETG", Density = 1.25, UnitPrice = 30 };
            return new Calculation3dEnhanced
            {
                FailRate = failRate,
                PrintInfos =
                [
                    new Print3dInfo
                    {
                        // 40 cm³ × 1.25 g/cm³ = 50 g: 30 g PLA and 20 g PETG
                        Materials =
                        [
                            new Material3dUsage { Material = pla, PercentageValue = 0.6 },
                            new Material3dUsage { Material = petg, PercentageValue = 0.4 },
                        ],
                        FileUsage = new File3dUsage
                        {
                            File = new File3d { FileName = "part.gcode", Volume = 40 },
                        },
                    },
                ],
            };
        }

        static double MaterialCosts(Calculation3dEnhanced calculation, string attribute) => calculation.OverallMaterialCosts
            .Where(cost => cost.Type == CalculationAttributeType.Material && cost.Attribute == attribute)
            .Sum(cost => cost.Value);

        [Test]
        public void EachMaterialIsPricedOnce()
        {
            Calculation3dEnhanced calculation = CreateCalculation();
            calculation.CalculateCosts();

            // PLA: 30 g × 0.025 €/g, PETG: 20 g × 0.030 €/g
            Assert.That(MaterialCosts(calculation, "PLA"), Is.EqualTo(0.75).Within(1e-9));
            // Before the fix, PETG also priced the 30 g of PLA: 0.60 + 0.90 €
            Assert.That(MaterialCosts(calculation, "PETG"), Is.EqualTo(0.60).Within(1e-9));
            Assert.That(calculation.OverallMaterialCosts.Count(cost => cost.Type == CalculationAttributeType.Material), Is.EqualTo(2));
        }

        [Test]
        public void FailRateUsagesArePricedWithTheirOwnMaterial()
        {
            Calculation3dEnhanced calculation = CreateCalculation(failRate: 10);
            calculation.CalculateCosts();

            Assert.That(MaterialCosts(calculation, "PLA_FailRate"), Is.EqualTo(0.075).Within(1e-9));
            Assert.That(MaterialCosts(calculation, "PETG_FailRate"), Is.EqualTo(0.060).Within(1e-9));
            Assert.That(calculation.OverallMaterialCosts.Count(cost => cost.Type == CalculationAttributeType.Material), Is.EqualTo(4));
        }
    }
}
