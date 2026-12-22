using WolvenKit.RED4.Archive.Buffer;
using WolvenKit.RED4.Types;
using CP2077SaveEditor.Utils;
using static WolvenKit.RED4.Types.Enums;
namespace CP2077SaveEditor;

// Level, street cred, attributes, points and the item spawner.
public partial class Engine
{
    static readonly string[] Attributes = { "Strength", "Reflexes", "TechnicalAbility", "Intelligence", "Cool" };

    public Dictionary<string, int> Character()
    {
        var d = new Dictionary<string, int>();
        foreach (var p in Dev.Proficiencies)
            if (p.Type.ToString() is "Level" or "StreetCred") d[p.Type.ToString()] = p.CurrentLevel;
        foreach (var a in Dev.Attributes)
            if (Attributes.Contains(a.AttributeName.ToString())) d[a.AttributeName.ToString()] = a.Value;
        foreach (var p in Dev.DevPoints) d["points:" + p.Type] = p.Unspent;
        return d;
    }

    ModifiersBuffer ForcedModifiers()
    {
        var stats = Save.GetStatsFromEntityId(1) ?? throw new Exception("Player stats not found in this save");
        if (stats.ForcedModifiersBuffer?.Data is not ModifiersBuffer buffer)
        {
            buffer = new ModifiersBuffer(); stats.ForcedModifiersBuffer = new DataBuffer { Data = buffer };
        }
        return buffer;
    }

    void Force(gamedataStatType type, int value)
    {
        var buffer = ForcedModifiers();
        if (buffer.Entries.FirstOrDefault(x => x.StatType == type) is not gameConstantStatModifierData_Deprecated stat)
        {
            stat = new gameConstantStatModifierData_Deprecated { StatType = type, ModifierType = gameStatModifierType.Additive, Value = 1 };
            buffer.Entries.Add(stat);
        }
        stat.Value = (CFloat)(float)value;
    }

    public void SetCharacter(string key, int value)
    {
        if (key.StartsWith("points:"))
        {
            var point = Dev.DevPoints.FirstOrDefault(p => p.Type.ToString() == key[7..]) ?? throw new Exception("Unknown point type " + key);
            point.Unspent = Math.Clamp(value, 0, 999);
        }
        else if (key is "Level" or "StreetCred")
        {
            value = Math.Clamp(value, 1, key == "Level" ? 60 : 50);
            var p = Dev.Proficiencies.FirstOrDefault(x => x.Type.ToString() == key) ?? throw new Exception(key + " not found");
            p.CurrentLevel = value; p.CurrentExp = 0;
            Force(Enum.Parse<gamedataStatType>(key), value);
        }
        else
        {
            if (!Attributes.Contains(key)) throw new Exception("Unknown attribute " + key);
            value = Math.Clamp(value, 3, 20);
            var a = Dev.Attributes.FirstOrDefault(x => x.AttributeName.ToString() == key) ?? throw new Exception(key + " not found");
            a.Value = value;
            Force(Enum.Parse<gamedataStatType>(key), value);
        }
    }

    static readonly string[] SpawnTypes = { "Weapon", "Clothing", "Cyberware", "Consumable", "Gadget", "WeaponMod", "Part", "General" };
    static readonly string[] Stackable = { "General", "Consumable", "Part" };

    // The game data also holds placeholders such as "!OBSOLETE".
    static bool IsPlayerName(string n) => !string.IsNullOrWhiteSpace(n) && !n.StartsWith('!') && !n.StartsWith('[') && !n.StartsWith('_')
        && !n.Contains("OBSOLETE", StringComparison.OrdinalIgnoreCase) && !n.Contains("DEPRECATED", StringComparison.OrdinalIgnoreCase);

    // Every named item, one entry per name, type and quality.
    public static IEnumerable<object> Catalog() => ResourceHelper.ItemClasses
        .Where(kv => SpawnTypes.Contains(kv.Value.Type) && IsPlayerName(ResourceHelper.DisplayNames.GetValueOrDefault(kv.Key)))
        .GroupBy(kv => (name: ResourceHelper.DisplayNames[kv.Key], kv.Value.Type, kv.Value.Quality))
        .OrderBy(g => g.Key.name, StringComparer.OrdinalIgnoreCase).ThenBy(g => Array.IndexOf(Tiers, g.Key.Quality))
        .Select(g => (object)new { id = g.Min(kv => kv.Key).ToString(), g.Key.name, type = g.Key.Type, quality = g.Key.Quality ?? "", area = ResourceHelper.CyberwareAreas.GetValueOrDefault(g.Min(kv => kv.Key)) ?? "" });

    public string Spawn(ulong id, int quantity)
    {
        if (!ResourceHelper.ItemClasses.TryGetValue(id, out var rec) || !SpawnTypes.Contains(rec.Type)) throw new Exception("Unknown item " + id);
        var name = ResourceHelper.DisplayNames.GetValueOrDefault(id) ?? id.ToString();
        var inv = Save.GetInventory(1);
        if (Stackable.Contains(rec.Type))
        {
            quantity = Math.Clamp(quantity, 1, 100000);
            var have = inv.Items.FirstOrDefault(x => (ulong)x.ItemInfo.ItemId.Id == id);
            if (have != null) have.Quantity += (uint)quantity; else inv.Items.Add(Save.CreateItem((TweakDBID)id, rec, (uint)quantity));
        }
        else
        {
            quantity = Math.Clamp(quantity, 1, 10);
            for (int i = 0; i < quantity; i++)
            {
                var item = Save.CreateItem((TweakDBID)id, rec, 1); inv.Items.Add(item);
                if (rec.Type is "Weapon" or "Clothing" or "Cyberware")
                    Save.SetMaxTier(Save.GetStatsFromItemId(item.ItemInfo.ItemId) ?? Save.CreateStatData(item.ItemInfo.ItemId));
            }
        }
        return $"added {quantity} × {name}";
    }
}
