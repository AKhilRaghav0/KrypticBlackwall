using WolvenKit.RED4.Types;
using CP2077SaveEditor.Utils;
namespace CP2077SaveEditor;

// Changing what is installed in V's body, including the cyberdeck.
public partial class Engine
{
    const string DeckArea = "SystemReplacementCW";

    // Sandevistans, Berserks and the Chrome Compressor share the slot but hold no quickhacks.
    static bool IsDeck(string name) => name != null && !name.Contains("Sandevistan") && !name.Contains("Berserk") && !name.Contains("Chrome Compressor");

    public object Cyberware() => new CyberwareHelper(Save).GetCyberwareAreas().Select(area => new
    {
        area = area.AreaType.ToString(),
        slots = area.EquipSlots.Select(s => new
        {
            id = ((ulong)s.ItemID.Id).ToString(),
            name = (ulong)s.ItemID.Id == 0 ? "" : ResourceHelper.DisplayNames.GetValueOrDefault((ulong)s.ItemID.Id) ?? "Unknown"
        }).ToList()
    }).ToList();

    // Creates the item and puts it in the slot. The source save is read again so a deck's program slots can be copied over.
    public string Install(string areaName, int index, ulong id, string source)
    {
        var helper = new CyberwareHelper(Save);
        var area = helper.GetCyberwareAreas().FirstOrDefault(a => a.AreaType.ToString() == areaName) ?? throw new Exception("No such body slot: " + areaName);
        if (index < 0 || index >= area.EquipSlots.Count) throw new Exception("No such slot in " + areaName);
        if (CyberwareHelper.GetArea((TweakDBID)id) != areaName || !ResourceHelper.ItemClasses.TryGetValue(id, out var record))
            throw new Exception("That item does not fit " + areaName);

        var item = Save.CreateItem((TweakDBID)id, record, 1);
        Save.GetInventory(1).Items.Add(item);
        Save.SetMaxTier(Save.GetStatsFromItemId(item.ItemInfo.ItemId) ?? Save.CreateStatData(item.ItemInfo.ItemId));

        if (areaName == DeckArea && IsDeck(ResourceHelper.DisplayNames.GetValueOrDefault(id)))
        {
            var old = Load(source);
            var worn = old.Save.GetEquippedItems().Where(kv => kv.Value == DeckArea).Select(kv => kv.Key).FirstOrDefault();
            var deck = worn == null ? null : old.Save.GetInventory(1).Items.FirstOrDefault(i => (ulong)i.ItemInfo.ItemId.Id == (ulong)worn.Id && i.ItemInfo.ItemId.RngSeed == worn.RngSeed);
            if (deck?.ItemSlotPart != null && IsDeck(ResourceHelper.DisplayNames.GetValueOrDefault((ulong)worn.Id)))
            {
                var root = deck.ItemSlotPart;
                root.ItemInfo.ItemId.RngSeed = Save.CreateUniqueSeed();
                foreach (var child in root.Children) child.ItemInfo.ItemId.RngSeed = Save.CreateUniqueSeed();
                item.ItemSlotPart = root;
            }
        }
        helper.Equip(area.EquipSlots[index], item);
        return "installed " + (ResourceHelper.DisplayNames.GetValueOrDefault(id) ?? id.ToString());
    }
}
