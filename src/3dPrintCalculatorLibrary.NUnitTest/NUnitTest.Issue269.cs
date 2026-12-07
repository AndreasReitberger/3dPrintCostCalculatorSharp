using AndreasReitberger.Print3d.Core;
using AndreasReitberger.Print3d.Core.Enums;
using AndreasReitberger.Print3d.Core.Interfaces;
using NUnit.Framework;

namespace AndreasReitberger.NUnitTest
{
    /// <summary>
    /// #269: the powder refresh must use the amount printed in the same file.
    /// </summary>
    public class Issue269PowderRefreshTests
    {
        static readonly Guid FileA = Guid.NewGuid();
        static readonly Guid FileB = Guid.NewGuid();

        static Calculation3dEnhanced CreateCalculation()
        {
            // 0.95 g/cm³, 80 € per kg = 0.08 €/g, 30 % refreshing ratio
            Material3d powder = new()
            {
                Name = "PA12",
                Density = 0.95,
                UnitPrice = 80,
                MaterialFamily = Material3dFamily.Powder,
                FactorLToKg = 0.45,
                ProcedureAttributes =
                [
                    new Material3dProcedureAttribute
                    {
                        Family = Material3dFamily.Powder,
                        Attribute = ProcedureAttribute.MaterialRefreshingRatio,
                        Value = 30,
                    },
                ],
            };
            Print3dInfo Info(Guid fileId, string name, double volume) => new()
            {
                Materials = [new Material3dUsage { Material = powder }],
                FileUsage = new File3dUsage
                {
                    File = new File3d { Id = fileId, FileName = name, Volume = volume },
                },
            };
            return new Calculation3dEnhanced
            {
                ApplyProcedureSpecificAdditions = true,
                Procedure = Material3dFamily.Powder,
                PrintInfos = [Info(FileA, "a.stl", 60), Info(FileB, "b.stl", 10)],
                ProcedureAttributes =
                [
                    new CalculationProcedureAttribute
                    {
                        Family = Material3dFamily.Powder,
                        Attribute = ProcedureAttribute.MaterialRefreshingRatio,
                        Level = CalculationLevel.Material,
                        Parameters =
                        [
                            new CalculationProcedureParameter { Type = ProcedureParameter.MinPowderNeeded, Value = 5.5 },
                        ],
                    },
                ],
            };
        }

        // Refreshed powder in g for a file that printed `printedGram`, priced at 0.08 €/g
        static double ExpectedRefreshCosts(double printedGram) =>
            (5.5 - printedGram * 0.45 / 1000) * 30 / 100 / 0.45 * 1000 * 0.08;

        static double RefreshCostsOf(Calculation3dEnhanced calculation, Guid fileId) => calculation.OverallMaterialCosts
            .Single(cost => cost.FileId == fileId && cost.Item == CalculationAttributeItem.PowderRefresh)
            .Value;

        [Test]
        public void EachFileUsesItsOwnPrintedAmount()
        {
            Calculation3dEnhanced calculation = CreateCalculation();
            calculation.CalculateCosts();

            // a: 60 cm³ × 0.95 = 57 g, b: 10 cm³ × 0.95 = 9.5 g
            Assert.That(RefreshCostsOf(calculation, FileA), Is.EqualTo(ExpectedRefreshCosts(57)).Within(1e-6));
            // Before the fix, file b used the 57 g printed in file a.
            Assert.That(RefreshCostsOf(calculation, FileB), Is.EqualTo(ExpectedRefreshCosts(9.5)).Within(1e-6));
        }
    }
}
