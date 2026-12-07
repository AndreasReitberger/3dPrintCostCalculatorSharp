using AndreasReitberger.Print3d.Core.Enums;
using AndreasReitberger.Print3d.SQLite;
using AndreasReitberger.Print3d.SQLite.MaterialAdditions;
using NUnit.Framework;
using SQLite;

namespace AndreasReitberger.NUnitTest
{
    /// <summary>
    /// #279: <c>RekeyDatabaseAsync</c> must pass the password as a parameter, so passwords
    /// with quotes work and cannot change the SQL statement.
    /// </summary>
    public class Issue279RekeyTests
    {
        const string OldKey = "K4eO9Qq4GTO9D0g0aBPzYGp0KsBoYYyFT9S3SX1VgOg=";

        static Task<DatabaseHandler> OpenAsync(string path, string key) => new DatabaseHandler.DatabaseHandlerBuilder()
            .WithDatabasePath(path)
            .WithTables([typeof(Material3dType)])
            .WithPassphrase(key)
            .BuildAsync();

        [TestCase("it's a 'quoted' key", false)]
        [TestCase("x'); DROP TABLE Material3dTypes; --", false)]
        [TestCase("K5fP0Rr5HUP0E1h1bCQaZHq1LtCpZZzGU0T4TY2WhPh=", false)]
        [TestCase("it's a 'quoted' key", true)]
        public async Task RekeyWithQuotesInThePassword(string newKey, bool synchronous)
        {
            string path = $"testdatabase_issue279_{Guid.NewGuid():N}.db";
            try
            {
                DatabaseHandler handler = await OpenAsync(path, OldKey);
                await handler.SetMaterialTypeWithChildrenAsync(new Material3dType
                {
                    Id = Guid.NewGuid(),
                    Family = Material3dFamily.Filament,
                    Material = "PETG",
                });
                List<Exception> errors = [];
                handler.ErrorEvent += (_, e) => errors.Add(e.GetException());

                if (synchronous)
                    handler.RekeyDatabase(newKey);
                else
                    await handler.RekeyDatabaseAsync(newKey);
                await handler.CloseDatabaseAsync();
                Assert.That(errors, Is.Empty, () => string.Join(Environment.NewLine, errors.Select(e => e.Message)));

                DatabaseHandler reopened = await OpenAsync(path, newKey);
                List<Material3dType> types = await reopened.GetMaterialTypesWithChildrenAsync();
                Assert.That(types, Has.Count.EqualTo(1));
                await reopened.CloseDatabaseAsync();

                await Assert.ThrowsAsync<SQLiteException>(async () =>
                {
                    DatabaseHandler withOldKey = await OpenAsync(path, OldKey);
                    try
                    {
                        await withOldKey.GetMaterialTypesWithChildrenAsync();
                    }
                    finally
                    {
                        await withOldKey.CloseDatabaseAsync();
                    }
                });
            }
            finally
            {
                if (File.Exists(path)) File.Delete(path);
            }
        }
    }
}
