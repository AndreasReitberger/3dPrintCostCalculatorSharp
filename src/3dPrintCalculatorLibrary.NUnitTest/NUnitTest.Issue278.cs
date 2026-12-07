using AndreasReitberger.Print3d.SQLite;
using NUnit.Framework;

namespace AndreasReitberger.NUnitTest
{
    /// <summary>
    /// #278: <c>UpdateAllDelegatesAsync</c> must run the registered delegates and complete.
    /// </summary>
    public class Issue278DelegatesTests
    {
        [Test]
        [CancelAfter(10000)]
        public async Task UpdateAllDelegatesRunsEveryDelegate()
        {
            DatabaseHandler handler = new();
            int calls = 0;
            handler.Delegates.Add(() => Interlocked.Increment(ref calls));
            handler.Delegates.Add(() => Interlocked.Increment(ref calls));

            Task update = handler.UpdateAllDelegatesAsync();
            Task finished = await Task.WhenAny(update, Task.Delay(TimeSpan.FromSeconds(5)));

            Assert.That(finished, Is.SameAs(update), "UpdateAllDelegatesAsync did not complete");
            Assert.That(calls, Is.EqualTo(2));
        }

        [Test]
        public async Task UpdateAllDelegatesWithoutDelegatesCompletes()
        {
            DatabaseHandler handler = new();
            await handler.UpdateAllDelegatesAsync();
            Assert.Pass();
        }
    }
}
