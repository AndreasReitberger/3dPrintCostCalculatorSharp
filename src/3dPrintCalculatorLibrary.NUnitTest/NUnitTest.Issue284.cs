using AndreasReitberger.Print3d.Core;
using AndreasReitberger.Print3d.Core.Enums;
using AndreasReitberger.Print3d.Core.Extension;
using NUnit.Framework;

namespace AndreasReitberger.NUnitTest
{
    /// <summary>
    /// #284: a Core calculation must survive a JSON round trip (interface types are read as their model classes).
    /// </summary>
    public class Issue284JsonTests
    {
        static Calculation3dEnhanced CreateCalculation()
        {
            Printer3d printer = new()
            {
                Model = "MK4",
                Manufacturer = new Manufacturer { Name = "Prusa" },
                PowerConsumption = 120,
                HourlyMachineRate = new HourlyMachineRate { FixMachineHourRate = 1.5 },
            };
            Material3d pla = new()
            {
                Name = "PLA",
                Density = 1.24,
                UnitPrice = 25,
                PackageSize = 1,
                Unit = Unit.Kilogram,
                Manufacturer = new Manufacturer { Name = "Prusament" },
            };
            File3d file = new() { FileName = "part.gcode", PrintTime = 2.5, Volume = 12 };
            return new()
            {
                FailRate = 5,
                ApplyEnergyCost = true,
                PowerLevel = 80,
                EnergyCostsPerkWh = 0.4,
                Rates =
                [
                    new CalculationAttribute { Attribute = "HandlingFee", Type = CalculationAttributeType.HandlingFee, Value = 2, ApplyPerFile = true },
                    new CalculationAttribute { Type = CalculationAttributeType.Margin, Value = 20, IsPercentageValue = true },
                    new CalculationAttribute { Type = CalculationAttributeType.Tax, Value = 19, IsPercentageValue = true },
                ],
                CustomAdditions = [new CustomAddition { Name = "Risk", Percentage = 5 }],
                WorkstepUsages =
                [
                    new WorkstepUsage
                    {
                        Workstep = new Workstep { Name = "Sanding", Price = 2, CalculationType = CalculationType.PerPiece },
                        UsageParameter = new WorkstepUsageParameter { Value = 1 },
                    },
                ],
                AdditionalItems = [new Item3dUsage { Item = new Item3d { Name = "Box", PackagePrice = 3, PackageSize = 2 }, Quantity = 1 }],
                PrintInfos =
                [
                    new Print3dInfo
                    {
                        Printer = printer,
                        Materials = [new Material3dUsage { Material = pla }],
                        FileUsage = new File3dUsage { File = file, Quantity = 3 },
                    },
                ],
            };
        }

        [Test]
        public void CalculationRoundTripsThroughJson()
        {
            Calculation3dEnhanced original = CreateCalculation();
            original.CalculateCosts();

            byte[]? bytes = original.ToByteArray();
            Assert.That(bytes, Is.Not.Null);
            Calculation3dEnhanced? copy = bytes!.FromByteArray();

            Assert.That(copy, Is.Not.Null);
            Assert.That(copy!.Id, Is.EqualTo(original.Id));
            Assert.That(copy.PrintInfos, Has.Count.EqualTo(1));
            Assert.That(copy.PrintInfos[0], Is.TypeOf<Print3dInfo>());
            Assert.That(copy.PrintInfos[0].Printer?.Manufacturer?.Name, Is.EqualTo("Prusa"));
            Assert.That(copy.PrintInfos[0].Printer?.HourlyMachineRate?.FixMachineHourRate, Is.EqualTo(1.5));
            Assert.That(copy.PrintInfos[0].Materials[0].Material?.Name, Is.EqualTo("PLA"));
            Assert.That(copy.PrintInfos[0].FileUsage?.File?.FileName, Is.EqualTo("part.gcode"));
            Assert.That(copy.Rates, Has.Count.EqualTo(3));
            Assert.That(copy.WorkstepUsages[0].Workstep?.Name, Is.EqualTo("Sanding"));
            Assert.That(copy.AdditionalItems[0].Item?.PricePerPiece, Is.EqualTo(1.5));

            // The stored results and a new calculation of the copy give the same totals
            Assert.That(copy.TotalCosts, Is.EqualTo(original.TotalCosts).Within(1e-9));
            copy.CalculateCosts();
            Assert.That(copy.TotalCosts, Is.EqualTo(original.TotalCosts).Within(1e-9));
        }

        [Test]
        public void CalculationRoundTripsThroughAStream()
        {
            Calculation3dEnhanced original = CreateCalculation();
            original.CalculateCosts();

            using MemoryStream? stream = original.ToStream();
            Calculation3dEnhanced? copy = stream!.FromStream();
            Assert.That(copy, Is.Not.Null);
            copy!.CalculateCosts();
            Assert.That(copy.TotalCosts, Is.EqualTo(original.TotalCosts).Within(1e-9));
        }
    }
}
