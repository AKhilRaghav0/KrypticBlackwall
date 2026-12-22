using System.Text.Json;
using WolvenKit.RED4.Archive.Buffer;
using WolvenKit.RED4.Types;
using CP2077SaveEditor.Utils;
using static WolvenKit.RED4.Types.Enums;
namespace CP2077SaveEditor;

// One-time actions and stat edits used by the app.
public partial class Engine
{
    ModifiersBuffer PlayerModifiers => Save.GetStatsFromEntityId(1)?.ModifiersBuffer?.Data as ModifiersBuffer
        ?? throw new Exception("This save has no player stat data");

    IEnumerable<gameConstantStatModifierData_Deprecated> Additive(gamedataStatType t) => PlayerModifiers.Entries
        .OfType<gameConstantStatModifierData_Deprecated>().Where(m => m.StatType == t && m.ModifierType == gameStatModifierType.Additive);

    public float GetBoost(string stat) => (float?)Additive(Enum.Parse<gamedataStatType>(stat)).FirstOrDefault()?.Value ?? 0;

    // 0 removes the boost.
    public void SetBoost(string stat, float value)
    {
        var t = Enum.Parse<gamedataStatType>(stat);
        if (value == 0) { foreach (var m in Additive(t).ToList()) PlayerModifiers.Entries.Remove(m); return; }
        Save.SetConstantStat(t, value, Save.GetStatsFromEntityId(1));
    }

    public uint Money => Save.GetInventory(1).Items.FirstOrDefault(x => (ulong)x.ItemInfo.ItemId.Id == Hash("Items.money"))?.Quantity ?? 0;

    static readonly string[] IconicGuns = { "Skippy","Malorian Arms 3516","Divided We Stand","Pride","Dying Night","Lizzie","Chaos","Amnesty","Archangel","Comrade's Hammer","Satori","Byakko","Tsumetogi","Jinchu-maru","Scalpel","Errata","Black Unicorn","Cocktail Stick","Sir John Phallustiff","Breakthrough","Overwatch","Widow Maker","The Headsman","Ba Xing Chong","Guts","Doom Doom","Genjiroh","Yinglong","Fenrir","Buzzsaw","Problem Solver","Ol' Reliable","Her Majesty","Rook","Ogou","Borzaya","Pariah","Apparition","Kongou","Death and Taxes","Plan B","Seraph","La Chingona Dorada","Bloody Maria","Sovereign","Psalm 11:6","Wild Dog","Crash","O'Five","Mox","Sparky","Ashura","Carmen" };
    static readonly string[] Tiers = { "Common","CommonPlus","Uncommon","UncommonPlus","Rare","RarePlus","Epic","EpicPlus","Legendary","LegendaryPlus","LegendaryPlusPlus" };

    public string AddIconicWeapons()
    {
        var inv = Save.GetInventory(1); int added = 0;
        var owned = inv.Items.Select(i => ResourceHelper.DisplayNames.GetValueOrDefault((ulong)i.ItemInfo.ItemId.Id)).Where(n => n != null).ToHashSet();
        foreach (var name in IconicGuns.Where(n => !owned.Contains(n)))
        {
            var best = ResourceHelper.ItemClasses.Where(kv => kv.Value.Type == "Weapon" && ResourceHelper.DisplayNames.GetValueOrDefault(kv.Key) == name)
                .OrderByDescending(kv => Array.IndexOf(Tiers, kv.Value.Quality)).ThenBy(kv => kv.Key).ToList();
            if (best.Count == 0) continue;
            var item = Save.CreateItem((TweakDBID)best[0].Key, best[0].Value, 1); inv.Items.Add(item); added++;
            Save.SetMaxTier(Save.GetStatsFromItemId(item.ItemInfo.ItemId) ?? Save.CreateStatData(item.ItemInfo.ItemId));
        }
        return $"iconic weapons added: {added}";
    }

    public string BigMagazines()
    {
        int n = 0;
        foreach (var i in Save.GetInventory(1).Items)
        {
            if (!ResourceHelper.ItemClasses.TryGetValue((ulong)i.ItemInfo.ItemId.Id, out var r) || r.Type != "Weapon") continue;
            var sd = Save.GetStatsFromItemId(i.ItemInfo.ItemId); if (sd?.ModifiersBuffer?.Data == null) continue;
            Save.SetConstantStat(gamedataStatType.MagazineCapacity, 9999, sd); n++;
        }
        return $"9999 magazine on {n} weapons";
    }

    public string GiveMaterials()
    {
        foreach (var m in new[] { "CommonMaterial1","UncommonMaterial1","RareMaterial1","EpicMaterial1","LegendaryMaterial1","QuickHackUncommonMaterial1","QuickHackRareMaterial1","QuickHackEpicMaterial1","QuickHackLegendaryMaterial1" })
        {
            var hash = Hash("Items." + m);
            var have = Save.GetInventory(1).Items.FirstOrDefault(x => (ulong)x.ItemInfo.ItemId.Id == hash);
            if (have == null) Give("Items." + m, 10000, false); else if (have.Quantity < 10000) have.Quantity = 10000;
        }
        return "crafting materials topped up to 10000";
    }

    static List<T> Resource<T>(string file) => JsonSerializer.Deserialize<List<T>>(File.ReadAllText(System.IO.Path.Combine(AppContext.BaseDirectory, "Resources", file)));

    public string UnlockVehicles()
    {
        var garage = Save.GetPSDataContainer().Entries.Select(x => x.Data).OfType<vehicleGarageComponentPS>().FirstOrDefault()
            ?? throw new Exception("No garage data. Unlock one vehicle in game first.");
        garage.UnlockedVehicleArray ??= new();
        var have = garage.UnlockedVehicleArray.Select(x => (ulong)x.VehicleID.RecordID).ToHashSet(); int n = 0;
        foreach (var v in Resource<string>("Vehicles.json"))
            if (have.Add((ulong)(TweakDBID)v)) { garage.UnlockedVehicleArray.Add(new vehicleUnlockedVehicle { VehicleID = new vehicleGarageVehicleID { RecordID = v } }); n++; }
        return $"vehicles unlocked: {n} new, {garage.UnlockedVehicleArray.Count} total";
    }

    public string UnlockFastTravel()
    {
        var fts = Save.GetScriptableSystem<FastTravelSystem>() ?? throw new Exception("No fast travel data in this save");
        var known = fts.FastTravelNodes.Select(x => (ulong)x.Chunk.PointRecord).ToHashSet(); int n = 0;
        foreach (var p in Resource<FastTravelRecord>("FastTravel.json"))
            if (known.Add((ulong)(TweakDBID)p.PointRecord)) { fts.FastTravelNodes.Add(new gameFastTravelPointData { MarkerRef = p.MarkerRef, PointRecord = p.PointRecord }); n++; }
        return $"fast travel points added: {n}";
    }

    // Programs the deck picker offers (one record each, the ones tested in game).
    public static readonly (string name, ulong id)[] Programs = {
        ("Blackwall Gateway",114529655340), ("Synapse Burnout",113451737399), ("Contagion",115040252815), ("Cyberpsychosis",104138494025),
        ("System Collapse",134671028549), ("Suicide",105647499660), ("Memory Wipe",118604299401), ("Overheat",108763463686),
        ("Short Circuit",121477967046), ("Ping",92731063675), ("Reboot Optics",98470594838), ("Sonic Shock",116667731145),
        ("Weapon Glitch",148188659853), ("Cripple Movement",164176547531), ("Cyberware Malfunction",142858143789),
        ("Detonate Grenade",135798954166), ("Request Backup",122585441502) };

    public (string name, List<WolvenKit.RED4.Save.Classes.ItemSlotPart> slots) EquippedDeck()
    {
        var worn = Save.GetEquippedItems().Where(kv => kv.Value == "SystemReplacementCW").Select(kv => kv.Key).FirstOrDefault();
        if (worn == null) return (null, new());
        var deck = Save.GetInventory(1).Items.FirstOrDefault(i => (ulong)i.ItemInfo.ItemId.Id == (ulong)worn.Id && i.ItemInfo.ItemId.RngSeed == worn.RngSeed);
        var name = ResourceHelper.DisplayNames.GetValueOrDefault((ulong)worn.Id);
        return (name, IsDeck(name) ? deck?.ItemSlotPart?.Children?.ToList() ?? new() : new());
    }

    public void SetProgram(int slot, ulong id)
    {
        if (!Programs.Any(p => p.id == id)) throw new Exception("Unknown program " + id);
        var s = EquippedDeck().slots[slot];
        s.ItemInfo.ItemId.Id = (TweakDBID)id; s.ItemInfo.ItemId.RngSeed = Save.CreateUniqueSeed();
    }
}
