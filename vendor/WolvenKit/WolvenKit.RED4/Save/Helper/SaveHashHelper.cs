// Modified 2026-11 for CyberCAT-SimpleGUI (https://github.com/Deweh/CyberCAT-SimpleGUI): stat types unknown to the generated enum are kept, so their buffers stay readable and are written back unchanged.
using WolvenKit.Common.FNV1A;
using WolvenKit.RED4.Types;

namespace WolvenKit.RED4.Save;

public class SaveHashHelper
{
    private static readonly Dictionary<ulong, Enums.gamedataStatType> s_gamedataStatTypeHashes = new();
    private static readonly Dictionary<Enums.gamedataStatType, ulong> s_gamedataStatTypeHashesReverse = new();

    private static readonly Dictionary<ulong, Type> s_classHashes = new();
    private static Dictionary<Type, ulong> s_classHashesReverse = new();


    private static void GenerateClassHashes()
    {
        foreach (var redType in RedReflection.GetTypes())
        {
            s_classHashes.Add(FNV1A64HashAlgorithm.HashString(redType.Key), redType.Value);
        }

        s_classHashesReverse = s_classHashes.ToDictionary(x => x.Value, x => x.Key);
    }

    public static Type? GetTypeFromHash(ulong hash)
    {
        if (s_classHashes.Count == 0)
        {
            GenerateClassHashes();
        }

        return s_classHashes.TryGetValue(hash, out var result) ? result : null;
    }

    public static ulong GetHashFromType(Type type)
    {
        if (s_classHashesReverse.Count == 0)
        {
            GenerateClassHashes();
        }

        return s_classHashesReverse[type];
    }

    public static ExtendedPropertyInfo? GetPropertyInfo(Type clsType, ulong propHash)
    {
        var typeInfo = RedReflection.GetTypeInfo(clsType);
        foreach (var propertyInfo in typeInfo.PropertyInfos)
        {
            if (string.IsNullOrEmpty(propertyInfo.RedName))
            {
                continue;
            }

            if (FNV1A64HashAlgorithm.HashString(propertyInfo.RedName) == propHash)
            {
                return propertyInfo;
            }
        }

        if (typeInfo.BaseType != null && typeInfo.BaseType != typeof(RedBaseClass))
        {
            return GetPropertyInfo(typeInfo.BaseType, propHash);
        }

        return null;
    }

    public static ulong GetRedTypeHash(ExtendedPropertyInfo propertyInfo) =>
        FNV1A64HashAlgorithm.HashString(RedReflection.GetRedTypeFromCSType(propertyInfo.Type, propertyInfo.Flags));

    private static void EnsureStatTypeHashes()
    {
        if (s_gamedataStatTypeHashes.Count != 0)
        {
            return;
        }

        foreach (var option in Enum.GetValues<Enums.gamedataStatType>())
        {
            var tmpHash = FNV1A64HashAlgorithm.HashString(option.ToString());

            s_gamedataStatTypeHashes.Add(tmpHash, option);
            s_gamedataStatTypeHashesReverse.Add(option, tmpHash);
        }
    }

    /// <summary>
    /// Stat types unknown to the generated enum (added by a newer game version or a mod) get an unused enum value,
    /// and their hash is remembered, so they are written back unchanged instead of making the whole buffer unreadable.
    /// </summary>
    public static Enums.gamedataStatType GetStatType(ulong hash)
    {
        lock (s_gamedataStatTypeHashes)
        {
            EnsureStatTypeHashes();

            if (s_gamedataStatTypeHashes.TryGetValue(hash, out var result))
            {
                return result;
            }

            var enumInfo = RedReflection.GetEnumTypeInfo(typeof(Enums.gamedataStatType));

            // A stat type the save named elsewhere (see Red4Reader.ReadCEnum), matched by the hash of its name
            string? redName;
            lock (enumInfo.RedNames)
            {
                redName = enumInfo.RedNames.Keys.FirstOrDefault(x => FNV1A64HashAlgorithm.HashString(x) == hash);
            }

            var csName = enumInfo.AddDynamicValue(redName ?? $"<stat hash {hash:x16}>") ?? throw new ArgumentOutOfRangeException(nameof(hash));
            result = Enum.Parse<Enums.gamedataStatType>(csName);

            s_gamedataStatTypeHashes[hash] = result;
            s_gamedataStatTypeHashesReverse[result] = hash;

            return result;
        }
    }

    public static ulong GetStatHash(Enums.gamedataStatType value)
    {
        lock (s_gamedataStatTypeHashes)
        {
            EnsureStatTypeHashes();

            if (s_gamedataStatTypeHashesReverse.TryGetValue(value, out var result))
            {
                return result;
            }

            // A stat type first seen by name in the save, hashed like the generated ones
            var enumInfo = RedReflection.GetEnumTypeInfo(typeof(Enums.gamedataStatType));
            string? redName;
            lock (enumInfo.RedNames)
            {
                redName = enumInfo.RedNames.FirstOrDefault(x => x.Value == value.ToString()).Key;
            }
            if (redName == null || redName.StartsWith("<stat hash "))
            {
                throw new ArgumentOutOfRangeException(nameof(value));
            }

            result = FNV1A64HashAlgorithm.HashString(redName);
            s_gamedataStatTypeHashes[result] = value;
            s_gamedataStatTypeHashesReverse[value] = result;

            return result;
        }
    }
}