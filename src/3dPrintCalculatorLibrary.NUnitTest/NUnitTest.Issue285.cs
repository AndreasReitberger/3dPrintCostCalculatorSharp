using AndreasReitberger.Print3d.Core.Enums;
using AndreasReitberger.Print3d.SQLite;
using AndreasReitberger.Print3d.SQLite.MaterialAdditions;
using NUnit.Framework;
using SQLite;

namespace AndreasReitberger.NUnitTest
{
    /// <summary>
    /// #285: <c>Dispose</c> and <c>Close</c> must wait until the connection is closed. sqlite-net pools
    /// connections by path, so a handler built right afterwards could get the connection that was
    /// still open (with the old key).
    /// </summary>
    public class Issue285DisposeTests
    {
        const string Key = "K4eO9Qq4GTO9D0g0aBPzYGp0KsBoYYyFT9S3SX1VgOg=";

        static Task<DatabaseHandler> OpenAsync(string path, string? key)
        {
            DatabaseHandler.DatabaseHandlerBuilder builder = new DatabaseHandler.DatabaseHandlerBuilder()
                .WithDatabasePath(path)
                .WithTables([typeof(Material3dType)]);
            if (key is not null) builder = builder.WithPassphrase(key);
            return builder.BuildAsync();
        }

        static async Task<string> CreateEncryptedDatabaseAsync(bool dispose)
        {
            string path = $"testdatabase_issue285_{Guid.NewGuid():N}.db";
            DatabaseHandler handler = await OpenAsync(path, Key);
            await handler.SetMaterialTypeWithChildrenAsync(new Material3dType
            {
                Id = Guid.NewGuid(),
                Family = Material3dFamily.Filament,
                Material = "PETG",
            });
            if (dispose)
                handler.Dispose();
            else
                handler.Close();
            return path;
        }

        [Test]
        public async Task FailedBuildDoesNotKeepTheConnection()
        {
            string path = await CreateEncryptedDatabaseAsync(dispose: true);
            try
            {
                // Building with a wrong key fails ...
                await Assert.ThrowsAsync<SQLiteException>(async () => await OpenAsync(path, "wrong key"));

                // ... and must not leave its connection in the pool (keyed by path only), where the
                // next handler for this file would get it, with the wrong key. On Windows it also
                // kept the file locked.
                DatabaseHandler handler = await OpenAsync(path, Key);
                List<Material3dType> types = await handler.GetMaterialTypesWithChildrenAsync();
                Assert.That(types, Has.Count.EqualTo(1));
                handler.Dispose();
            }
            finally
            {
                if (File.Exists(path)) File.Delete(path);
            }
        }

        [TestCase(true)]
        [TestCase(false)]
        [Repeat(10)]
        public async Task ConnectionIsClosedRightAway(bool dispose)
        {
            string path = await CreateEncryptedDatabaseAsync(dispose);
            try
            {
                // Without the key the database cannot be read. If the old connection were still
                // in the pool, this would read the data with the old key.
                await Assert.ThrowsAsync<SQLiteException>(async () =>
                {
                    DatabaseHandler withoutKey = await OpenAsync(path, null);
                    try
                    {
                        await withoutKey.GetMaterialTypesWithChildrenAsync();
                    }
                    finally
                    {
                        await withoutKey.CloseDatabaseAsync();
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
