using AndreasReitberger.Print3d.Core.Enums;
using AndreasReitberger.Print3d.SQLite;
using NUnit.Framework;
using SQLite;

namespace AndreasReitberger.NUnitTest
{
    /// <summary>
    /// #326: SQLite3 Multiple Ciphers replaces SQLCipher. The files in <c>TestData</c> were written by
    /// version 2.0.0 of the library, which used SQLCipher 4 with SQLite 3.39.2.
    /// </summary>
    public class Issue326SqlCipherTests
    {
        const string Password = "it's a \"key\"";

        string _folder = string.Empty;

        [SetUp]
        public void SetUp() => _folder = Directory.CreateTempSubdirectory("issue326").FullName;

        [TearDown]
        public void TearDown() => Directory.Delete(_folder, true);

        string Copy(string name)
        {
            string path = Path.Combine(_folder, name);
            File.Copy(Path.Combine(TestContext.CurrentContext.TestDirectory, "TestData", name), path);
            return path;
        }

        static Task<DatabaseHandler> OpenAsync(string path, string? password)
        {
            DatabaseHandler.DatabaseHandlerBuilder builder = new DatabaseHandler.DatabaseHandlerBuilder()
                .WithDatabasePath(path)
                .WithTables([typeof(Material3dType)]);
            if (password is not null) builder = builder.WithPassphrase(password);
            return builder.BuildAsync();
        }

        static Task AddAsync(DatabaseHandler handler, string material) =>
            handler.SetMaterialTypeWithChildrenAsync(new Material3dType
            {
                Id = Guid.NewGuid(),
                Family = Material3dFamily.Filament,
                Material = material,
            });

        static async Task<string[]> GetMaterialsAsync(DatabaseHandler handler) =>
            [.. (await handler.GetMaterialTypesWithChildrenAsync()).Select(type => type.Material).Order()];

        static bool IsEncrypted(string path) =>
            !File.ReadAllBytes(path).AsSpan().StartsWith("SQLite format 3\0"u8);

        [TestCase("sqlcipher4-password.db", Password)]
        [TestCase("sqlcipher4-no-password.db", null)]
        public async Task DatabaseOfSqlCipherStillOpens(string name, string? password)
        {
            string path = Copy(name);

            using (DatabaseHandler handler = await OpenAsync(path, password))
            {
                Assert.That(await GetMaterialsAsync(handler), Is.EqualTo(new[] { "PETG" }));
                await AddAsync(handler, "PLA");
            }
            using (DatabaseHandler handler = await OpenAsync(path, password))
            {
                Assert.That(await GetMaterialsAsync(handler), Is.EqualTo(new[] { "PETG", "PLA" }));
                Assert.That(await handler.DatabaseAsync.ExecuteScalarAsync<string>("PRAGMA integrity_check"), Is.EqualTo("ok"));
            }
            Assert.That(IsEncrypted(path), Is.EqualTo(password is not null));
        }

        [Test]
        public async Task PasswordOfSqlCipherDatabaseCanBeChanged()
        {
            string path = Copy("sqlcipher4-password.db");
            using (DatabaseHandler handler = await OpenAsync(path, Password))
                handler.RekeyDatabase("new");

            using (DatabaseHandler handler = await OpenAsync(path, "new"))
                Assert.That(await GetMaterialsAsync(handler), Is.EqualTo(new[] { "PETG" }));
            Assert.That(async () => await OpenAsync(path, Password), Throws.InstanceOf<SQLiteException>());
        }

        [TestCase(null)]
        [TestCase("wrong")]
        public void DatabaseOfSqlCipherNeedsThePassword(string? password) =>
            Assert.That(async () => await OpenAsync(Copy("sqlcipher4-password.db"), password), Throws.InstanceOf<SQLiteException>());

        [Test]
        public async Task SqliteHasNoKnownVulnerability()
        {
            using DatabaseHandler handler = await OpenAsync(Path.Combine(_folder, "new.db"), Password);
            // CVE-2025-6965
            string version = await handler.DatabaseAsync.ExecuteScalarAsync<string>("SELECT sqlite_version()");
            Assert.That(Version.Parse(version), Is.GreaterThanOrEqualTo(new Version(3, 50, 2)));
        }
    }
}
