using AndreasReitberger.Print3d.SQLite.CalculationAdditions;
using AndreasReitberger.Print3d.SQLite.Events;
using AndreasReitberger.Print3d.SQLite.MaterialAdditions;
using AndreasReitberger.Print3d.SQLite.PrinterAdditions;
using AndreasReitberger.Print3d.SQLite.Settings;
using AndreasReitberger.Print3d.SQLite.StorageAdditions;
using AndreasReitberger.Print3d.SQLite.WorkstepAdditions;
using CommunityToolkit.Mvvm.ComponentModel;
using System.Diagnostics;

namespace AndreasReitberger.Print3d.SQLite
{
    public partial class DatabaseHandler : ObservableObject, IDatabaseHandler
    {
        #region Instance
        static DatabaseHandler? _instance;
        static readonly object Lock = new();
        public static DatabaseHandler Instance
        {
            get
            {
                lock (Lock)
                {
                    _instance ??= new DatabaseHandler();
                }
                return _instance;
            }
            set
            {
                if (_instance == value) return;
                lock (Lock)
                {
                    _instance = value;
                }
            }
        }
        #endregion

        #region Properties
        [ObservableProperty]
        public partial bool IsInitialized { get; set; } = false;

        [ObservableProperty]
        public partial string DatabasePath { get; set; } = string.Empty;

        [ObservableProperty]
        public partial string Passphrase { get; set; } = string.Empty;

        [ObservableProperty]
        public partial SQLiteAsyncConnection DatabaseAsync { get; set; }

        [ObservableProperty]
        public partial List<Action> Delegates { get; set; } = [];

        [ObservableProperty]
        public partial List<Type> Tables { get; set; } = [];

        [ObservableProperty]
        public partial List<Type> DefaultTables { get; set; } = [
            typeof(Manufacturer),
            typeof(Supplier),
            typeof(Maintenance3d),
            typeof(Printer3dAttribute),
            typeof(Printer3d),
            typeof(Printer3dSlicerConfig),
            typeof(Sparepart),
            typeof(Material3dColor),
            typeof(Material3dType),
            typeof(Material3dAttribute),
            typeof(Material3dProcedureAttribute),
            typeof(Material3dUsage),
            typeof(Material3d),
            typeof(WorkstepCategory),
            typeof(Workstep),
            typeof(HourlyMachineRate),
            typeof(Print3dInfo),
            typeof(ProcedureAddition),
            typeof(ProcedureCalculationParameter),
            typeof(Item3d),
            typeof(Item3dUsage),
            typeof(Customer3d),
            typeof(CustomAddition),
            typeof(CalculationAttribute),
            typeof(CalculationProcedureAttribute),
            typeof(CalculationProcedureParameter),
            typeof(CalculationProcedureParameterAddition),
#pragma warning disable CS0618 // The table of the obsolete Calculation3d stays until the class is removed (#298)
            typeof(Calculation3d),
#pragma warning restore CS0618
            typeof(Calculation3dEnhanced),
            typeof(Printer3dCalculation3d),
            typeof(Material3dCalculation3d),
            typeof(CustomAdditionCalculation3d),
            typeof(CustomAdditionCalculation3dEnhanced),
            typeof(WorkstepUsageCalculation3d),
            typeof(WorkstepUsageCalculation3dEnhanced),
            typeof(File3d),
            typeof(File3dUsage),
            typeof(File3dWeight),
            typeof(Address),
            typeof(Email),
            typeof(PhoneNumber),
            typeof(ContactPerson),
            typeof(Calculation3dProfile),
            typeof(WorkstepUsage),
            typeof(WorkstepUsageParameter),
            typeof(Storage3dTransaction),
            typeof(Storage3dItem),
            typeof(Storage3dLocation),
            typeof(Storage3d),
            typeof(Storage3dLocationStorage3d),
            typeof(Storage3dItemStorage3dLocation),
            typeof(Storage3dItemStorage3dTransaction),
            typeof(DatabaseSettingsKeyValuePair)
        ];

        [ObservableProperty]
        public partial Func<Type, Task>? OnDatabaseOpertions { get; set; }
        #endregion

        #region Collections

        [ObservableProperty]
        public partial List<Calculation3dEnhanced> EnhancedCalculations { get; set; } = [];

        [ObservableProperty]
        public partial List<Printer3d> Printers { get; set; } = [];
        partial void OnPrintersChanged(List<Printer3d> value)
        {
            OnPrintersChangedEvent(new PrintersChangedDatabaseEventArgs()
            {
                Printers = value,
            });
        }

        [ObservableProperty]
        public partial List<Material3d> Materials { get; set; } = [];
        partial void OnMaterialsChanged(List<Material3d> value)
        {
            OnMaterialsChangedEvent(new MaterialsChangedDatabaseEventArgs()
            {
                Materials = value,
            });
        }

        [ObservableProperty]
        public partial List<Customer3d> Customers { get; set; } = [];
        partial void OnCustomersChanged(List<Customer3d> value)
        {
            OnCustomersChangedEvent(new CustomersChangedDatabaseEventArgs()
            {
                Customers = value,
            });
        }

        [ObservableProperty]
        public partial List<File3d> Files { get; set; } = [];
        partial void OnFilesChanged(List<File3d> value)
        {
            OnFilesChangedEvent(new FilesChangedDatabaseEventArgs()
            {
                Files = value,
            });
        }

        [ObservableProperty]
        public partial List<Workstep> Worksteps { get; set; } = [];
        partial void OnWorkstepsChanged(List<Workstep> value)
        {
            OnWorkstepsChangedEvent(new WorkstepsChangedDatabaseEventArgs()
            {
                Worksteps = value,
            });
        }

        [ObservableProperty]
        public partial List<WorkstepUsage> WorkstepUsages { get; set; } = [];
        partial void OnWorkstepUsagesChanged(List<WorkstepUsage> value)
        {
            /*
            OnWorkstepsChangedEvent(new WorkstepsChangedDatabaseEventArgs()
            {
                Worksteps = value,
            });
            */
        }

        [ObservableProperty]
        public partial List<WorkstepUsageParameter> WorkstepUsageParameters { get; set; } = [];
        partial void OnWorkstepUsageParametersChanged(List<WorkstepUsageParameter> value)
        {
            /*
            OnWorkstepsChangedEvent(new WorkstepsChangedDatabaseEventArgs()
            {
                Worksteps = value,
            });
            */
        }

        [ObservableProperty]
        public partial List<HourlyMachineRate> HourlyMachineRates { get; set; } = [];
        partial void OnHourlyMachineRatesChanged(List<HourlyMachineRate> value)
        {
            OnHourlyMachineRatesChangedEvent(new HourlyMachineRatesChangedDatabaseEventArgs()
            {
                HourlyMachineRates = value,
            });
        }
        #endregion

        #region Connection
        // `sqlite-net-base` does not choose the SQLite library itself.
        static DatabaseHandler() => SQLitePCL.Batteries_V2.Init();

        /// <summary>
        /// Creates the connection string for a database file. Encrypted databases use the format of SQLCipher 4,
        /// so files written by the versions of this library that used SQLCipher still open.
        /// </summary>
        internal static SQLiteConnectionString CreateConnectionString(string databasePath, string? passphrase) =>
            new(databasePath, true, key: passphrase, preKeyAction: connection =>
            {
                // Both return a row, so they can't be run with `Execute`.
                connection.ExecuteScalar<string>("PRAGMA cipher = 'sqlcipher'");
                connection.ExecuteScalar<string>("PRAGMA legacy = 4");
            });
        #endregion

        #region Constructor
        public DatabaseHandler() { }
        public DatabaseHandler(string databasePath, bool updateInstance = true, string? passphrase = null)
        {
            // Docs: https://github.com/praeclarum/sqlite-net?tab=readme-ov-file#using-sqlcipher
            // Some examples: https://github.com/praeclarum/sqlite-net/blob/master/tests/SQLite.Tests/SQLCipherTest.cs
            SQLiteConnectionString connection = CreateConnectionString(databasePath, passphrase);
            DatabaseAsync = new SQLiteAsyncConnection(connection);

            InitTables();
            IsInitialized = true;
            if (updateInstance) Instance = this;
        }
        #endregion

        #region Methods

        #region Public

        #region Init
        // The synchronous variants block until the tables exist. Before, they started
        // fire-and-forget `async void` lambdas and returned before the tables were created.
        public void InitTables() => InitTablesAsync().GetAwaiter().GetResult();
        public Task InitTablesAsync() => DatabaseAsync.CreateTablesAsync(CreateFlags.None, [.. DefaultTables]);

        public Task<CreateTableResult> CreateTableAsnyc(Type table) => DatabaseAsync.CreateTableAsync(table);
        public void CreateTable(Type table) => DatabaseAsync.CreateTableAsync(table).GetAwaiter().GetResult();

        public Task<CreateTablesResult> CreateTablesAsync(List<Type> tables) => DatabaseAsync.CreateTablesAsync(CreateFlags.None, tables?.ToArray());
        public void CreateTables(List<Type> tables) => CreateTablesAsync(tables).GetAwaiter().GetResult();

        #endregion

        #region Delegates
        public async Task UpdateAllDelegatesAsync()
        {
            // `new Task(action)` creates a task that is never started, so awaiting it never
            // completed (#278). `Task.Run` starts each delegate.
            List<Task> tasks = [.. Delegates.Select(Task.Run)];
            await Task.WhenAll(tasks);
        }
        #endregion

        #region Database
        public void InitDatabase(string databasePath, string? passphrase = null)
        {
            SQLiteConnectionString connection = CreateConnectionString(databasePath, passphrase);
            DatabaseAsync = new SQLiteAsyncConnection(connection);

            InitTables();
            IsInitialized = true;
            Instance = this;
        }

        public async Task InitDatabaseAsync(string databasePath, string? passphrase = null)
        {
            SQLiteConnectionString connection = CreateConnectionString(databasePath, passphrase);
            DatabaseAsync = new SQLiteAsyncConnection(connection);

            await InitTablesAsync();
            IsInitialized = true;
            Instance = this;
        }

        public Task CloseDatabaseAsync() => DatabaseAsync.CloseAsync();

        public List<TableMapping>? GetTableMappings(string databasePath = "")
        {
            if (DatabaseAsync == null && !string.IsNullOrWhiteSpace(databasePath))
            {
                InitDatabase(databasePath);
            }
            return DatabaseAsync?.TableMappings.ToList();
        }

        public Task RebuildAllTableAsync() => InitTablesAsync();

        public async Task DropAllTableAsync()
        {
            foreach (TableMapping mapping in DatabaseAsync.TableMappings)
            {
                await DatabaseAsync.DropTableAsync(mapping);
            }
        }

        public async Task TryDropAllTableAsync()
        {
            foreach (TableMapping mapping in DatabaseAsync.TableMappings)
            {
                try
                {
                    await DatabaseAsync.DropTableAsync(mapping);
                }
                catch (Exception)
                {
                    continue;
                }
            }
        }

        public async Task<bool> TryDropTableAsync(TableMapping mapping)
        {
            try
            {
                int result = await DatabaseAsync.DropTableAsync(mapping);
                return result > 0;
            }
            catch (Exception)
            {
                return false;
            }
        }

        public async Task ClearAllTableAsync()
        {
            foreach (TableMapping mapping in DatabaseAsync.TableMappings)
            {
                await DatabaseAsync.DeleteAllAsync(mapping);
            }
        }

        public async Task ClearTableAsync(TableMapping mapping)
        {
            await DatabaseAsync.DeleteAllAsync(mapping);
        }

        public async Task TryClearAllTableAsync()
        {
            foreach (TableMapping mapping in DatabaseAsync.TableMappings)
            {
                try
                {
                    await DatabaseAsync.DeleteAllAsync(mapping);
                }
                catch (Exception)
                {
                    continue;
                }
            }
        }

        public Task BackupDatabaseAsync(string targetFolder, string databaseName) => DatabaseAsync.BackupAsync(targetFolder, databaseName);

        public void RekeyDatabase(string newPassword)
        {
            // Bases on: https://learn.microsoft.com/en-us/dotnet/standard/data/sqlite/encryption?tabs=netcore-cli
            SQLiteConnectionWithLock con = DatabaseAsync.GetConnection();
            using (con.Lock())
            {
                string quotedNewPassword = con.ExecuteScalar<string>("SELECT quote(?);", newPassword);
                // SQLCipher answers `PRAGMA rekey` with a row ("ok"). `ExecuteNonQuery` treats a
                // returned row as an error ("not an error"), so read it as a scalar (#279).
                con.ExecuteScalar<string>($"PRAGMA rekey = {quotedNewPassword}");
            }
        }

        public async Task RekeyDatabaseAsync(string newPassword)
        {
            try
            {
                // Bases on: https://learn.microsoft.com/en-us/dotnet/standard/data/sqlite/encryption?tabs=netcore-cli
                // Pass the password as a parameter (#279). Putting it into the SQL text broke
                // on passwords with a quote and allowed SQL injection.
                string quotedNewPassword = await DatabaseAsync
                    .ExecuteScalarAsync<string>("SELECT quote(?);", newPassword);
                // SQLCipher answers `PRAGMA rekey` with a row ("ok"). `ExecuteAsync` treats a
                // returned row as an error ("not an error"), so read it as a scalar.
                await DatabaseAsync.ExecuteScalarAsync<string>($"PRAGMA rekey = {quotedNewPassword}");
            }
            catch (Exception exc)
            {
                OnErrorEvent(new ErrorEventArgs(exc));
            }
        }

        public Task CloseAsync() => DatabaseAsync.CloseAsync();
        // Wait until the connection is closed (#285). sqlite-net pools connections by path (not by key),
        // so a handler built right afterwards for the same file could get the connection that is still open.
        public void Close() => DatabaseAsync?.CloseAsync().GetAwaiter().GetResult();

        public void Dispose()
        {
            Dispose(true);
            GC.SuppressFinalize(this);
        }

        protected virtual void Dispose(bool disposing)
        {
            if (disposing)
            {
                if (DatabaseAsync != null)
                {
                    Close();
                }
            }
        }

        #endregion

        #region Static

        public static async Task<Tuple<T, TimeSpan?>> StopWatchFunctionAsync<T>(Func<T> action, bool inNewTask = false)
        {
            Stopwatch timer = new();
            timer.Start();
            T result;
            if (inNewTask)
            {
                result = await Task.Run(() =>
                {
                    return action();
                });
            }
            else
            {
                result = action();
            }
            timer.Stop();
            return new Tuple<T, TimeSpan?>(result, timer?.Elapsed);
        }

        public static T StopWatchFunction<T>(Func<T> action, out TimeSpan? duration)
        {
            Stopwatch timer = new();
            timer.Start();
            T result = action();

            timer.Stop();
            duration = timer?.Elapsed;

            return result;
        }

        #endregion

        #region Clone
        public object Clone() => MemberwiseClone();

        #endregion

        #endregion

        #endregion
    }
}