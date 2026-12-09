using NUnit.Framework;
using Core = AndreasReitberger.Print3d.Core;
using Legacy = AndreasReitberger.Print3d.Models;
using LegacySparepart = AndreasReitberger.Print3d.Models.MaintenanceAdditions.Sparepart;
using Sql = AndreasReitberger.Print3d.SQLite;

namespace AndreasReitberger.NUnitTest
{
    /// <summary>
    /// #308: the costs of a maintenance are the spare parts plus the
    /// additional costs, also when the spare part list is not empty.
    /// </summary>
    public class Issue308MaintenanceCostsTests
    {
        [Test]
        public void CoreCountsSparepartsAndAdditionalCosts()
        {
            Core.Maintenance3d maintenance = new()
            {
                AdditionalCosts = 5,
                Spareparts = [new Core.Sparepart { Costs = 2 }, new Core.Sparepart { Costs = 3 }],
            };
            Assert.That(maintenance.Costs, Is.EqualTo(10));
            Assert.That(new Core.Maintenance3d { AdditionalCosts = 5 }.Costs, Is.EqualTo(5));
        }

        [Test]
        public void SqliteCountsSparepartsAndAdditionalCosts()
        {
            Sql.Maintenance3d maintenance = new()
            {
                AdditionalCosts = 5,
                Spareparts = [new Sql.Sparepart { Costs = 2 }, new Sql.Sparepart { Costs = 3 }],
            };
            Assert.That(maintenance.Costs, Is.EqualTo(10));
        }

        [Test]
        public void LegacyCountsSparepartsAndAdditionalCosts()
        {
            Legacy.Maintenance3d maintenance = new()
            {
                AdditionalCosts = 5,
                Spareparts = [new LegacySparepart { Costs = 2 }, new LegacySparepart { Costs = 3 }],
            };
            Assert.That(maintenance.Costs, Is.EqualTo(10));
        }
    }
}
