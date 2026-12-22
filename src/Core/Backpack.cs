using CP2077SaveEditor.Utils;
using WolvenKit.RED4.Save;
using WolvenKit.RED4.Save.Classes;
namespace CP2077SaveEditor;

// What V already carries (remove, stash, change the amount) and the relationship flags.
public partial class Engine
{
    static string KeyOf(ItemData i) => $"{(ulong)i.ItemInfo.ItemId.Id}:{i.ItemInfo.ItemId.RngSeed}";

    // Money, quest items and anything being worn are left out, so they can't be removed by accident.
    IEnumerable<(ItemData item, string name, string type)> Loose()
    {
        var worn = Save.GetEquippedItems().Keys.Select(k => $"{(ulong)k.Id}:{k.RngSeed}").ToHashSet();
        foreach (var item in Save.GetInventory(1).Items)
        {
            var id = (ulong)item.ItemInfo.ItemId.Id;
            var name = ResourceHelper.DisplayNames.GetValueOrDefault(id);
            if (item.Flags != 0 || worn.Contains(KeyOf(item)) || id == Hash("Items.money") || !IsPlayerName(name)) continue;
            if (!ResourceHelper.ItemClasses.TryGetValue(id, out var record)) continue;
            yield return (item, name, record.Type);
        }
    }

    public object Backpack() => Loose().Select(x => new
    {
        key = KeyOf(x.item), x.name, x.type,
        quantity = x.item.IsQuantityOnly() ? (int)x.item.Quantity : 0,
        canStash = StashHelper.CanMoveToStash(x.item)
    }).OrderBy(x => x.type).ThenBy(x => x.name).ToList();

    ItemData Find(string key) => Loose().FirstOrDefault(x => KeyOf(x.item) == key).item ?? throw new Exception("That item is no longer in the inventory.");

    public string Remove(IEnumerable<string> keys)
    {
        var items = keys.Select(Find).ToList();
        foreach (var item in items) Save.GetInventory(1).Items.Remove(item);
        return $"items removed: {items.Count}";
    }

    public string Stash(IEnumerable<string> keys)
    {
        var items = keys.Select(Find).ToList();
        var stash = StashHelper.GetOrCreateStash(Save, out _) ?? throw new Exception("This save has no stash.");
        var (moved, _) = StashHelper.MoveToStash(Save, Save.GetInventory(1), stash, items);
        return $"items sent to the stash: {moved}";
    }

    public string SetQuantity(string key, int quantity)
    {
        var item = Find(key);
        if (!item.IsQuantityOnly()) throw new Exception("That item has no amount to change.");
        item.Quantity = (uint)Math.Clamp(quantity, 1, 100000);
        return $"amount set to {item.Quantity}";
    }

    static readonly string[] RelationshipFacts = { "sq030_judy_lover", "sq027_panam_lover", "sq029_river_lover", "sq028_kerry_lover", "sq032_johnny_friend" };

    public List<string> Relationships()
    {
        var on = Save.GetKnownFacts().Where(f => f.Value != 0).Select(f => (uint)f.FactName).ToHashSet();
        return RelationshipFacts.Where(name => Save.KnownFacts.Any(k => k.Value == name && on.Contains(k.Key))).ToList();
    }

    public string SetRelationship(string fact, bool on)
    {
        if (!RelationshipFacts.Contains(fact)) throw new Exception("Unknown relationship " + fact);
        Save.GetKnownFacts();
        if (!Save.SetFactByName(fact, on ? 1u : 0u)) throw new Exception("Could not set " + fact);
        return $"{fact} = {(on ? 1 : 0)}";
    }
}
