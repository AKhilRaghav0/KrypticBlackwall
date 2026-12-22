using WolvenKit.RED4.Archive.Buffer;
using System.Text.Json;
using WolvenKit.RED4.Save; using WolvenKit.RED4.Save.IO; using WolvenKit.RED4.Types;
using CP2077SaveEditor.Utils;
using static WolvenKit.RED4.Types.Enums;
namespace CP2077SaveEditor;


public partial class Engine
{
    public SaveFileHelper Save;
    public string Path;
    public static List<PerkRecord> Perks => ResourceHelper.Perks;

    public static Engine Load(string savDat)
    {
        using var fs = File.OpenRead(savDat); using var r = new CyberpunkSaveReader(fs);
        var st = r.ReadFile(out var f);
        if (st != EFileReadErrorCodes.NoError) throw new Exception("Cannot read save: " + st);
        var h = new SaveFileHelper { SaveFile = f };
        var meta = System.IO.Path.Combine(System.IO.Path.GetDirectoryName(savDat), "metadata.9.json");
        if (File.Exists(meta)) h.Metadata = File.ReadAllBytes(meta);
        return new Engine { Save = h, Path = savDat };
    }

    public PlayerDevelopmentData Dev => Save.GetPlayerDevelopmentData();
    public PerkHelper PerkHelperObj => new PerkHelper(Dev);

    public int PerkLevel(PerkRecord p) => Dev.AttributesData.SelectMany(a => a.UnlockedPerks).Where(x => x.Type.ToString() == p.Type).Select(x => (int)x.CurrLevel).DefaultIfEmpty(0).Max();

    public IEnumerable<(PerkRecord p, int level)> Missing(string attribute = null) =>
        Perks.Where(p => attribute == null || p.Attribute == attribute).Select(p => (p, PerkLevel(p))).Where(t => t.Item2 < t.p.MaxLevel);

    // Gives every perk its max level without taking points (points left as they are).
    public int MaxPerks(string attribute = null)
    {
        var ph = PerkHelperObj; int n = 0;
        foreach (var (p, _) in Missing(attribute).ToList())
            if (ph.SetLevel(p, p.MaxLevel, false)) n++;
        return n;
    }

    public byte[] Serialize() => Save.Serialize();

    static ulong Hash(string n) => (ulong)(TweakDBID)n;

    // Same as typing "give <record> <qty>" in a console: stacks onto an existing item or creates it in V's inventory.
    public string Give(string record, uint qty, bool maxTier)
    {
        var hash = Hash(record);
        if (!ResourceHelper.ItemClasses.TryGetValue(hash, out var rec)) throw new Exception("Unknown item record " + record);
        var inv = Save.GetInventory(1);
        var existing = inv.Items.FirstOrDefault(x => (ulong)x.ItemInfo.ItemId.Id == hash);
        if (existing != null && rec.Type is "General" or "Consumable" or "Part" or "ItemRecipe") { existing.Quantity += qty; return $"{record}: stacked, now {existing.Quantity}"; }
        var item = Save.CreateItem((TweakDBID)hash, rec, qty);
        inv.Items.Add(item);
        var note = "created";
        if (maxTier) { var sd = Save.GetStatsFromItemId(item.ItemInfo.ItemId) ?? Save.CreateStatData(item.ItemInfo.ItemId); note += Save.SetMaxTier(sd) ? ", set to Tier 5++" : ", already max tier"; }
        return $"{record}: {note}";
    }

    // Raises the five skills and (optionally) level / street cred, like the original editor's Player Stats tab.
    public string SetSkills(int level)
    {
        var map = new Dictionary<gamedataProficiencyType, gamedataStatType> {
            {gamedataProficiencyType.CoolSkill, gamedataStatType.CoolSkill}, {gamedataProficiencyType.IntelligenceSkill, gamedataStatType.IntelligenceSkill},
            {gamedataProficiencyType.ReflexesSkill, gamedataStatType.ReflexesSkill}, {gamedataProficiencyType.StrengthSkill, gamedataStatType.StrengthSkill},
            {gamedataProficiencyType.TechnicalAbilitySkill, gamedataStatType.TechnicalAbilitySkill} };
        var stats = Save.GetStatsFromEntityId(1);
        if (stats == null) throw new Exception("Player stats not found in this save");
        if (stats.ForcedModifiersBuffer?.Data is not ModifiersBuffer buf) { buf = new ModifiersBuffer(); stats.ForcedModifiersBuffer = new DataBuffer { Data = buf }; }
        var done = new List<string>();
        foreach (var pr in Dev.Proficiencies)
            if (map.TryGetValue(pr.Type, out var st)) {
                pr.CurrentLevel = level; pr.CurrentExp = 0;
                var c = buf.Entries.FirstOrDefault(x => x.StatType == st) as gameConstantStatModifierData_Deprecated;
                if (c == null) { c = new gameConstantStatModifierData_Deprecated { StatType = st, ModifierType = gameStatModifierType.Additive, Value = 1 }; buf.Entries.Add(c); }
                c.Value = (CFloat)(float)level; done.Add(pr.Type.ToString());
            }
        return "skills set to " + level + ": " + string.Join(", ", done);
    }

    // Tier 5++ on everything V carries that has upgrade data.
    public string UpgradeAll()
    {
        int up = 0, max = 0, none = 0;
        foreach (var it in Save.GetInventory(1).Items)
        {
            if (!ResourceHelper.ItemClasses.TryGetValue((ulong)it.ItemInfo.ItemId.Id, out var rec) || rec.Type is not ("Weapon" or "Clothing" or "Cyberware")) continue;
            var sd = Save.GetStatsFromItemId(it.ItemInfo.ItemId); if (sd == null) { none++; continue; }
            if (Save.SetMaxTier(sd)) up++; else max++;
        }
        return $"all gear: {up} set to Tier 5++, {max} already max, {none} without stat data";
    }

    public string SetMoney(uint amount)
    {
        var m = Save.GetInventory(1).Items.FirstOrDefault(x => (ulong)x.ItemInfo.ItemId.Id == Hash("Items.money"));
        if (m == null) throw new Exception("money item not found");
        var before = m.Quantity; m.Quantity = amount; return $"money {before} -> {amount}";
    }
}
