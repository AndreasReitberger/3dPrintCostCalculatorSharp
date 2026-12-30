using AndreasReitberger.Print3d.Core.Enums;
using NUnit.Framework;
// This file is compiled twice: here for the Core library and in
// `3dPrintCalculatorLibrary.SQLite.NUnitTest` for the SQLite library.
#if SQL
using AndreasReitberger.Print3d.SQLite;
#else
using AndreasReitberger.Print3d.Core;
#endif

namespace AndreasReitberger.NUnitTest.Shared
{
    /// <summary>
    /// Stock of materials. The stock is kept in the unit of the material (here: kg).
    /// <see cref="Storage3d"/> and <see cref="Storage3dLocation"/> offer the same operations.
    /// </summary>
    public class SharedStorageTests
    {
        const double Tolerance = 1e-9;

        readonly Material3d _material = new() { Name = "PLA", Unit = Unit.Kilogram };
        Storage3d _storage = new();
        Storage3dLocation _location = new();

        [SetUp]
        public void SetUp()
        {
            _location = new() { Location = "A-01" };
            _storage = new() { Name = "Main", Locations = [_location] };
        }

        double Amount => _location.Items.Sum(item => item.Amount);

        [TestCase(2, Unit.Kilogram, 2)]
        [TestCase(750, Unit.Gram, 0.75)]
        [TestCase(0.002, Unit.MetricTons, 2)]
        public void AddConvertsTheUnit(double amount, Unit unit, double expected)
        {
            _location.AddToStock(_material, amount, unit);
            Assert.That(Amount, Is.EqualTo(expected).Within(Tolerance));
            _storage.AddToStock(_location, _material, amount, unit);
            Assert.That(Amount, Is.EqualTo(2 * expected).Within(Tolerance));
            Assert.That(_location.Items, Has.Count.EqualTo(1));
        }

        [TestCase(1500, Unit.Mililiters, Unit.Liters, 1.5)]
        [TestCase(1.5, Unit.Kilogram, Unit.Gram, 1500)]
        [TestCase(1.5, Unit.MetricTons, Unit.Gram, 1500000)]
        [TestCase(5, Unit.Gram, Unit.MetricTons, 0.000005)]
        public void OtherUnitsOfTheMaterial(double amount, Unit unit, Unit materialUnit, double expected)
        {
            Material3d material = new() { Unit = materialUnit };
            _location.AddToStock(material, amount, unit);
            Assert.That(Amount, Is.EqualTo(expected).Within(Tolerance));
            Assert.That(_location.TakeFromStock(material, amount, unit, false), Is.Not.Null);
            Assert.That(Amount, Is.Zero.Within(Tolerance));
        }

        [Test]
        public void AddReturnsTheTransaction()
        {
            // The first booking creates the item, the second one uses it
            foreach (double expected in new[] { 1.0, 2.0 })
            {
                Assert.That(_location.AddToStock(_material, expected, Unit.Kilogram)?.Amount, Is.EqualTo(expected));
                Assert.That(_location.AddToStock(_material, expected, Unit.Kilogram, calculationId: null)?.Amount, Is.EqualTo(expected));
                Assert.That(_storage.AddToStock(_location, _material, expected, Unit.Kilogram, calculationId: null)?.Amount, Is.EqualTo(expected));
            }
            Assert.That(Amount, Is.EqualTo(9));
            Assert.That(_location.Items[0].Transactions.Select(transaction => transaction.IsAddition), Is.All.True);
        }

        [Test]
        public void TakeFromStock()
        {
            _location.AddToStock(_material, 1, Unit.Kilogram);
            Assert.Multiple(() =>
            {
                Assert.That(_location.TakeFromStock(_material, 100, Unit.Gram, false)?.Amount, Is.EqualTo(-0.1).Within(Tolerance));
                Assert.That(_location.TakeFromStock(_material, 100, Unit.Gram, calculationId: null)?.IsAddition, Is.False);
                Assert.That(_storage.TakeFromStock(_location, _material, 100, Unit.Gram, false), Is.True);
                Assert.That(_storage.TakeFromStock(_location, _material, 100, Unit.Gram, calculationId: null)?.Amount, Is.EqualTo(-0.1).Within(Tolerance));
            });
            Assert.That(Amount, Is.EqualTo(0.6).Within(Tolerance));
        }

        [Test]
        public void MoreThanTheStockIsRefused()
        {
            _location.AddToStock(_material, 1, Unit.Kilogram);
            Assert.Multiple(() =>
            {
                Assert.That(_location.TakeFromStock(_material, 1001, Unit.Gram, false), Is.Null);
                Assert.That(_location.TakeFromStock(_material, 1001, Unit.Gram, calculationId: null), Is.Null);
                Assert.That(_storage.TakeFromStock(_location, _material, 1001, Unit.Gram, false), Is.False);
                Assert.That(_storage.TakeFromStock(_location, _material, 1001, Unit.Gram, calculationId: null), Is.Null);
                Assert.That(() => _location.TakeFromStock(_material, 2, Unit.Kilogram, true), Throws.InstanceOf<ArgumentOutOfRangeException>());
                Assert.That(() => _storage.TakeFromStock(_location, _material, 2, Unit.Kilogram, true), Throws.InstanceOf<ArgumentOutOfRangeException>());
            });
            Assert.That(Amount, Is.EqualTo(1));
        }

        [Test]
        public void TheWholeStockCanBeTaken()
        {
            // 0.1 + 0.2 - 0.3 is not exactly 0
            _location.AddToStock(_material, 0.1, Unit.Kilogram);
            _location.AddToStock(_material, 0.7, Unit.Kilogram);
            Assert.That(_location.TakeFromStock(_material, 0.8, Unit.Kilogram, false), Is.Not.Null);
            Assert.That(Amount, Is.Zero.Within(Tolerance));
        }

        [Test]
        public void UnknownMaterial()
        {
            Storage3dItem withoutMaterial = new();
            Assert.Multiple(() =>
            {
                Assert.That(_location.TakeFromStock(_material, 1, Unit.Gram, false), Is.Null);
                Assert.That(_location.TakeFromStock(_material, 1, Unit.Gram, calculationId: null), Is.Null);
                Assert.That(_storage.TakeFromStock(_location, _material, 1, Unit.Gram, false), Is.False);
                Assert.That(_storage.TakeFromStock(_location, _material, 1, Unit.Gram, calculationId: null), Is.Null);
                Assert.That(_location.AddToStock(withoutMaterial, 1, Unit.Gram), Is.Null);
                Assert.That(_location.TakeFromStock(withoutMaterial, 1, Unit.Gram), Is.Null);
                Assert.That(_storage.TakeFromStock(_location, withoutMaterial, 1, Unit.Gram), Is.False);
                Assert.That(() => _location.TakeFromStock(withoutMaterial, 1, Unit.Gram, true), Throws.InstanceOf<ArgumentOutOfRangeException>());
                Assert.That(() => _storage.TakeFromStock(_location, withoutMaterial, 1, Unit.Gram, true), Throws.InstanceOf<ArgumentOutOfRangeException>());
            });
        }

        [Test]
        public void UpdateStockAmount()
        {
            Storage3dItem first = (Storage3dItem)_location.CreateStockItem(_material, 1);
            Storage3dItem second = (Storage3dItem)_storage.CreateStockItem(_location, new Material3d(), 1000, Unit.Gram);
            Assert.Multiple(() =>
            {
                Assert.That(_location.UpdateStockAmount(first, 0.5)?.Amount, Is.EqualTo(0.5));
                Assert.That(_location.UpdateStockAmount(first, -0.25)?.Amount, Is.EqualTo(-0.25));
                Assert.That(_location.UpdateStockAmount(first, 0), Is.Null);
                Assert.That(_storage.UpdateStockAmount(_location, second, 0.5), Is.True);
                Assert.That(_storage.UpdateStockAmount(_location, second, -0.25), Is.True);
                Assert.That(_storage.UpdateStockAmount(_location, second, -5), Is.False);
                Assert.That(_storage.UpdateStockAmount(_location, second, 0), Is.False);
            });
            Assert.That(_location.Items.Select(item => item.Amount), Is.All.EqualTo(1.25).Within(Tolerance));
            Assert.That(_location.Items, Has.Count.EqualTo(2));
        }
    }
}
