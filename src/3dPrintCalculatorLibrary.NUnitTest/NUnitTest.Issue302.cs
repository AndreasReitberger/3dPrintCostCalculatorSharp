using AndreasReitberger.Print3d.Core;
using AndreasReitberger.Print3d.Core.Enums;
using NUnit.Framework;

namespace AndreasReitberger.NUnitTest
{
    /// <summary>
    /// #302: <c>ApplyMarginToProjectCosts</c> also applies the margin to the project-level costs
    /// (worksteps per job, items not linked to a file, general procedure additions).
    /// </summary>
    public class Issue302ProjectCostsMarginTests
    {
        static Calculation3dEnhanced CreateCalculation(bool applyMarginToProjectCosts, bool skipMargin = false) => new()
        {
            ApplyMarginToProjectCosts = applyMarginToProjectCosts,
            Rates =
            [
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
            // 10 € once per job
            WorkstepUsages =
            [
                new WorkstepUsage
                {
                    Workstep = new Workstep { Name = "Setup", Price = 10, CalculationType = CalculationType.PerJob },
                    UsageParameter = new WorkstepUsageParameter { ParameterType = WorkstepUsageParameterType.Quantity, Value = 1 },
                },
            ],
            // 2 × 1 € not linked to a file
            AdditionalItems =
            [
                new Item3dUsage { Item = new Item3d { Name = "Box", PackagePrice = 10, PackageSize = 10 }, Quantity = 2 },
            ],
        };

        static double MarginOf(Calculation3dEnhanced calculation) => calculation.Costs
            .Where(cost => cost.Type == CalculationAttributeType.Margin)
            .Sum(cost => cost.Value);

        [Test]
        public void ProjectCostsHaveNoMarginByDefault()
        {
            Calculation3dEnhanced calculation = CreateCalculation(applyMarginToProjectCosts: false);
            Assert.That(calculation.ApplyMarginToProjectCosts, Is.False);
            calculation.CalculateCosts();
            // 50 % of 3 € (file) only
            Assert.That(MarginOf(calculation), Is.EqualTo(1.5).Within(1e-9));
            Assert.That(calculation.TotalCosts, Is.EqualTo(16.5).Within(1e-9));
        }

        [Test]
        public void MarginIsAppliedToProjectCosts()
        {
            Calculation3dEnhanced calculation = CreateCalculation(applyMarginToProjectCosts: true);
            calculation.CalculateCosts();
            // 50 % of 3 € (file) + 50 % of 12 € (workstep + item)
            Assert.That(MarginOf(calculation), Is.EqualTo(7.5).Within(1e-9));
            Assert.That(calculation.TotalCosts, Is.EqualTo(22.5).Within(1e-9));
        }

        [Test]
        public void ExcludedWorkstepsGetNoProjectMargin()
        {
            Calculation3dEnhanced calculation = CreateCalculation(applyMarginToProjectCosts: true);
            calculation.ApplyEnhancedMarginSettings = true;
            calculation.ExcludeWorkstepsFromMarginCalculation = true;
            calculation.CalculateCosts();
            // 50 % of 3 € (file) + 50 % of 2 € (item)
            Assert.That(MarginOf(calculation), Is.EqualTo(2.5).Within(1e-9));
            Assert.That(calculation.TotalCosts, Is.EqualTo(17.5).Within(1e-9));
        }

        [Test]
        public void SkippedMarginIsNotAppliedToProjectCosts()
        {
            Calculation3dEnhanced calculation = CreateCalculation(applyMarginToProjectCosts: true, skipMargin: true);
            calculation.CalculateCosts();
            Assert.That(MarginOf(calculation), Is.EqualTo(0));
            Assert.That(calculation.TotalCosts, Is.EqualTo(15).Within(1e-9));
        }
    }
}
