// The library itself still has to use the obsolete Calculation3d until it is removed (#298).
#pragma warning disable CS0618
using CommunityToolkit.Mvvm.ComponentModel;

namespace AndreasReitberger.Print3d.SQLite.WorkstepAdditions
{
    [Table($"{nameof(WorkstepUsageCalculation3d)}s")]
    public partial class WorkstepUsageCalculation3d : ObservableObject, IWorkstepUsageCalculation3d
    {
        [ObservableProperty]
        [ForeignKey(typeof(WorkstepUsage))]
        public partial Guid WorkstepUsageId { get; set; }

        [ObservableProperty]
        [ForeignKey(typeof(Calculation3d))]
        public partial Guid CalculationId { get; set; }
    }
}
