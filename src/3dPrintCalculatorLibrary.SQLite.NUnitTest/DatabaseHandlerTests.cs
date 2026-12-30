using AndreasReitberger.NUnitTest.Shared;
using AndreasReitberger.Print3d.Core.Enums;
using AndreasReitberger.Print3d.SQLite;
using AndreasReitberger.Print3d.SQLite.Settings;
using NUnit.Framework;
using SQLite;
using System.Reflection;

namespace AndreasReitberger.NUnitTest
{
    /// <summary>
    /// Saves, loads and deletes every entity of the <see cref="DatabaseHandler"/>. The methods are found
    /// by reflection, so the methods of a new entity are tested as well.
    /// </summary>
    public class DatabaseHandlerTests
    {
        string _folder = string.Empty;
        DatabaseHandler _db = new();

        string DatabasePath => Path.Combine(_folder, "test.db");

        [SetUp]
        public async Task SetUp()
        {
            _folder = Directory.CreateTempSubdirectory("print3d").FullName;
            _db = await new DatabaseHandler.DatabaseHandlerBuilder().WithDatabasePath(DatabasePath).WithDefaultTables().BuildAsync();
        }

        [TearDown]
        public void TearDown()
        {
            _db.Dispose();
            Directory.Delete(_folder, true);
        }

        #region Every entity
        static readonly MethodInfo[] Methods = typeof(DatabaseHandler).GetMethods(BindingFlags.Public | BindingFlags.Instance | BindingFlags.DeclaredOnly);

        static readonly Type[] Entities = [.. Methods
            .Where(method => method.Name.StartsWith("Get") && method.GetParameters() is [{ } id] && id.ParameterType == typeof(Guid))
            .Select(method => method.ReturnType.GetGenericArguments()[0])
            .OrderBy(type => type.Name)];

        static MethodInfo? Find(string prefix, Type? parameter, Type? result = null) => Methods.SingleOrDefault(method =>
            method.Name.StartsWith(prefix)
            && method.GetParameters().FirstOrDefault()?.ParameterType == parameter
            && (result is null || method.ReturnType == typeof(Task<>).MakeGenericType(result)));

        async Task<object?> Run(MethodInfo? method, params object[] arguments)
        {
            Assert.That(method, Is.Not.Null);
            object?[] all = [.. arguments, .. method!.GetParameters().Skip(arguments.Length).Select(parameter => parameter.DefaultValue)];
            Task task = (Task)method.Invoke(_db, all)!;
            await task;
            return task.GetType().GetProperty("Result")?.GetValue(task);
        }

        static Type ListOf(Type entity) => typeof(List<>).MakeGenericType(entity);

        async Task<int> CountAsync(Type entity) =>
            ((System.Collections.IList)(await Run(Find("Get", null, ListOf(entity))))!).Count;

        static System.Collections.IList NewList(Type entity, int count)
        {
            System.Collections.IList list = (System.Collections.IList)Activator.CreateInstance(ListOf(entity))!;
            for (int i = 0; i < count; i++) list.Add(SharedModelTests.New(entity));
            return list;
        }

        /// <summary>The stored values that are no reference to another entity.</summary>
        static IEnumerable<PropertyInfo> StoredValues(Type entity) => SharedModelTests.Values(entity)
            .Where(property => property.GetCustomAttribute<SQLite.IgnoreAttribute>() is null && !property.GetCustomAttributes().Any(attribute => attribute.GetType().Name == "ForeignKeyAttribute"));

        [Test]
        public void EntitiesAreFound() => Assert.That(Entities, Has.Length.GreaterThan(25));

        [TestCaseSource(nameof(Entities))]
        public async Task SaveLoadAndUpdate(Type entity)
        {
            object model = SharedModelTests.Fill(SharedModelTests.New(entity));
            await Run(Find("Set", entity), model);
            object id = entity.GetProperty("Id", BindingFlags.Public | BindingFlags.Instance | BindingFlags.DeclaredOnly)!.GetValue(model)!;
            MethodInfo? load = Find("Get", typeof(Guid), entity);

            object copy = (await Run(load, id))!;
            Assert.Multiple(() =>
            {
                foreach (PropertyInfo property in StoredValues(entity))
                    Assert.That(property.GetValue(copy), Is.EqualTo(property.GetValue(model)), property.Name);
            });

            // Saving again replaces the entry
            PropertyInfo value = StoredValues(entity).First(property => property.PropertyType == typeof(string) || property.PropertyType == typeof(double));
            object other = SharedModelTests.Value(value.PropertyType, 99)!;
            value.SetValue(copy, other);
            await Run(Find("Set", entity), copy);
            Assert.That(value.GetValue(await Run(load, id)), Is.EqualTo(other));
            Assert.That(await CountAsync(entity), Is.EqualTo(1));
        }

        [TestCaseSource(nameof(Entities))]
        public async Task SaveListAndDelete(Type entity)
        {
            System.Collections.IList list = NewList(entity, 3);
            // `SeWorkstepUsageParametersWithChildrenAsync` has a typo in its name
            MethodInfo? save = Find("Se", ListOf(entity));
            await Run(save, list);
            await Run(save, list);
            Assert.That(await CountAsync(entity), Is.EqualTo(3));
            // Without replacing, only new entries can be added
            await Run(save, NewList(entity, 1), false);
            Assert.That(await CountAsync(entity), Is.EqualTo(4));
            Assert.That(async () => await Run(save, list, false), Throws.InstanceOf<SQLiteException>());

            Assert.That(await Run(Find("Delete", entity), list[0]!), Is.EqualTo(1));
            Assert.That(await CountAsync(entity), Is.EqualTo(3));
            Assert.That(await Run(Find("Delete", entity), list[0]!), Is.Zero);
        }

        static readonly Type[] EntitiesWithListDelete = [.. Entities.Where(entity => Find("Delete", ListOf(entity)) is not null)];

        [TestCaseSource(nameof(EntitiesWithListDelete))]
        public async Task DeleteList(Type entity)
        {
            System.Collections.IList list = NewList(entity, 3);
            await Run(Find("Se", ListOf(entity)), list);
            list.RemoveAt(0);
            Assert.That(await Run(Find("Delete", ListOf(entity)), list), Is.EqualTo(new[] { 1, 1 }));
            Assert.That(await CountAsync(entity), Is.EqualTo(1));
        }

        [Test]
        public async Task DeleteAll()
        {
            await _db.SetAddressesWithChildrenAsync([new Address(), new Address()]);
            await _db.SetCalculationProfilesWithChildrenAsync([new Calculation3dProfile(), new Calculation3dProfile()]);
            await _db.SetCalculationsWithChildrenAsync([new Calculation3dEnhanced(), new Calculation3dEnhanced()]);
            Assert.That(await _db.DeleteAllAddressesAsync(), Is.EqualTo(2));
            Assert.That(await _db.DeleteAllCalculationProfilesAsync(), Is.EqualTo(2));
            Assert.That(await _db.DeleteAllEnhancedCalculationsAsync(), Is.EqualTo(2));
            Assert.That(_db.EnhancedCalculations, Is.Empty);
        }
        #endregion

        #region Children
        static Customer3d Customer() => new()
        {
            Name = "Customer",
            ContactPerson = new ContactPerson { FirstName = "Anna" },
            Addresses = [new Address { City = "City" }],
            EmailAddresses = [new Email { EmailAddress = "a@example.org" }, new Email { EmailAddress = "b@example.org" }],
            PhoneNumbers = [new PhoneNumber { Phone = "123" }],
        };

        static Material3d Material() => new()
        {
            Name = "PLA",
            UnitPrice = 20,
            Manufacturer = new Manufacturer { Name = "Maker" },
            TypeOfMaterial = new Material3dType(Material3dFamily.Filament, "PLA"),
            Colors = [new Material3dColor("Red", "#FF0000")],
            Attributes = [new Material3dAttribute { Attribute = "Shore", Value = 95 }],
            ProcedureAttributes = [new Material3dProcedureAttribute { Attribute = ProcedureAttribute.MaterialRefreshingRatio, Value = 50 }],
        };

        static Printer3d Printer() => new()
        {
            Model = "One",
            Manufacturer = new Manufacturer { Name = "Maker" },
            HourlyMachineRate = new HourlyMachineRate { FixMachineHourRate = 2 },
            Attributes = [new Printer3dAttribute { Attribute = "Nozzle", Value = 0.4 }],
            Maintenances = [new Maintenance3d { Description = "Belt", Spareparts = [new Sparepart { Name = "Belt", Costs = 5 }] }],
            SlicerConfig = new Printer3dSlicerConfig { PrinterName = "Slicer" },
        };

        static Storage3d Storage()
        {
            Storage3dLocation location = new() { Location = "A-01" };
            location.AddToStock(Material(), 2, Unit.Kilogram);
            location.TakeFromStock(location.Items[0], 500, Unit.Gram);
            return new() { Name = "Main", Locations = [location] };
        }

        static Calculation3dEnhanced Calculation()
        {
            Calculation3dEnhanced calculation = new()
            {
                Name = "Calculation",
                FailRate = 5,
                Customer = Customer(),
                CustomAdditions = [new CustomAddition { Name = "Risk", Percentage = 5 }],
                Rates = [new CalculationAttribute { Attribute = "Margin", Type = CalculationAttributeType.Margin, Value = 30, IsPercentageValue = true }],
                WorkstepUsages =
                [
                    new WorkstepUsage
                    {
                        Workstep = new Workstep { Name = "Sanding", Price = 5, Category = new WorkstepCategory { Name = "Finish" } },
                        UsageParameter = new WorkstepUsageParameter { Value = 2 },
                    },
                ],
                AdditionalItems = [new Item3dUsage { Quantity = 3, Item = new Item3d { Name = "Screw", PackagePrice = 1, PackageSize = 10 } }],
                PrintInfos =
                [
                    new Print3dInfo
                    {
                        Printer = Printer(),
                        FileUsage = new File3dUsage { Quantity = 2, File = new File3d { FileName = "part.gcode", PrintTime = 3, Weight = new File3dWeight(100, Unit.Gram) } },
                        Materials = [new Material3dUsage { Material = Material(), PercentageValue = 1 }],
                        Items = [new Item3dUsage { Quantity = 1, Item = new Item3d { Name = "Nut", PackagePrice = 2 } }],
                    },
                ],
                ApplyProcedureSpecificAdditions = true,
                ProcedureAttributes =
                [
                    new CalculationProcedureAttribute
                    {
                        Attribute = ProcedureAttribute.NozzleWear,
                        Family = Material3dFamily.Filament,
                        Level = CalculationLevel.Printer,
                        Parameters = [new CalculationProcedureParameter { Type = ProcedureParameter.NozzleWearCosts, Value = 0.5 }],
                    },
                ],
                ProcedureAdditions =
                [
                    new ProcedureAddition
                    {
                        Name = "Glue",
                        TargetFamily = Material3dFamily.Filament,
                        Target = ProcedureAdditionTarget.Machine,
                        Parameters = [new ProcedureCalculationParameter { Type = ProcedureCalculationType.ConsumableGoods, Price = 4 }],
                    },
                ],
            };
            calculation.CalculateCosts();
            return calculation;
        }

        [TestCase(false)]
        [TestCase(true)]
        public async Task CustomerKeepsItsChildren(bool asList)
        {
            Customer3d customer = Customer();
            if (asList) await _db.SetCustomersWithChildrenAsync([customer]);
            else await _db.SetCustomerWithChildrenAsync(customer);
            Customer3d copy = await _db.GetCustomerWithChildrenAsync(customer.Id);
            Assert.Multiple(() =>
            {
                Assert.That(copy.ContactPerson?.FirstName, Is.EqualTo("Anna"));
                Assert.That(copy.Addresses.Select(address => address.City), Is.EqualTo(new[] { "City" }));
                Assert.That(copy.EmailAddresses.Select(email => email.EmailAddress), Is.EquivalentTo(new[] { "a@example.org", "b@example.org" }));
                Assert.That(copy.PhoneNumbers.Select(number => number.Phone), Is.EqualTo(new[] { "123" }));
            });
        }

        [TestCase(false)]
        [TestCase(true)]
        public async Task MaterialKeepsItsChildren(bool asList)
        {
            Material3d material = Material();
            if (asList) await _db.SetMaterialsWithChildrenAsync([material]);
            else await _db.SetMaterialWithChildrenAsync(material);
            Material3d copy = await _db.GetMaterialWithChildrenAsync(material.Id);
            Assert.Multiple(() =>
            {
                Assert.That(copy.Manufacturer?.Name, Is.EqualTo("Maker"));
                Assert.That(copy.TypeOfMaterial?.Material, Is.EqualTo("PLA"));
                Assert.That(copy.Colors.Select(color => color.Name), Is.EqualTo(new[] { "Red" }));
                Assert.That(copy.Attributes.Select(attribute => attribute.Value), Is.EqualTo(new[] { 95.0 }));
                Assert.That(copy.ProcedureAttributes.Select(attribute => attribute.Value), Is.EqualTo(new[] { 50.0 }));
            });
        }

        [TestCase(false)]
        [TestCase(true)]
        public async Task PrinterKeepsItsChildren(bool asList)
        {
            Printer3d printer = Printer();
            if (asList) await _db.SetPrintersWithChildrenAsync([printer]);
            else await _db.SetPrinterWithChildrenAsync(printer);
            Printer3d copy = await _db.GetPrinterWithChildrenAsync(printer.Id);
            Assert.Multiple(() =>
            {
                Assert.That(copy.Name, Is.EqualTo("Maker, One"));
                Assert.That(copy.HourlyMachineRate?.CalcMachineHourRate, Is.EqualTo(2));
                Assert.That(copy.SlicerConfig?.PrinterName, Is.EqualTo("Slicer"));
                Assert.That(copy.Attributes.Select(attribute => attribute.Attribute), Is.EqualTo(new[] { "Nozzle" }));
                Assert.That(copy.Maintenances.Sum(maintenance => maintenance.Costs), Is.EqualTo(5));
            });
        }

        [TestCase(false)]
        [TestCase(true)]
        public async Task StorageKeepsItsStock(bool asList)
        {
            Storage3d storage = Storage();
            if (asList) await _db.SetStoragesWithChildrenAsync([storage]);
            else await _db.SetStorageWithChildrenAsync(storage);
            Storage3d copy = await _db.GetStorageWithChildrenAsync(storage.Id);
            Storage3dItem item = copy.Locations.Single().Items.Single();
            Assert.That(item.Material?.Name, Is.EqualTo("PLA"));
            Assert.That(item.Transactions, Has.Count.EqualTo(2));
            Assert.That(item.Amount, Is.EqualTo(1.5));
        }

        [TestCase(false)]
        [TestCase(true)]
        public async Task CalculationGivesTheSameResultAfterLoading(bool asList)
        {
            Calculation3dEnhanced calculation = Calculation();
            // Material 4, machine 12, wear, glue, workstep and items
            Assert.That(calculation.TotalCosts, Is.GreaterThan(30));
            if (asList) await _db.SetCalculationsWithChildrenAsync([calculation]);
            else await _db.SetEnhancedCalculationWithChildrenAsync(calculation);
            Calculation3dEnhanced copy = await _db.GetEnhancedCalculationWithChildrenAsync(calculation.Id);
            Assert.That(copy.TotalCosts, Is.EqualTo(calculation.TotalCosts));
            copy.CalculateCosts();
            Assert.Multiple(() =>
            {
                foreach (CalculationAttributeType type in Enum.GetValues<CalculationAttributeType>())
                    Assert.That(copy.GetTotalCosts(type), Is.EqualTo(calculation.GetTotalCosts(type)).Within(1e-9), type.ToString());
                Assert.That(copy.Customer?.Addresses, Has.Count.EqualTo(1));
            });
        }

        [Test]
        public async Task SavingAListKeepsSharedChildren()
        {
            // The same manufacturer for two items, which is saved again with the second list
            Manufacturer manufacturer = new() { Name = "Maker" };
            await _db.SetItemsWithChildrenAsync([new Item3d { Name = "1", Manufacturer = manufacturer }, new Item3d { Name = "2", Manufacturer = manufacturer }]);
            await _db.SetItemsWithChildrenAsync([new Item3d { Name = "3", Manufacturer = manufacturer }], replaceExisting: false);
            Assert.That((await _db.GetItemsWithChildrenAsync()).Select(item => item.Manufacturer?.Name), Is.EqualTo(new[] { "Maker", "Maker", "Maker" }));
            Assert.That(await _db.GetManufacturersWithChildrenAsync(), Has.Count.EqualTo(1));
        }

        [Test]
        public async Task DeletingAnItemKeepsOtherEntities()
        {
            Print3dInfo info = new() { FileUsage = new File3dUsage { File = new File3d() } };
            await _db.SetPrintInfoWithChildrenAsync(info);
            await _db.DeletePrintInfoAsync(info);
            Assert.That(await _db.GetFilesWithChildrenAsync(), Has.Count.EqualTo(1));
        }
        #endregion

        #region Handler
        [Test]
        public async Task LoadingRaisesTheEvents()
        {
            List<string> events = [];
            _db.PrintersChanged += (_, e) => events.Add($"Printers {e.Printers.Count}");
            _db.MaterialsChanged += (_, e) => events.Add($"Materials {e.Materials.Count}");
            _db.CustomersChanged += (_, e) => events.Add($"Customers {e.Customers.Count}");
            _db.FilesChanged += (_, e) => events.Add($"Files {e.Files.Count}");
            _db.WorkstepsChanged += (_, e) => events.Add($"Worksteps {e.Worksteps.Count}");
            _db.HourlyMachineRatesChanged += (_, e) => events.Add($"Rates {e.HourlyMachineRates.Count}");
            _db.EnhancedCalculationsChanged += (_, e) => events.Add($"Calculations {e.Calculations.Count}");
            await _db.SetPrinterWithChildrenAsync(Printer());
            await _db.SetMaterialWithChildrenAsync(Material());
            await _db.SetCustomerWithChildrenAsync(Customer());
            await _db.SetFileWithChildrenAsync(new File3d());
            await _db.SetWorkstepWithChildrenAsync(new Workstep());
            await _db.SetEnhancedCalculationWithChildrenAsync(new Calculation3dEnhanced());
            await _db.GetPrintersWithChildrenAsync();
            await _db.GetMaterialsWithChildrenAsync();
            await _db.GetCustomersWithChildrenAsync();
            await _db.GetFilesWithChildrenAsync();
            await _db.GetWorkstepsWithChildrenAsync();
            await _db.GetHourlyMachineRatesWithChildrenAsync();
            Assert.That(events, Is.EqualTo(new[] { "Calculations 1", "Printers 1", "Materials 1", "Customers 1", "Files 1", "Worksteps 1", "Rates 1" }));
        }

        [Test]
        public async Task UnknownIdThrows() =>
            await Assert.ThatAsync(async () => await _db.GetPrinterWithChildrenAsync(Guid.NewGuid()), Throws.InstanceOf<InvalidOperationException>());

        [Test]
        public async Task Backup()
        {
            await _db.SetCustomerWithChildrenAsync(Customer());
            string backup = Path.Combine(_folder, "backup.db");
            await _db.BackupDatabaseAsync(backup, "main");
            using DatabaseHandler copy = new(backup, updateInstance: false);
            Assert.That((await copy.GetCustomersWithChildrenAsync()).Single().EmailAddresses, Has.Count.EqualTo(2));
        }

        [Test]
        public async Task DropAndRebuildTables()
        {
            await _db.SetCustomerWithChildrenAsync(Customer());
            await _db.DropAllTableAsync();
            await _db.RebuildAllTableAsync();
            Assert.That(await _db.GetCustomersWithChildrenAsync(), Is.Empty);
            Assert.That(_db.GetTableMappings(), Is.Not.Empty);
        }

        [Test]
        public async Task InitDatabase()
        {
            DatabaseHandler before = DatabaseHandler.Instance;
            try
            {
                using DatabaseHandler handler = new();
                handler.InitDatabase(Path.Combine(_folder, "a.db"));
                Assert.That(handler.IsInitialized, Is.True);
                Assert.That(DatabaseHandler.Instance, Is.SameAs(handler));
                Assert.That(await handler.GetCustomersWithChildrenAsync(), Is.Empty);
                handler.Close();
                await handler.InitDatabaseAsync(Path.Combine(_folder, "b.db"), "password");
                await handler.SetCustomerWithChildrenAsync(Customer());
                await handler.CloseDatabaseAsync();
                await handler.InitDatabaseAsync(Path.Combine(_folder, "b.db"), "password");
                Assert.That(await handler.GetCustomersWithChildrenAsync(), Has.Count.EqualTo(1));
            }
            finally
            {
                DatabaseHandler.Instance = before;
            }
        }

        [Test]
        public async Task BuilderWithSelectedTables()
        {
            using DatabaseHandler handler = new DatabaseHandler.DatabaseHandlerBuilder()
                .WithDatabasePath(Path.Combine(_folder, "selected.db"))
                .WithTable(typeof(Manufacturer))
                .WithTables([typeof(Supplier)])
                .WithDatabaseOperationTask(_ => Task.CompletedTask)
                .Build();
            Assert.That(handler.OnDatabaseOpertions, Is.Not.Null);
            await handler.SetSupplierWithChildrenAsync(new Supplier { Name = "Supplier", Manufacturers = [new Manufacturer { Name = "Maker" }] });
            Assert.That((await handler.GetSuppliersWithChildrenAsync()).Single().Manufacturers, Has.Count.EqualTo(1));
            int tables = await handler.DatabaseAsync.ExecuteScalarAsync<int>("SELECT count(*) FROM sqlite_master WHERE type = 'table'");
            Assert.That(tables, Is.EqualTo(2));
        }

        [Test]
        public async Task Settings()
        {
            DatabaseSettingsKeyValuePair setting = new("Theme", "\"Dark\"", typeof(string));
            await _db.DatabaseAsync.InsertOrReplaceAsync(setting);
            Assert.That((await _db.DatabaseAsync.Table<DatabaseSettingsKeyValuePair>().FirstAsync()).JsonValue, Is.EqualTo("\"Dark\""));
        }

        [Test]
        public async Task StopWatch()
        {
            Assert.That(DatabaseHandler.StopWatchFunction(() => 5, out TimeSpan? duration), Is.EqualTo(5));
            Assert.That(duration, Is.Not.Null);
            Assert.That((await DatabaseHandler.StopWatchFunctionAsync(() => 5)).Item1, Is.EqualTo(5));
            Assert.That((await DatabaseHandler.StopWatchFunctionAsync(() => 5, inNewTask: true)).Item1, Is.EqualTo(5));
        }
        #endregion
    }
}
