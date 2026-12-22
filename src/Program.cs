using System.Text.Json;
using System.Text.Json.Nodes;
using CP2077SaveEditor;

// Commands:  items | saves <savesRoot> | info <saveDir> | apply <saveDir> <newDir> <changes.json>
// The last line of output starts with ##JSON## and holds the result.
var json = new JsonSerializerOptions { PropertyNamingPolicy = JsonNamingPolicy.CamelCase };
void Out(object o) => Console.WriteLine("\n##JSON##" + JsonSerializer.Serialize(o, json));

try
{
    switch (args.FirstOrDefault())
    {
        case "items" when args.Length == 1: Out(Engine.Catalog().ToList()); break;
        case "saves" when args.Length == 2: Out(Saves(args[1])); break;
        case "info" when args.Length == 2: Out(Info(args[1])); break;
        case "apply" when args.Length == 4: Out(Apply(args[1], args[2], args[3])); break;
        default: Console.Error.WriteLine("usage: saves <root> | info <dir> | apply <dir> <newdir> <changes.json>"); return 2;
    }
    return 0;
}
catch (Exception ex) { Out(new { error = ex.Message }); return 1; }

static object Saves(string root) => Directory.GetDirectories(root)
    .Where(d => File.Exists(Path.Combine(d, "sav.dat")))
    .OrderByDescending(d => File.GetLastWriteTimeUtc(Path.Combine(d, "sav.dat")))
    .Select(d =>
    {
        JsonNode m = null;
        try { m = JsonNode.Parse(File.ReadAllText(Path.Combine(d, "metadata.9.json")))["Data"]["metadata"]; } catch { }
        var shot = Path.Combine(d, "screenshot.png");
        return new { name = Path.GetFileName(d), path = d, modified = File.GetLastWriteTime(Path.Combine(d, "sav.dat")).ToString("d MMM, HH:mm"),
            lifePath = (string)m?["lifePath"] ?? "", level = (int?)(double?)m?["level"] ?? 0, streetCred = (int?)(double?)m?["streetCred"] ?? 0,
            hours = Math.Round(((double?)m?["playTime"] ?? 0) / 3600, 1), screenshot = File.Exists(shot) ? shot : null };
    }).ToList();

static object Info(string dir)
{
    var e = Engine.Load(Path.Combine(dir, "sav.dat"));
    var (deck, slots) = e.EquippedDeck();
    string[] stats = { "Health","Memory","Armor","MemoryRegenRateMult","DamageReduction","CanIgnoreStamina","QuickhacksCooldownReduction","CritChance","MaxSpeed","CarryCapacity","HasChargeJump","HasSuperheroFall","HasAutoReloader","HealthGeneralRegenRateMult","Humanity" };
    return new {
        money = e.Money, deck, character = e.Character(), cyberware = e.Cyberware(), backpack = e.Backpack(), stash = e.StashItems(), clock = e.TimeOfDay(), relationships = e.Relationships(), slots = slots.Select(s => ((ulong)s.ItemInfo.ItemId.Id).ToString()).ToList(),
        programs = Engine.Programs.Select(p => new { id = p.id.ToString(), p.name }).ToList(),
        stats = stats.ToDictionary(s => s, e.GetBoost) };
}

static object Apply(string dir, string outDir, string changesFile)
{
    if (Directory.Exists(outDir) || File.Exists(outDir)) throw new Exception("Target already exists; nothing was written.");
    var c = JsonNode.Parse(File.ReadAllText(changesFile)).AsObject();
    var source = Path.Combine(dir, "sav.dat");
    var e = Engine.Load(source);
    var log = new List<string>();
    bool On(string k) => (bool?)c["actions"]?[k] == true;

    // These name items as they were loaded, so they run before anything is added.
    string[] Keys(string k) => c[k]?.AsArray().Select(x => (string)x).ToArray() ?? Array.Empty<string>();
    foreach (var (key, v) in c["quantity"]?.AsObject() ?? new JsonObject()) log.Add(e.SetQuantity(key, (int)v));
    if (Keys("remove").Length > 0) log.Add(e.Remove(Keys("remove")));
    if (Keys("stash").Length > 0) log.Add(e.Stash(Keys("stash")));
    foreach (var (fact, v) in c["relationships"]?.AsObject() ?? new JsonObject()) log.Add(e.SetRelationship(fact, (bool)v));
    if (Keys("unstash").Length > 0) log.Add(e.TakeFromStash(Keys("unstash")));
    if (c["hour"] != null) log.Add(e.SetHour((int)c["hour"]));
    if (c["look"] != null) log.Add(e.CopyLook((string)c["look"]));
    if (On("perks")) log.Add($"perks maxed: {e.MaxPerks()}");
    if (On("skills")) log.Add(e.SetSkills(60));
    if (On("iconics")) log.Add(e.AddIconicWeapons());
    if (On("upgrade")) log.Add(e.UpgradeAll());
    if (On("magazines")) log.Add(e.BigMagazines());
    if (On("materials")) log.Add(e.GiveMaterials());
    if (On("vehicles")) log.Add(e.UnlockVehicles());
    if (On("fastTravel")) log.Add(e.UnlockFastTravel());
    if (c["money"] != null) log.Add(e.SetMoney((uint)c["money"]));
    var boosted = c["stats"]?.AsObject() ?? new JsonObject();
    foreach (var (stat, v) in boosted) e.SetBoost(stat, (float)v);
    if (boosted.Count > 0) log.Add($"stat values changed: {boosted.Count}");
    foreach (var w in c["cyberware"]?.AsArray() ?? new JsonArray()) log.Add(e.Install((string)w["area"], (int)w["slot"], ulong.Parse((string)w["id"]), source));
    foreach (var (slot, id) in c["slots"]?.AsObject() ?? new JsonObject()) { e.SetProgram(int.Parse(slot), ulong.Parse((string)id)); log.Add($"deck slot {int.Parse(slot) + 1} changed"); }
    var character = c["character"]?.AsObject() ?? new JsonObject();
    foreach (var (key, v) in character) e.SetCharacter(key, (int)v);
    if (character.Count > 0) log.Add($"character values changed: {character.Count}");
    foreach (var item in c["give"]?.AsArray() ?? new JsonArray()) log.Add(e.Spawn(ulong.Parse((string)item["id"]), (int)item["qty"]));
    if (log.Count == 0) throw new Exception("Nothing to change.");

    var bytes = e.Serialize();
    Directory.CreateDirectory(outDir);
    try
    {
        var target = Path.Combine(outDir, "sav.dat");
        File.WriteAllBytes(target, bytes);
        foreach (var n in new[] { "metadata.9.json", "screenshot.png" })
            if (File.Exists(Path.Combine(dir, n))) File.Copy(Path.Combine(dir, n), Path.Combine(outDir, n));
        Engine.Load(target);   // must read back cleanly
    }
    catch { Directory.Delete(outDir, true); throw; }
    return new { created = outDir, log };
}
