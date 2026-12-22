// Modified 2026-10 for CyberCAT-SimpleGUI (https://github.com/Deweh/CyberCAT-SimpleGUI): unchanged entries are written back byte-for-byte.
// Modified 2026-11 for CyberCAT-SimpleGUI (https://github.com/Deweh/CyberCAT-SimpleGUI): properties added by script mods are kept instead of the whole entry being left unparsed.
using System.Reflection;
using System.Runtime.CompilerServices;
using System.Text;
using WolvenKit.Common.FNV1A;
using WolvenKit.RED4.IO;
using WolvenKit.RED4.Save.IO;
using WolvenKit.RED4.Types;
using Activator = System.Activator;

namespace WolvenKit.RED4.Save;

public class PS2Entry
{
    public ulong Id { get; set; }
    public RedBaseClass Data { get; set; }

    // The game writes default values and terminators that the writer omits, so unmodified
    // entries are written back with their original bytes
    internal byte[]? OriginalBuffer { get; set; }
    internal byte[]? OriginalSerialized { get; set; }
}

public class PersistencySystem2 : INodeData
{
    public List<uint> Ids { get; set; } = new();
    public uint Unk1 { get; set; }
    public List<PS2Entry> Entries { get; set; } = new();
}

public class UnknownRedClass : RedBaseClass
{
    public ulong Hash { get; set; } = 0;
    public byte[] Buffer { get; set; } = Array.Empty<byte>();
}

// A property the class doesn't define, usually a persistent field added by a script mod (redscript @addField).
// After is the property it followed, so it's written back in the same place.
public record RawProperty(ulong NameHash, ulong TypeHash, byte[] Value, string? After);

public static class RawProperties
{
    private static readonly ConditionalWeakTable<RedBaseClass, List<RawProperty>> s_properties = new();
    private static Dictionary<ulong, string>? s_redTypeNames;

    public static IReadOnlyList<RawProperty> Get(RedBaseClass instance) =>
        s_properties.TryGetValue(instance, out var list) ? list : Array.Empty<RawProperty>();

    internal static void Add(RedBaseClass instance, RawProperty property) =>
        s_properties.GetOrCreateValue(instance).Add(property);

    // Red type names by hash, for the types of unknown properties
    internal static string? GetRedTypeName(ulong hash)
    {
        if (s_redTypeNames == null)
        {
            var names = new Dictionary<ulong, string>();
            void AddName(string name) => names.TryAdd(FNV1A64HashAlgorithm.HashString(name), name);

            // Includes primitives. Rarer types (static arrays, arrays of arrays) are missing and read like mod-defined types.
            foreach (var redName in RedReflection.GetTypes().Keys)
            {
                AddName(redName);
                AddName("handle:" + redName);
                AddName("whandle:" + redName);
                AddName("array:" + redName);
                AddName("array:handle:" + redName);
                AddName("array:whandle:" + redName);
            }

            s_redTypeNames = names;
        }

        return s_redTypeNames.TryGetValue(hash, out var result) ? result : null;
    }
}

public class PersistencySystem2Reader : Red4Reader
{
    public PersistencySystem2Reader(Stream input) : base(input)
    {
    }

    public PersistencySystem2Reader(Stream input, Encoding encoding) : base(input, encoding)
    {
    }

    public PersistencySystem2Reader(Stream input, Encoding encoding, bool leaveOpen) : base(input, encoding, leaveOpen)
    {
    }

    public PersistencySystem2Reader(BinaryReader reader) : base(reader)
    {
    }

    public long Remaining => BaseStream.Length - BaseStream.Position;

    public override void ReadClass(RedBaseClass instance, uint size)
    {
        string? lastPropertyName = null;
        while (Remaining != 0)
        {
            var propNameHash = BaseReader.ReadUInt64();
            if (propNameHash == 0)
            {
                break;
            }

            var propertyInfo = SaveHashHelper.GetPropertyInfo(instance.GetType(), propNameHash);
            if (propertyInfo?.RedName == null)
            {
                var unknownTypeHash = BaseReader.ReadUInt64();
                var start = BaseStream.Position;
                SkipValue(unknownTypeHash);

                var length = (int)(BaseStream.Position - start);
                BaseStream.Position = start;
                RawProperties.Add(instance, new RawProperty(propNameHash, unknownTypeHash, BaseReader.ReadBytes(length), lastPropertyName));
                continue;
            }

            var redTypeHash = SaveHashHelper.GetRedTypeHash(propertyInfo);
            var propTypeHash = BaseReader.ReadUInt64();

            if (redTypeHash != propTypeHash)
            {
                throw new Exception();
            }

            var redTypeInfos = RedReflection.GetRedTypeInfos(propertyInfo.Type, propertyInfo.Flags);

            var value = Read(redTypeInfos, (uint)Remaining);
            instance.SetProperty(propertyInfo.RedName, value);
            lastPropertyName = propertyInfo.RedName;
        }
    }

    // Moves past a value without creating it, handles can point to classes defined by script mods.
    // Unreadable data throws, and the whole entry is then kept as an UnknownRedClass.
    private void SkipValue(ulong typeHash)
    {
        var redTypeName = RawProperties.GetRedTypeName(typeHash);
        if (redTypeName != null)
        {
            SkipValue(redTypeName);
            return;
        }

        // A type defined by a script mod, so a handle or an array of handles. Arrays start with their element count,
        // handles with a class hash, which is never that small.
        var count = BaseReader.ReadUInt32();
        if (count > Remaining / 16)
        {
            BaseStream.Position -= 4;
            SkipHandle();
            return;
        }

        for (var i = 0; i < count; i++)
        {
            SkipHandle();
        }
    }

    private void SkipValue(string redTypeName)
    {
        if (redTypeName.StartsWith("handle:") || redTypeName.StartsWith("whandle:"))
        {
            SkipHandle();
            return;
        }

        if (redTypeName.StartsWith("array:"))
        {
            var count = BaseReader.ReadUInt32();
            for (var i = 0; i < count; i++)
            {
                SkipValue(redTypeName["array:".Length..]);
            }
            return;
        }

        Read(RedReflection.GetRedTypeInfos(redTypeName), (uint)Remaining);
    }

    private void SkipHandle()
    {
        // Class hash, then the properties
        BaseReader.ReadUInt64();
        while (Remaining != 0)
        {
            if (BaseReader.ReadUInt64() == 0)
            {
                return;
            }

            SkipValue(BaseReader.ReadUInt64());
        }

        throw new EndOfStreamException();
    }

    public override RedBaseClass ReadClass(Type type, uint size)
    {
        var instance = RedTypeManager.Create(type);

        ReadClass(instance, size);

        return instance;
    }

    public override CName ReadCName()
    {
        // TODO: Check this
        return BaseReader.ReadUInt64();
    }

    public override NodeRef ReadNodeRef()
    {
        // TODO: Check this
        return BaseReader.ReadUInt64();
    }

    public override IRedEnum ReadCEnum(List<RedTypeInfo> redTypeInfos, uint size)
    {
        var type = redTypeInfos[0].RedObjectType;
        var sizeType = Enum.GetUnderlyingType(type);

        var obj = Type.GetTypeCode(sizeType) switch
        {
            TypeCode.SByte => Enum.ToObject(type, BaseReader.ReadSByte()),
            TypeCode.Byte => Enum.ToObject(type, BaseReader.ReadByte()),
            TypeCode.Int16 => Enum.ToObject(type, BaseReader.ReadInt16()),
            TypeCode.UInt16 => Enum.ToObject(type, BaseReader.ReadUInt16()),
            TypeCode.Int32 => Enum.ToObject(type, BaseReader.ReadInt32()),
            TypeCode.UInt32 => Enum.ToObject(type, BaseReader.ReadUInt32()),
            TypeCode.Int64 => Enum.ToObject(type, BaseReader.ReadInt64()),
            TypeCode.UInt64 => Enum.ToObject(type, BaseReader.ReadUInt64()),
            _ => throw new ArgumentOutOfRangeException()
        };

        var fullType = RedReflection.GetFullType(redTypeInfos);
        return (IRedEnum)Activator.CreateInstance(fullType, BindingFlags.NonPublic | BindingFlags.Instance, null, new[] { obj }, null)!;
    }

    public override IRedHandle ReadCHandle(List<RedTypeInfo> redTypeInfos, uint size)
    {
        var type = RedReflection.GetFullType(redTypeInfos);
        var clsType = SaveHashHelper.GetTypeFromHash(BaseReader.ReadUInt64())!;

        var instance = ReadClass(clsType, (uint)Remaining);
        if (Activator.CreateInstance(type, instance) is not IRedHandle result)
        {
            throw new Exception();
        }

        return result;
    }

    public override IRedArray ReadCArray(List<RedTypeInfo> redTypeInfos, uint size, bool readAdditionalBytes = true) => base.ReadCArray(redTypeInfos, size, false);
}

public class PersistencySystem2Writer : Red4Writer
{
    public PersistencySystem2Writer(Stream output) : base(output)
    {
    }

    public PersistencySystem2Writer(Stream output, Encoding encoding) : base(output, encoding)
    {
    }

    public PersistencySystem2Writer(Stream output, Encoding encoding, bool leaveOpen) : base(output, encoding, leaveOpen)
    {
    }

    public override void WriteClass(RedBaseClass instance)
    {
        var typeInfo = RedReflection.GetTypeInfo(instance.GetType());
        var rawProperties = RawProperties.Get(instance);

        WriteRawProperties(rawProperties, null);
        foreach (var propertyInfo in typeInfo.GetWritableProperties())
        {
            ArgumentNullException.ThrowIfNull(propertyInfo.RedName);

            var value = instance.GetProperty(propertyInfo.RedName);
            if (typeInfo.SerializeDefault || propertyInfo.SerializeDefault || !propertyInfo.IsDefault(value))
            {
                BaseWriter.Write(FNV1A64HashAlgorithm.HashString(propertyInfo.RedName));
                BaseWriter.Write(SaveHashHelper.GetRedTypeHash(propertyInfo));

                Write(value);
            }

            WriteRawProperties(rawProperties, propertyInfo.RedName);
        }

        // Fields that followed a property this class doesn't write
        if (rawProperties.Count > 0)
        {
            var propertyNames = typeInfo.GetWritableProperties().Select(x => x.RedName).ToHashSet();
            foreach (var property in rawProperties.Where(x => x.After != null && !propertyNames.Contains(x.After)))
            {
                WriteRawProperty(property);
            }
        }

        BaseWriter.Write((ulong)0);
    }

    private void WriteRawProperties(IReadOnlyList<RawProperty> rawProperties, string? after)
    {
        foreach (var property in rawProperties)
        {
            if (property.After == after)
            {
                WriteRawProperty(property);
            }
        }
    }

    private void WriteRawProperty(RawProperty property)
    {
        BaseWriter.Write(property.NameHash);
        BaseWriter.Write(property.TypeHash);
        BaseWriter.Write(property.Value);
    }

    public override void Write(CName val) => BaseWriter.Write((ulong)val);
    public override void Write(NodeRef val) => BaseWriter.Write((ulong)val);
    public override void Write(IRedEnum instance)
    {
        var sizeType = Enum.GetUnderlyingType(instance.GetInnerType());
        var value = instance.GetEnumValue();

        if (sizeType == typeof(sbyte))
        {
            BaseWriter.Write(Convert.ToSByte(value));
        }
        if (sizeType == typeof(byte))
        {
            BaseWriter.Write(Convert.ToByte(value));
        }
        if (sizeType == typeof(short))
        {
            BaseWriter.Write(Convert.ToInt16(value));
        }
        if (sizeType == typeof(ushort))
        {
            BaseWriter.Write(Convert.ToUInt16(value));
        }
        if (sizeType == typeof(int))
        {
            BaseWriter.Write(Convert.ToInt32(value));
        }
        if (sizeType == typeof(uint))
        {
            BaseWriter.Write(Convert.ToUInt32(value));
        }
        if (sizeType == typeof(long))
        {
            BaseWriter.Write(Convert.ToInt64(value));
        }
        if (sizeType == typeof(ulong))
        {
            BaseWriter.Write(Convert.ToUInt64(value));
        }
    }

    public override void Write(IRedHandle instance)
    {
        var value = instance.GetValue();

        BaseWriter.Write(SaveHashHelper.GetHashFromType(value.GetType()));
        WriteClass(value);
    }
}

public class PersistencySystem2Parser : INodeParser
{
    public static string NodeName => Constants.NodeNames.PERSISTENCY_SYSTEM_2;

    public void Read(BinaryReader reader, NodeEntry node)
    {
        var result = new PersistencySystem2();

        var cnt1 = reader.ReadInt32();
        for (var i = 0; i < cnt1; i++)
        {
            result.Ids.Add(reader.ReadUInt32());
        }

        result.Unk1 = reader.ReadUInt32();

        var cnt2 = reader.ReadInt32();
        for (var i = 0; i < cnt2; i++)
        {
            var entry = new PS2Entry();
            entry.Id = reader.ReadUInt64();
            if (entry.Id != 0)
            {
                var classHash = reader.ReadUInt64();
                var size = reader.ReadUInt32();

                Type? type = null;
                if (classHash != 0)
                {
                    type = SaveHashHelper.GetTypeFromHash(classHash)!;
                }

                var startPos = reader.BaseStream.Position;
                if (type != null)
                {
                    try
                    {
                        var instance1 = RedTypeManager.Create(type);
                        if (size != 0)
                        {
                            var buffer = reader.ReadBytes((int)size);
                            using var subMemory = new MemoryStream(buffer);
                            using var subReader = new PersistencySystem2Reader(subMemory);

                            subReader.ReadClass(instance1, size);

                            entry.OriginalBuffer = buffer;
                            entry.OriginalSerialized = SerializeEntryData(instance1);
                        }
                        entry.Data = instance1;

                        result.Entries.Add(entry);
                        continue;
                    }
                    catch (Exception)
                    {
                        // could not resolve a property, fall back to Unknown cls
                    }
                }

                reader.BaseStream.Position = startPos;

                var instance2 = new UnknownRedClass { Hash = classHash };
                if (size != 0)
                {
                    instance2.Buffer = reader.ReadBytes((int)size);
                }
                entry.Data = instance2;
            }

            result.Entries.Add(entry);
        }

        node.Value = result;
    }

    public void Write(NodeWriter writer, NodeEntry node)
    {
        var data = (PersistencySystem2)node.Value;

        writer.Write(data.Ids.Count);
        foreach (var id in data.Ids)
        {
            writer.Write(id);
        }

        writer.Write(data.Unk1);

        writer.Write(data.Entries.Count);
        foreach (var entry in data.Entries)
        {
            writer.Write(entry.Id);
            if (entry.Id != 0)
            {
                if (entry.Data is UnknownRedClass unk)
                {
                    writer.Write(unk.Hash);
                    writer.Write(unk.Buffer.Length);
                    writer.Write(unk.Buffer);
                }
                else
                {
                    writer.Write(SaveHashHelper.GetHashFromType(entry.Data.GetType()));

                    var bytes = SerializeEntryData(entry.Data);
                    if (entry.OriginalBuffer != null && entry.OriginalSerialized != null && bytes.AsSpan().SequenceEqual(entry.OriginalSerialized))
                    {
                        bytes = entry.OriginalBuffer;
                    }

                    writer.Write(bytes.Length);
                    writer.Write(bytes);
                }
            }
        }
    }

    private static byte[] SerializeEntryData(RedBaseClass data)
    {
        using var subMemory = new MemoryStream();
        using var subWriter = new PersistencySystem2Writer(subMemory);

        subWriter.WriteClass(data);

        return subMemory.ToArray()[..^8];
    }
}
