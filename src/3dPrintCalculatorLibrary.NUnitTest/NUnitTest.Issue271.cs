using AndreasReitberger.Print3d.Core;
using AndreasReitberger.Print3d.Core.Enums;
using NUnit.Framework;

namespace AndreasReitberger.NUnitTest
{
    /// <summary>
    /// #271: <see cref="ProcedureAddition.CalculateCosts"/> must sum all parameters.
    /// </summary>
    public class Issue271ProcedureAdditionTests
    {
        static ProcedureAddition CreateAddition() => new()
        {
            Name = "Resin tank and gloves",
            TargetFamily = Material3dFamily.Resin,
            Target = ProcedureAdditionTarget.General,
            Parameters =
            [
                // 120 € tank, 1 % wear per job: 120 / 1 / 100 * 1 = 1.20 €
                new ProcedureCalculationParameter
                {
                    Type = ProcedureCalculationType.ReplacementCosts,
                    Price = 120,
                    QuantityInPackage = 1,
                    WearFactor = 1,
                },
                // 10 € for 100 gloves, 2 per job: 10 / 100 * 2 = 0.20 €
                new ProcedureCalculationParameter
                {
                    Type = ProcedureCalculationType.ConsumableGoods,
                    Price = 10,
                    QuantityInPackage = 100,
                    AmountTakenForCalculation = 2,
                },
            ],
        };

        [Test]
        public void CalculateCostsSumsAllParameters()
        {
            Assert.That(CreateAddition().CalculateCosts(), Is.EqualTo(1.40).Within(1e-9));
        }

        [Test]
        public void CalculateCostsWithSingleParameterIsUnchanged()
        {
            ProcedureAddition addition = CreateAddition();
            addition.Parameters.RemoveAt(1);
            Assert.That(addition.CalculateCosts(), Is.EqualTo(1.20).Within(1e-9));
        }

        [Test]
        public void CalculationAddsAllParametersOfAGeneralAddition()
        {
            Calculation3dEnhanced calculation = new()
            {
                Procedure = Material3dFamily.Resin,
                ApplyProcedureSpecificAdditions = true,
                ProcedureAdditions = [CreateAddition()],
            };
            calculation.CalculateCosts();

            double additionCosts = calculation.Costs
                .Where(cost => cost.Type == CalculationAttributeType.ProcedureSpecificAddition)
                .Sum(cost => cost.Value);
            Assert.That(additionCosts, Is.EqualTo(1.40).Within(1e-9));
        }
    }
}
