using AndreasReitberger.Print3d.Enums;
using AndreasReitberger.Print3d.Interfaces;
using CommunityToolkit.Mvvm.ComponentModel;
using Newtonsoft.Json;
using System;

namespace AndreasReitberger.Print3d.ProcedureAdditions
{
    public partial class ProcedureCalculationParameter : ObservableObject, IProcedureCalculationParameter
    {
        #region Properties
        [ObservableProperty]
        public partial Guid Id { get; set; }

        [ObservableProperty]
        public partial string Name { get; set; } = string.Empty;

        [ObservableProperty]
        public partial string Description { get; set; } = string.Empty;

        [ObservableProperty]
        public partial ProcedureCalculationType Type { get; set; }

        [ObservableProperty]
        public partial double QuantityInPackage { get; set; } = 1;

        [ObservableProperty]
        public partial double AmountTakenForCalculation { get; set; } = 1;

        [ObservableProperty]
        public partial double Price { get; set; } = 0;

        partial void OnPriceChanged(double value)
        {
            // Without a wear factor there are no costs (JSON can't store the result of a division by zero)
            CalculatedCosts = WearFactor > 0 ? value / WearFactor : 0;
        }

        [ObservableProperty]
        public partial double WearFactor { get; set; } = 0;

        partial void OnWearFactorChanged(double value)
        {
            CalculatedCosts = value > 0 ? Price / value : 0;
        }

        [ObservableProperty]
        public partial double CalculatedCosts { get; set; }
        #endregion

        #region Ctor
        public ProcedureCalculationParameter()
        {
            Id = Guid.NewGuid();
        }
        #endregion

        #region Override

        public override string ToString() => JsonConvert.SerializeObject(this, Formatting.Indented);

        #endregion
    }
}
