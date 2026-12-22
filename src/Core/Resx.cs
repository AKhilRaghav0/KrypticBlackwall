namespace CP2077SaveEditor.Properties;
// Replaces the WinForms resource class: reads the same JSON files from the Resources folder next to the app.
internal static class Resources
{
    private static string R(string n) => File.ReadAllText(Path.Combine(AppContext.BaseDirectory, "Resources", n + ".json"));
    public static string ItemClasses => R("ItemClasses");
    public static string FastTravel => R("FastTravel");
    public static string ModifierGroups => R("ModifierGroups");
    public static string DisplayNames => R("DisplayNames");
    public static string Perks => R("Perks");
    public static string Cyberware => R("Cyberware");
    public static string Vehicles => R("Vehicles");
    public static string Facts => R("Facts");
}
