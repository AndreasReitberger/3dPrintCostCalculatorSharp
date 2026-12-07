// The library itself still has to use the obsolete Calculation3d until it is removed (#298).
#pragma warning disable CS0618
#if SQL
using AndreasReitberger.Print3d.SQLite.Events;
using AndreasReitberger.Print3d.SQLite.Settings;

namespace AndreasReitberger.Print3d.SQLite.SourceGenerator
#else
using AndreasReitberger.Print3d.Core.Events;
namespace AndreasReitberger.Print3d.Core.SourceGenerator
#endif
{
#if SQL
    [JsonSerializable(typeof(CalculationChangedDatabaseEventArgs))]
    [JsonSerializable(typeof(Calculation3dEnhancedChangedDatabaseEventArgs))]
    [JsonSerializable(typeof(CustomersChangedDatabaseEventArgs))]
    [JsonSerializable(typeof(DatabaseEventArgs))]
    [JsonSerializable(typeof(DatabaseSettingsKeyValuePair))]
    [JsonSerializable(typeof(FilesChangedDatabaseEventArgs))]
    [JsonSerializable(typeof(HourlyMachineRatesChangedDatabaseEventArgs))]
    [JsonSerializable(typeof(MaterialsChangedDatabaseEventArgs))]
    [JsonSerializable(typeof(PrintersChangedDatabaseEventArgs))]
    [JsonSerializable(typeof(WorkstepsChangedDatabaseEventArgs))]
#endif
    [JsonSerializable(typeof(CalculatorEventArgs))]
    [JsonSerializable(typeof(MaterialChangedEventArgs))]
    [JsonSerializable(typeof(PrinterChangedEventArgs))]
    [JsonSerializable(typeof(Address))]
    [JsonSerializable(typeof(Calculation3d))]
    [JsonSerializable(typeof(Calculation3dEnhanced))]
    [JsonSerializable(typeof(Calculation3dProfile))]
    [JsonSerializable(typeof(CalculationAttribute))]
    [JsonSerializable(typeof(CalculationProcedureAttribute))]
    [JsonSerializable(typeof(CalculationProcedureParameter))]
    [JsonSerializable(typeof(CalculationProcedureParameterAddition))]
    [JsonSerializable(typeof(ContactPerson))]
    [JsonSerializable(typeof(CustomAddition))]
    [JsonSerializable(typeof(Customer3d))]
    [JsonSerializable(typeof(Email))]
    [JsonSerializable(typeof(File3d))]
    [JsonSerializable(typeof(File3dUsage))]
    [JsonSerializable(typeof(File3dWeight))]
    [JsonSerializable(typeof(Gcode))]
    [JsonSerializable(typeof(HourlyMachineRate))]
    [JsonSerializable(typeof(Item3d))]
    [JsonSerializable(typeof(Item3dUsage))]
    [JsonSerializable(typeof(Maintenance3d))]
    [JsonSerializable(typeof(Manufacturer))]
    [JsonSerializable(typeof(Material3d))]
    [JsonSerializable(typeof(Material3dAttribute))]
    [JsonSerializable(typeof(Material3dColor))]
    [JsonSerializable(typeof(Material3dProcedureAttribute))]
    [JsonSerializable(typeof(Material3dType))]
    [JsonSerializable(typeof(Material3dUsage))]
    [JsonSerializable(typeof(PhoneNumber))]
    [JsonSerializable(typeof(Print3dInfo))]
    [JsonSerializable(typeof(Printer3d))]
    [JsonSerializable(typeof(Printer3dAttribute))]
    [JsonSerializable(typeof(Printer3dSlicerConfig))]
    [JsonSerializable(typeof(PrintFileProcessingInfo))]
    [JsonSerializable(typeof(ProcedureAddition))]
    [JsonSerializable(typeof(ProcedureCalculationParameter))]
    [JsonSerializable(typeof(ProcedureSpecificAddition))]
    [JsonSerializable(typeof(Slicer3d))]
    [JsonSerializable(typeof(Slicer3dCommand))]
    [JsonSerializable(typeof(Sparepart))]
    [JsonSerializable(typeof(Storage3d))]
    [JsonSerializable(typeof(Storage3dItem))]
    [JsonSerializable(typeof(Storage3dLocation))]
    [JsonSerializable(typeof(Storage3dTransaction))]
    [JsonSerializable(typeof(Supplier))]
    [JsonSerializable(typeof(Workstep))]
    [JsonSerializable(typeof(WorkstepCategory))]
    [JsonSerializable(typeof(WorkstepUsage))]
    [JsonSerializable(typeof(WorkstepUsageParameter))]
#if SQL
    [JsonSourceGenerationOptions(WriteIndented = true)]
#else
    // The Core models use interface types. Read and write them as their model classes (#284).
    [JsonSourceGenerationOptions(WriteIndented = true, Converters = new Type[]
    {
        typeof(InterfaceJsonConverter<IAddress, Address>),
        typeof(InterfaceJsonConverter<ICalculationAttribute, CalculationAttribute>),
        typeof(InterfaceJsonConverter<ICalculationProcedureAttribute, CalculationProcedureAttribute>),
        typeof(InterfaceJsonConverter<ICalculationProcedureParameter, CalculationProcedureParameter>),
        typeof(InterfaceJsonConverter<ICalculationProcedureParameterAddition, CalculationProcedureParameterAddition>),
        typeof(InterfaceJsonConverter<ICustomAddition, CustomAddition>),
        typeof(InterfaceJsonConverter<ICustomer3d, Customer3d>),
        typeof(InterfaceJsonConverter<IEmail, Email>),
        typeof(InterfaceJsonConverter<IFile3d, File3d>),
        typeof(InterfaceJsonConverter<IFile3dUsage, File3dUsage>),
        typeof(InterfaceJsonConverter<IFile3dWeight, File3dWeight>),
        typeof(InterfaceJsonConverter<IHourlyMachineRate, HourlyMachineRate>),
        typeof(InterfaceJsonConverter<IItem3d, Item3d>),
        typeof(InterfaceJsonConverter<IItem3dUsage, Item3dUsage>),
        typeof(InterfaceJsonConverter<IMaintenance3d, Maintenance3d>),
        typeof(InterfaceJsonConverter<IManufacturer, Manufacturer>),
        typeof(InterfaceJsonConverter<IMaterial3d, Material3d>),
        typeof(InterfaceJsonConverter<IMaterial3dAttribute, Material3dAttribute>),
        typeof(InterfaceJsonConverter<IMaterial3dColor, Material3dColor>),
        typeof(InterfaceJsonConverter<IMaterial3dProcedureAttribute, Material3dProcedureAttribute>),
        typeof(InterfaceJsonConverter<IMaterial3dType, Material3dType>),
        typeof(InterfaceJsonConverter<IMaterial3dUsage, Material3dUsage>),
        typeof(InterfaceJsonConverter<IPerson, ContactPerson>),
        typeof(InterfaceJsonConverter<IPhoneNumber, PhoneNumber>),
        typeof(InterfaceJsonConverter<IPrint3dInfo, Print3dInfo>),
        typeof(InterfaceJsonConverter<IPrinter3d, Printer3d>),
        typeof(InterfaceJsonConverter<IPrinter3dAttribute, Printer3dAttribute>),
        typeof(InterfaceJsonConverter<IPrinter3dSlicerConfig, Printer3dSlicerConfig>),
        typeof(InterfaceJsonConverter<IProcedureAddition, ProcedureAddition>),
        typeof(InterfaceJsonConverter<IProcedureCalculationParameter, ProcedureCalculationParameter>),
        typeof(InterfaceJsonConverter<ISlicer3d, Slicer3d>),
        typeof(InterfaceJsonConverter<ISparepart, Sparepart>),
        typeof(InterfaceJsonConverter<IStorage3dItem, Storage3dItem>),
        typeof(InterfaceJsonConverter<IStorage3dLocation, Storage3dLocation>),
        typeof(InterfaceJsonConverter<IStorage3dTransaction, Storage3dTransaction>),
        typeof(InterfaceJsonConverter<IWorkstep, Workstep>),
        typeof(InterfaceJsonConverter<IWorkstepCategory, WorkstepCategory>),
        typeof(InterfaceJsonConverter<IWorkstepUsage, WorkstepUsage>),
        typeof(InterfaceJsonConverter<IWorkstepUsageParameter, WorkstepUsageParameter>),
    })]
#endif
    internal partial class SourceGenerationContext : JsonSerializerContext
    {
        /*
        public SourceGenerationContext(JsonSerializerOptions? options) : base(options)
        {

        }
        */
    }
}