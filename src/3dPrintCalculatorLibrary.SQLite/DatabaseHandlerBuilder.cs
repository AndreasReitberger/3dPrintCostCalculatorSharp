
using SQLite;
using System.Linq;

namespace AndreasReitberger.Print3d.SQLite
{
    public partial class DatabaseHandler
    {
        public class DatabaseHandlerBuilder
        {

            #region Instance
            readonly DatabaseHandler _databaseHandler = new();
            #endregion

            #region Method

            public async Task<DatabaseHandler> BuildAsync()
            {
                if (!string.IsNullOrEmpty(_databaseHandler.DatabasePath))
                {
                    SQLiteConnectionString con =
                        CreateConnectionString(_databaseHandler.DatabasePath, _databaseHandler.Passphrase);
                    _databaseHandler.DatabaseAsync = new(con);

                    try
                    {
                        // `TableMappings` is a cache shared by all connections of the process,
                        // so it does not tell which tables exist in this database file.
                        // `CreateTablesAsync` creates missing tables and migrates existing ones.
                        if (_databaseHandler.Tables?.Count > 0)
                            await _databaseHandler.CreateTablesAsync(_databaseHandler.Tables);
                        else
                            await _databaseHandler.InitTablesAsync();
                    }
                    catch
                    {
                        // E.g. a wrong key. Close the connection, otherwise it stays in the pool of
                        // sqlite-net (keyed by path only): the file stays locked (on Windows), and the
                        // next handler for this file gets this connection with the wrong key.
                        await _databaseHandler.DatabaseAsync.CloseAsync();
                        throw;
                    }
                    _databaseHandler.IsInitialized = true;
                }
                return _databaseHandler;
            }

            public DatabaseHandler Build()
            {
                if (!string.IsNullOrEmpty(_databaseHandler.DatabasePath))
                {
                    SQLiteConnectionString con =
                        CreateConnectionString(_databaseHandler.DatabasePath, _databaseHandler.Passphrase);
                    _databaseHandler.DatabaseAsync = new(con);

                    try
                    {
                        // See `BuildAsync`: always create or migrate the configured tables.
                        if (_databaseHandler.Tables?.Count > 0)
                            _databaseHandler.CreateTables(_databaseHandler.Tables);
                        else
                            _databaseHandler.InitTables();
                    }
                    catch
                    {
                        // See `BuildAsync`: do not leave the connection open in the pool.
                        _databaseHandler.DatabaseAsync.CloseAsync().GetAwaiter().GetResult();
                        throw;
                    }
                    _databaseHandler.IsInitialized = true;
                }
                return _databaseHandler;
            }

            public DatabaseHandlerBuilder WithDatabasePath(string databasePath)
            {
                _databaseHandler.DatabasePath = databasePath;
                return this;
            }

            public DatabaseHandlerBuilder WithDefaultTables()
            {
                _databaseHandler.Tables?.AddRange(_databaseHandler.DefaultTables);
                return this;
            }

            public DatabaseHandlerBuilder WithTable(Type table)
            {
                _databaseHandler.Tables?.Add(table);
                return this;
            }

            public DatabaseHandlerBuilder WithTables(List<Type> tables)
            {
                _databaseHandler.Tables?.AddRange(tables);
                return this;
            }
            /// <summary>
            /// Performs the provided task, whenever a Database opertion (Delete, Update, Add) was performed.
            /// This can be used to sync data with Firebase, for instance.
            /// </summary>
            /// <param name="task"></param>
            /// <returns></returns>
            public DatabaseHandlerBuilder WithDatabaseOperationTask(Func<Type, Task> task)
            {
                _databaseHandler.OnDatabaseOpertions = task;
                return this;
            }
            public DatabaseHandlerBuilder WithPassphrase(string passphrase)
            {
                _databaseHandler.Passphrase = passphrase;
                return this;
            }

            #endregion
        }
    }
}
