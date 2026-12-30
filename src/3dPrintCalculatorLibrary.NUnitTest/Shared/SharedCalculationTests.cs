using AndreasReitberger.Print3d.Core.Enums;
using AndreasReitberger.Print3d.Core.Utilities;
using NUnit.Framework;
// This file is compiled twice: here for the Core library and in
// `3dPrintCalculatorLibrary.SQLite.NUnitTest` for the SQLite library.
#if SQL
using AndreasReitberger.Print3d.SQLite;
using AndreasReitberger.Print3d.SQLite.Extension;
#else
using AndreasReitberger.Print3d.Core;
using AndreasReitberger.Print3d.Core.Extension;
#endif

namespace AndreasReitberger.NUnitTest.Shared
{
    /// <summary>
    /// Every part of <see cref="Calculation3dEnhanced"/> against results calculated by hand.
    /// The base print needs 100 g of a material for 20 per kg (= 2) and 3 h on a printer for 2 per hour (= 6).
    /// </summary>
    public class SharedCalculationTests
    {
        const double Tolerance = 1e-9;

        #region Helper
        static Material3d Material(double price = 20, string name = "PLA") => new()
        {
            Name = name,
            Density = 1,
            UnitPrice = price,
            PackageSize = 1,
            Unit = Unit.Kilogram,
        };

        static Printer3d Printer(double rate = 2) => new()
        {
            Model = "Printer",
            PowerConsumption = 100,
            HourlyMachineRate = new HourlyMachineRate { FixMachineHourRate = rate },
        };

        static File3d File(double hours = 3, double volume = 100) => new() { FileName = "part.gcode", PrintTime = hours, Volume = volume };

        static Print3dInfo Info(File3d? file = null, int quantity = 1, Material3d? material = null, Printer3d? printer = null) => new()
        {
            FileUsage = new File3dUsage { File = file ?? File(), Quantity = quantity },
            Printer = printer ?? Printer(),
            Materials = [new Material3dUsage { Material = material ?? Material(), PercentageValue = 1 }],
        };

        static Calculation3dEnhanced Calculation(params Print3dInfo[] infos)
        {
            Calculation3dEnhanced calculation = new();
            foreach (Print3dInfo info in infos.Length > 0 ? infos : [Info()])
                calculation.PrintInfos.Add(info);
            return calculation;
        }

        static CalculationAttribute Rate(CalculationAttributeType type, double value, bool percentage = true) => new()
        {
            Attribute = type.ToString(),
            Type = type,
            Value = value,
            IsPercentageValue = percentage,
        };

        static CalculationAttribute HandlingFee(double value, bool perFile, bool skipForMargin = false) => new()
        {
            Attribute = "HandlingFee",
            Type = CalculationAttributeType.FixCost,
            Value = value,
            ApplyPerFile = perFile,
            SkipForMargin = skipForMargin,
        };

        static WorkstepUsage Workstep(double price, double amount, CalculationType type) => new()
        {
            Workstep = new Workstep { Name = "Sanding", Price = price, CalculationType = type },
            UsageParameter = new WorkstepUsageParameter { Value = amount },
        };

        static Item3dUsage Item(double price, double quantity, File3d? file = null) => new()
        {
            Item = new Item3d { Name = "Screw", PackagePrice = price * 10, PackageSize = 10 },
            Quantity = quantity,
            File = file,
        };

        static void AssertCosts(Calculation3dEnhanced calculation, double expected, CalculationAttributeType type = CalculationAttributeType.All)
        {
            if (!calculation.IsCalculated) calculation.CalculateCosts();
            Assert.That(calculation.GetTotalCosts(type), Is.EqualTo(expected).Within(Tolerance), type.ToString());
        }
        #endregion

        #region Material and machine
        [Test]
        public void MaterialAndMachine()
        {
            Calculation3dEnhanced calculation = Calculation();
            AssertCosts(calculation, 2, CalculationAttributeType.Material);
            AssertCosts(calculation, 6, CalculationAttributeType.Machine);
            AssertCosts(calculation, 8);
            Assert.Multiple(() =>
            {
                Assert.That(calculation.TotalCosts, Is.EqualTo(8).Within(Tolerance));
                Assert.That(calculation.MaterialCosts, Is.EqualTo(2).Within(Tolerance));
                Assert.That(calculation.MachineCosts, Is.EqualTo(6).Within(Tolerance));
                Assert.That(calculation.TotalPrintTime, Is.EqualTo(3).Within(Tolerance));
                Assert.That(calculation.TotalMaterialUsed, Is.EqualTo(100).Within(Tolerance));
                Assert.That(calculation.TotalVolume, Is.EqualTo(100).Within(Tolerance));
                Assert.That(calculation.TotalQuantity, Is.EqualTo(1));
                Assert.That(calculation.CostsPerPiece, Is.EqualTo(8).Within(Tolerance));
                Assert.That(calculation.IsCalculated, Is.True);
                Assert.That(calculation.RecalculationRequired, Is.False);
            });
        }

        [TestCase(true, 1, 18)]
        [TestCase(true, 0.5, 9)]
        [TestCase(false, 1, 6)]
        public void Quantity(bool multiplyTime, double timeFactor, double machineCosts)
        {
            Print3dInfo info = Info(quantity: 3);
            info.FileUsage!.MultiplyPrintTimeWithQuantity = multiplyTime;
            info.FileUsage.PrintTimeQuantityFactor = timeFactor;
            Calculation3dEnhanced calculation = Calculation(info);
            AssertCosts(calculation, 6, CalculationAttributeType.Material);
            AssertCosts(calculation, machineCosts, CalculationAttributeType.Machine);
            Assert.That(calculation.TotalQuantity, Is.EqualTo(3));
            Assert.That(calculation.CostsPerPiece, Is.EqualTo((6 + machineCosts) / 3).Within(Tolerance));
        }

        [Test]
        public void FailRate()
        {
            Calculation3dEnhanced calculation = Calculation();
            calculation.FailRate = 10;
            AssertCosts(calculation, 2.2, CalculationAttributeType.Material);
            AssertCosts(calculation, 6.6, CalculationAttributeType.Machine);
            Assert.That(calculation.TotalPrintTime, Is.EqualTo(3.3).Within(Tolerance));
            Assert.That(calculation.TotalMaterialUsed, Is.EqualTo(110).Within(Tolerance));
        }

        [TestCase(true, 0.06)]
        [TestCase(false, 0)]
        public void Energy(bool apply, double expected)
        {
            // 100 W * 3 h * 50 % = 0.15 kWh
            Calculation3dEnhanced calculation = Calculation();
            calculation.ApplyEnergyCost = apply;
            calculation.PowerLevel = 50;
            calculation.EnergyCostsPerkWh = 0.4;
            AssertCosts(calculation, expected, CalculationAttributeType.Energy);
            AssertCosts(calculation, 8 + expected);
            Assert.That(calculation.EnergyCosts, Is.EqualTo(expected).Within(Tolerance));
            Assert.That(calculation.MachineCosts, Is.EqualTo(6 + expected).Within(Tolerance));
        }

        [Test]
        public void DensityAndPackageSize()
        {
            // 100 cm³ * 1.25 = 125 g, 15 for 750 g
            Material3d material = Material(15);
            material.Density = 1.25;
            material.PackageSize = 750;
            material.Unit = Unit.Gram;
            AssertCosts(Calculation(Info(material: material)), 2.5, CalculationAttributeType.Material);
        }

        [Test]
        public void WeightIsUsedWithoutVolume()
        {
            File3d file = File(volume: 0);
            file.Weight = new File3dWeight(0.05, Unit.Kilogram);
            AssertCosts(Calculation(Info(file)), 1, CalculationAttributeType.Material);
        }

        [Test]
        public void VolumeIsUsedBeforeWeight()
        {
            File3d file = File();
            file.Weight = new File3dWeight(500, Unit.Gram);
            AssertCosts(Calculation(Info(file)), 2, CalculationAttributeType.Material);
        }

        [Test]
        public void FileWithoutVolumeAndWeightNeedsNoMaterial()
        {
            // The default weight of a file is -1 g ("not set")
            Calculation3dEnhanced calculation = Calculation(Info(File(volume: 0), quantity: 1000));
            AssertCosts(calculation, 0, CalculationAttributeType.Material);
            Assert.That(calculation.TotalMaterialUsed, Is.Zero);
        }

        [Test]
        public void SeveralMaterialsByShare()
        {
            Print3dInfo info = Info();
            info.Materials.Clear();
            info.Materials.Add(new Material3dUsage { Material = Material(20), PercentageValue = 0.25 });
            info.Materials.Add(new Material3dUsage { Material = Material(40, "Support"), PercentageValue = 0.75 });
            // 25 g for 0.02 and 75 g for 0.04
            AssertCosts(Calculation(info), 3.5, CalculationAttributeType.Material);
        }

        [TestCase(0)]
        [TestCase(1.01)]
        public void InvalidMaterialShareThrows(double share)
        {
            Print3dInfo info = Info();
            info.Materials[0].PercentageValue = share;
            Assert.That(() => Calculation(info).CalculateCosts(), Throws.InstanceOf<ArgumentOutOfRangeException>());
        }

        [Test]
        public void InfosWithoutFilePrinterOrRate()
        {
            Print3dInfo withoutPrinter = Info();
            withoutPrinter.Printer = null;
            Print3dInfo withoutRate = Info();
            withoutRate.Printer!.HourlyMachineRate = null;
            AssertCosts(Calculation(new Print3dInfo(), withoutPrinter, withoutRate), 4);
        }

        [Test]
        public void SeveralFilesAndCostsOfOneFile()
        {
            File3d first = File();
            File3d second = File(hours: 1, volume: 50);
            Calculation3dEnhanced calculation = Calculation(Info(first), Info(second, printer: Printer(5)));
            AssertCosts(calculation, 14);
            Assert.Multiple(() =>
            {
                Assert.That(calculation.GetTotalCosts(first.Id), Is.EqualTo(8).Within(Tolerance));
                Assert.That(calculation.GetTotalCosts(second.Id), Is.EqualTo(6).Within(Tolerance));
                Assert.That(calculation.GetTotalCosts(second.Id, CalculationAttributeType.Material), Is.EqualTo(1).Within(Tolerance));
                Assert.That(calculation.GetTotalCosts(second.Id, CalculationAttributeType.Machine), Is.EqualTo(5).Within(Tolerance));
                Assert.That(calculation.GetTotalCosts(Guid.Empty), Is.EqualTo(14).Within(Tolerance));
                Assert.That(calculation.GetTotalCosts(Guid.Empty, CalculationAttributeType.Machine), Is.EqualTo(11).Within(Tolerance));
                Assert.That(calculation.GetTotalCosts(Guid.Empty, CalculationAttributeType.Tax), Is.Zero);
                Assert.That(calculation.AvailablePrinters, Has.Count.EqualTo(2));
                Assert.That(calculation.AvailableMaterials, Has.Count.EqualTo(2));
            });
        }
        #endregion

        #region Rates
        [TestCase(true, 6)]
        [TestCase(false, 2)]
        public void HandlingFeePerFileOrOnce(bool perFile, double expected)
        {
            Calculation3dEnhanced calculation = Calculation(Info(quantity: 3));
            calculation.Rates.Add(HandlingFee(2, perFile));
            AssertCosts(calculation, expected, CalculationAttributeType.FixCost);
            Assert.That(calculation.HandlingCosts, Is.EqualTo(expected).Within(Tolerance));
        }

        [TestCase(50, true, 4)]
        [TestCase(5, false, 40)]
        public void Margin(double value, bool percentage, double expected)
        {
            Calculation3dEnhanced calculation = Calculation();
            calculation.Rates.Add(Rate(CalculationAttributeType.Margin, value, percentage));
            AssertCosts(calculation, expected, CalculationAttributeType.Margin);
            Assert.That(calculation.CalculatedMargin, Is.EqualTo(expected).Within(Tolerance));
        }

        [TestCase(false, false, false, 9)]
        [TestCase(true, false, false, 6)]
        [TestCase(false, true, false, 8)]
        [TestCase(false, false, true, 4)]
        [TestCase(true, true, true, 0)]
        public void ExcludedCostsGetNoMargin(bool printer, bool material, bool worksteps, double expected)
        {
            // Material 2, machine 6, workstep 10
            Calculation3dEnhanced calculation = Calculation();
            calculation.WorkstepUsages.Add(Workstep(10, 1, CalculationType.PerPiece));
            calculation.Rates.Add(Rate(CalculationAttributeType.Margin, 50));
            calculation.ApplyEnhancedMarginSettings = true;
            calculation.ExcludePrinterCostsFromMarginCalculation = printer;
            calculation.ExcludeMaterialCostsFromMarginCalculation = material;
            calculation.ExcludeWorkstepsFromMarginCalculation = worksteps;
            AssertCosts(calculation, expected, CalculationAttributeType.Margin);
        }

        [TestCase(true, false, 6)]
        [TestCase(true, true, 4)]
        [TestCase(false, false, 6)]
        [TestCase(false, true, 4)]
        public void MarginOfTheHandlingFee(bool perFile, bool skipForMargin, double expected)
        {
            Calculation3dEnhanced calculation = Calculation();
            calculation.Rates.Add(HandlingFee(4, perFile, skipForMargin));
            calculation.Rates.Add(Rate(CalculationAttributeType.Margin, 50));
            AssertCosts(calculation, expected, CalculationAttributeType.Margin);
        }

        [Test]
        public void TaxIncludesTheMargin()
        {
            Calculation3dEnhanced calculation = Calculation();
            calculation.Rates.Add(HandlingFee(4, false, true));
            calculation.Rates.Add(Rate(CalculationAttributeType.Margin, 50));
            calculation.Rates.Add(Rate(CalculationAttributeType.Tax, 19));
            // (8 + 4) of the file and 4 of the project
            AssertCosts(calculation, 16 * 0.19, CalculationAttributeType.Tax);
            AssertCosts(calculation, 16 * 1.19);
            Assert.That(calculation.CalculatedTax, Is.EqualTo(16 * 0.19).Within(Tolerance));
        }

        [Test]
        public void SkippedRatesAreNotApplied()
        {
            Calculation3dEnhanced calculation = Calculation();
            foreach (CalculationAttributeType type in new[] { CalculationAttributeType.Margin, CalculationAttributeType.Tax })
            {
                CalculationAttribute rate = Rate(type, 50);
                rate.SkipForCalculation = true;
                calculation.Rates.Add(rate);
            }
            AssertCosts(calculation, 8);
        }

        [Test]
        public void CustomAdditions()
        {
            Calculation3dEnhanced calculation = Calculation();
            calculation.Rates.Add(Rate(CalculationAttributeType.Margin, 50));
            void Add(int order, double percentage, CustomAdditionCalculationType type) =>
                calculation.CustomAdditions.Add(new CustomAddition { Order = order, Percentage = percentage, CalculationType = type });
            Add(1, 10, CustomAdditionCalculationType.BeforeApplingMargin);
            Add(0, 4, CustomAdditionCalculationType.BeforeApplingMargin);
            Add(0, 6, CustomAdditionCalculationType.BeforeApplingMargin);
            Add(0, 25, CustomAdditionCalculationType.AfterApplingMargin);
            // 8 * 1.1 * 1.1 = 9.68, + 50 % = 14.52, + 25 % = 18.15
            AssertCosts(calculation, 18.15);
            AssertCosts(calculation, 4.84, CalculationAttributeType.Margin);
            AssertCosts(calculation, 0.8 + 0.88 + 3.63, CalculationAttributeType.CustomAddition);
            Assert.That(calculation.CustomAdditionCosts, Is.EqualTo(5.31).Within(Tolerance));
        }
        #endregion

        #region Worksteps and items
        [TestCase(CalculationType.PerPiece, 30)]
        [TestCase(CalculationType.PerJob, 10)]
        public void Worksteps(CalculationType type, double expected)
        {
            Calculation3dEnhanced calculation = Calculation(Info(quantity: 3));
            calculation.WorkstepUsages.Add(Workstep(5, 2, type));
            AssertCosts(calculation, expected, CalculationAttributeType.Workstep);
            Assert.That(calculation.WorkstepCosts, Is.EqualTo(expected).Within(Tolerance));
        }

        [Test]
        public void WorkstepUsesTheCurrentPriceAndAmount()
        {
            WorkstepUsage usage = Workstep(5, 2, CalculationType.PerJob);
            Calculation3dEnhanced calculation = Calculation();
            calculation.WorkstepUsages.Add(usage);
            usage.Workstep!.Price = 7;
            usage.UsageParameter!.Value = 3;
            AssertCosts(calculation, 21, CalculationAttributeType.Workstep);
        }

        [Test]
        public void ItemsOfThePrintOfAFileAndOfTheProject()
        {
            File3d first = File();
            File3d second = File();
            Print3dInfo info = Info(first, quantity: 2);
            info.Items.Add(Item(0.5, 4));
            Calculation3dEnhanced calculation = Calculation(info, Info(second));
            calculation.AdditionalItems.Add(Item(3, 1, second));
            calculation.AdditionalItems.Add(Item(10, 2));
            calculation.AdditionalItems.Add(new Item3dUsage { Quantity = 5 });
            // Print: 0.5 * 4 * 2, second file: 3, project: 20
            AssertCosts(calculation, 27, CalculationAttributeType.AdditionalItem);
            Assert.That(calculation.GetTotalCosts(first.Id, CalculationAttributeType.AdditionalItem), Is.EqualTo(4).Within(Tolerance));
            Assert.That(calculation.GetTotalCosts(second.Id, CalculationAttributeType.AdditionalItem), Is.EqualTo(3).Within(Tolerance));
            Assert.That(calculation.ItemsCost, Is.EqualTo(27).Within(Tolerance));
        }

        [TestCase(false, false, 4)]
        [TestCase(true, false, 19)]
        [TestCase(true, true, 14)]
        public void MarginOfProjectCosts(bool apply, bool excludeWorksteps, double expected)
        {
            Calculation3dEnhanced calculation = Calculation();
            calculation.WorkstepUsages.Add(Workstep(10, 1, CalculationType.PerJob));
            calculation.AdditionalItems.Add(Item(20, 1));
            calculation.Rates.Add(Rate(CalculationAttributeType.Margin, 50));
            calculation.ApplyMarginToProjectCosts = apply;
            calculation.ApplyEnhancedMarginSettings = excludeWorksteps;
            calculation.ExcludeWorkstepsFromMarginCalculation = excludeWorksteps;
            AssertCosts(calculation, expected, CalculationAttributeType.Margin);
        }
        #endregion

        #region Procedure specific
        static CalculationProcedureAttribute NozzleWear(bool perFile, bool perPiece) => new()
        {
            Attribute = ProcedureAttribute.NozzleWear,
            Family = Material3dFamily.Filament,
            Level = CalculationLevel.Printer,
            PerFile = perFile,
            PerPiece = perPiece,
            Parameters = [new CalculationProcedureParameter { Type = ProcedureParameter.NozzleWearCosts, Value = 0.5 }],
        };

        [TestCase(true, true, true, 2.5)]
        [TestCase(true, true, false, 1)]
        [TestCase(true, false, true, 1)]
        [TestCase(true, false, false, 0.5)]
        [TestCase(false, true, true, 0)]
        public void PrinterProcedureCosts(bool apply, bool perFile, bool perPiece, double expected)
        {
            // Two files on the same printer, 2 and 3 pieces
            Printer3d printer = Printer();
            Calculation3dEnhanced calculation = Calculation(Info(quantity: 2, printer: printer), Info(quantity: 3, printer: printer));
            calculation.ApplyProcedureSpecificAdditions = apply;
            calculation.ProcedureAttributes.Add(NozzleWear(perFile, perPiece));
            CalculationProcedureAttribute other = NozzleWear(true, true);
            other.Family = Material3dFamily.Resin;
            calculation.ProcedureAttributes.Add(other);
            AssertCosts(calculation, expected, CalculationAttributeType.ProcedureSpecificAddition);
        }

        static ProcedureAddition Addition(ProcedureAdditionTarget target, double price, bool enabled = true, Material3dFamily family = Material3dFamily.Filament) => new()
        {
            Name = target.ToString(),
            Target = target,
            TargetFamily = family,
            Enabled = enabled,
            Parameters =
            [
                // 2 of 10 pieces
                new ProcedureCalculationParameter { Type = ProcedureCalculationType.ConsumableGoods, Price = price * 5, QuantityInPackage = 10, AmountTakenForCalculation = 2 },
            ],
        };

        [Test]
        public void ProcedureAdditions()
        {
            Calculation3dEnhanced calculation = Calculation(Info(), Info());
            calculation.ApplyProcedureSpecificAdditions = true;
            calculation.Procedure = Material3dFamily.Filament;
            calculation.ProcedureAdditions.Add(Addition(ProcedureAdditionTarget.Material, 1));
            calculation.ProcedureAdditions.Add(Addition(ProcedureAdditionTarget.Machine, 10));
            calculation.ProcedureAdditions.Add(Addition(ProcedureAdditionTarget.General, 100));
            calculation.ProcedureAdditions.Add(Addition(ProcedureAdditionTarget.General, 1000, enabled: false));
            calculation.ProcedureAdditions.Add(Addition(ProcedureAdditionTarget.Machine, 1000, family: Material3dFamily.Powder));
            // Material and machine per file, general once
            AssertCosts(calculation, 122, CalculationAttributeType.ProcedureSpecificAddition);
            calculation.ApplyProcedureSpecificAdditions = false;
            calculation.CalculateCosts();
            AssertCosts(calculation, 0, CalculationAttributeType.ProcedureSpecificAddition);
        }

        [TestCase(ProcedureCalculationType.ReplacementCosts, 50, 1, 0, 2, 1)]
        [TestCase(ProcedureCalculationType.ReplacementCosts, 50, 5, 0, 2, 0.2)]
        [TestCase(ProcedureCalculationType.ConsumableGoods, 50, 100, 4, 0, 2)]
        [TestCase(ProcedureCalculationType.ConsumableGoods, 50, 0, 4, 0, 0)]
        public void ProcedureAdditionCosts(ProcedureCalculationType type, double price, double inPackage, double amount, double wear, double expected)
        {
            ProcedureAddition addition = new()
            {
                Parameters = [new ProcedureCalculationParameter { Type = type, Price = price, QuantityInPackage = inPackage, AmountTakenForCalculation = amount, WearFactor = wear }],
            };
            Assert.That(addition.CalculateCosts(), Is.EqualTo(expected).Within(Tolerance));
        }

        [Test]
        public void PowderRefresh()
        {
            Material3d powder = Material();
            powder.MaterialFamily = Material3dFamily.Powder;
            powder.ProcedureAttributes.Add(new Material3dProcedureAttribute { Attribute = ProcedureAttribute.MaterialRefreshingRatio, Value = 50 });
            Calculation3dEnhanced calculation = Calculation(Info(material: powder));
            calculation.ApplyProcedureSpecificAdditions = true;
            calculation.ProcedureAttributes.Add(new CalculationProcedureAttribute
            {
                Attribute = ProcedureAttribute.MaterialRefreshingRatio,
                Family = Material3dFamily.Powder,
                Level = CalculationLevel.Material,
                Parameters = [new CalculationProcedureParameter { Type = ProcedureParameter.MinPowderNeeded, Value = 10 }],
            });
            // 10 kg in the build area, 0.1 kg printed, half of the rest is refreshed: 4.95 kg for 20
            AssertCosts(calculation, 2 + 99, CalculationAttributeType.Material);
        }
        #endregion

        #region Result
        static Calculation3dEnhanced FullCalculation()
        {
            Calculation3dEnhanced calculation = Calculation(Info(quantity: 2), Info());
            calculation.FailRate = 5;
            calculation.ApplyEnergyCost = true;
            calculation.PowerLevel = 80;
            calculation.EnergyCostsPerkWh = 0.3;
            calculation.Rates.Add(HandlingFee(2, true));
            calculation.Rates.Add(Rate(CalculationAttributeType.Margin, 30));
            calculation.Rates.Add(Rate(CalculationAttributeType.Tax, 19));
            calculation.CustomAdditions.Add(new CustomAddition { Percentage = 3 });
            calculation.WorkstepUsages.Add(Workstep(5, 2, CalculationType.PerPiece));
            calculation.WorkstepUsages.Add(Workstep(5, 2, CalculationType.PerJob));
            calculation.AdditionalItems.Add(Item(3, 2));
            calculation.ApplyProcedureSpecificAdditions = true;
            calculation.ProcedureAttributes.Add(NozzleWear(true, true));
            calculation.ProcedureAdditions.Add(Addition(ProcedureAdditionTarget.Material, 1));
            return calculation;
        }

        [Test]
        public async Task CalculatingAgainGivesTheSameResult()
        {
            Calculation3dEnhanced calculation = FullCalculation();
            calculation.CalculateCosts();
            double first = calculation.TotalCosts;
            int lines = calculation.Costs.Count;
            await calculation.CalculateCostsAsync();
            Assert.That(calculation.TotalCosts, Is.EqualTo(first).Within(Tolerance));
            Assert.That(calculation.Costs, Has.Count.EqualTo(lines));
        }

        [Test]
        public void ChartDataMatchesTheCosts()
        {
            Calculation3dEnhanced calculation = FullCalculation();
            Assert.That(calculation.GetAllCosts(), Is.Empty);
            calculation.CalculateCosts();
            Assert.Multiple(() =>
            {
                Assert.That(calculation.GetAllCosts().Sum(item => item.Value), Is.EqualTo(calculation.TotalCosts).Within(Tolerance));
                Assert.That(calculation.GetCosts(), Has.Count.EqualTo(calculation.Costs.Count));
                Assert.That(calculation.GetMaterialUsage().Sum(item => item.Value), Is.EqualTo(calculation.TotalMaterialUsed).Within(Tolerance));
                Assert.That(calculation.GetItemCosts().Sum(item => item.Value), Is.EqualTo(calculation.ItemsCost).Within(Tolerance));
                Assert.That(calculation.GetWorkstepCosts().Sum(item => item.Value), Is.EqualTo(calculation.WorkstepCosts).Within(Tolerance));
                Assert.That(calculation.GetCustomAdditionsCosts().Sum(item => item.Value), Is.EqualTo(calculation.CustomAdditionCosts).Within(Tolerance));
                Assert.That(calculation.GetRatesCosts().Sum(item => item.Value),
                    Is.EqualTo(calculation.CalculatedMargin + calculation.CalculatedTax + calculation.HandlingCosts).Within(Tolerance));
                Assert.That(calculation.GetMachineCosts()[0].Name, Is.EqualTo("Printer (part.gcode)"));
                Assert.That(calculation.GetMaterialCosts().Select(item => item.Name), Does.Contain("PLA (part.gcode)"));
            });
            calculation.DifferFileCosts = false;
            Assert.That(calculation.GetMachineCosts()[0].Name, Is.EqualTo("Printer"));
        }

        [Test]
        public void WithoutCalculationAllResultsAreZero()
        {
            Calculation3dEnhanced calculation = FullCalculation();
            double[] results =
            [
                calculation.TotalPrintTime, calculation.TotalVolume, calculation.TotalMaterialUsed, calculation.MachineCosts,
                calculation.MaterialCosts, calculation.ItemsCost, calculation.EnergyCosts, calculation.HandlingCosts,
                calculation.CustomAdditionCosts, calculation.WorkstepCosts, calculation.CalculatedMargin, calculation.CalculatedTax,
                calculation.CostsPerPiece,
            ];
            Assert.That(results, Is.All.Zero);
            Assert.That(calculation.GetCosts().Concat(calculation.GetMaterialUsage()).Concat(calculation.GetMachineCosts())
                .Concat(calculation.GetMaterialCosts()).Concat(calculation.GetItemCosts()).Concat(calculation.GetWorkstepCosts())
                .Concat(calculation.GetCustomAdditionsCosts()).Concat(calculation.GetRatesCosts()), Is.Empty);
        }

        [Test]
        public void EmptyCalculation()
        {
            Calculation3dEnhanced calculation = new();
            AssertCosts(calculation, 0);
            Assert.That(calculation.CostsPerPiece, Is.Zero);
        }

        [Test]
        public void JsonKeepsTheResult()
        {
            Calculation3dEnhanced calculation = FullCalculation();
            calculation.CalculateCosts();
            string path = Path.Combine(Directory.CreateTempSubdirectory().FullName, "new", "calculation.json");
            Assert.That(calculation.SaveAsJson(path), Is.True);

            Calculation3dEnhanced?[] copies =
            [
                calculation.ToByteArray()!.FromByteArray(),
                calculation.ToStream()!.FromStream(),
                System.IO.File.ReadAllBytes(path).FromByteArray(),
            ];
            foreach (Calculation3dEnhanced? copy in copies)
            {
                Assert.That(copy, Is.EqualTo(calculation));
                copy!.CalculateCosts();
                Assert.That(copy.TotalCosts, Is.EqualTo(calculation.TotalCosts).Within(Tolerance));
            }
        }
        #endregion
    }
}
