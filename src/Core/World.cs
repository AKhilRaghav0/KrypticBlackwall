using CP2077SaveEditor.Utils;
using WolvenKit.RED4.Save;
namespace CP2077SaveEditor;

// The clock, V's appearance and the stash.
public partial class Engine
{
    TimeSystemCore Clock()
    {
        static TimeSystemCore Find(IEnumerable<NodeEntry> nodes) =>
            nodes.Select(n => n.Value as TimeSystemCore ?? Find(n.Children)).FirstOrDefault(x => x != null);
        return Find(Save.SaveFile.Nodes);
    }

    /// Seconds into the current in-game day, or -1 when the save has no readable clock.
    public int TimeOfDay() => Clock() is { } c ? (int)((uint)c.CurrentGameTime % 86400) : -1;

    // Only ever forwards, to the next time the clock shows that hour, so nothing timed by a quest runs backwards.
    public string SetHour(int hour)
    {
        var clock = Clock() ?? throw new Exception("This save has no readable clock.");
        var now = (uint)clock.CurrentGameTime;
        var next = now / 86400 * 86400 + (uint)Math.Clamp(hour, 0, 23) * 3600;
        if (next <= now) next += 86400;
        clock.CurrentGameTime = next;
        return $"game clock moved to {hour:00}:00";
    }

    public string CopyLook(string otherSave)
    {
        var mine = Save.GetAppearanceContainer();
        var theirs = Load(System.IO.Path.Combine(otherSave, "sav.dat")).Save.GetAppearanceContainer();
        if (!(bool)mine.DataExists || !(bool)theirs.DataExists) throw new Exception("One of the saves has no appearance data.");
        if ((bool)mine.Preset.IsMale != (bool)theirs.Preset.IsMale) throw new Exception("The two saves use different body types, so the look can't be copied.");
        Save.SetAppearanceContainer(theirs);
        return "appearance copied from " + System.IO.Path.GetFileName(otherSave);
    }

    IEnumerable<WolvenKit.RED4.Save.Classes.SubInventory> Stashes() =>
        new[] { StashHelper.StashInventoryId, StashHelper.CarStashInventoryId }.Select(Save.GetInventory).Where(s => s != null);

    public object StashItems() => Stashes().SelectMany(s => s.Items).Select(item => new
    {
        key = KeyOf(item),
        name = ResourceHelper.DisplayNames.GetValueOrDefault((ulong)item.ItemInfo.ItemId.Id),
        type = ResourceHelper.ItemClasses.TryGetValue(item.ItemInfo.ItemId.Id, out var r) ? r.Type : "",
        quantity = item.IsQuantityOnly() ? (int)item.Quantity : 0,
        canStash = false
    }).Where(x => IsPlayerName(x.name)).OrderBy(x => x.type).ThenBy(x => x.name).ToList();

    public string TakeFromStash(IEnumerable<string> keys)
    {
        var wanted = keys.ToHashSet();
        var moved = 0;
        foreach (var stash in Stashes())
            moved += StashHelper.MoveToInventory(stash, Save.GetInventory(1), stash.Items.Where(i => wanted.Contains(KeyOf(i))).ToList());
        return $"items taken from the stash: {moved}";
    }
}
