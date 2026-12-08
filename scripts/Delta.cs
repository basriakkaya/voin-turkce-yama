using System;
using System.IO;
using System.Security.Cryptography;
using System.Text;

// A bounded COPY/INSERT patcher. The source font is read from the user's game.
public static class VoinFontDelta
{
    private static string Hash(byte[] bytes)
    {
        using (var sha = SHA256.Create()) return BitConverter.ToString(sha.ComputeHash(bytes)).Replace("-", "");
    }
    public static void Apply(string sourcePath, string deltaPath, string outputPath)
    {
        byte[] source = File.ReadAllBytes(sourcePath);
        using (var input = File.OpenRead(deltaPath))
        using (var reader = new BinaryReader(input))
        {
            if (Encoding.ASCII.GetString(reader.ReadBytes(9)) != "VTRDELTA1") throw new InvalidDataException("Invalid delta header.");
            byte[] sourceHash = reader.ReadBytes(32), targetHash = reader.ReadBytes(32);
            if (sourceHash.Length != 32 || targetHash.Length != 32) throw new InvalidDataException("Truncated hashes.");
            if (Hash(source) != BitConverter.ToString(sourceHash).Replace("-", "")) throw new InvalidDataException("Source font does not match.");
            uint targetLength = reader.ReadUInt32(), count = reader.ReadUInt32();
            if (targetLength > 4 * 1024 * 1024 || count > 500000) throw new InvalidDataException("Delta exceeds size limits.");
            using (var output = new MemoryStream((int)targetLength))
            {
                for (uint i = 0; i < count; i++)
                {
                    byte opcode = reader.ReadByte();
                    if (opcode == 0)
                    {
                        uint offset = reader.ReadUInt32(), length = reader.ReadUInt32();
                        if ((ulong)offset + length > (ulong)source.Length || (ulong)output.Length + length > targetLength) throw new InvalidDataException("COPY is out of bounds.");
                        output.Write(source, (int)offset, (int)length);
                    }
                    else if (opcode == 1)
                    {
                        uint length = reader.ReadUInt32();
                        if ((ulong)output.Length + length > targetLength || length > input.Length - input.Position) throw new InvalidDataException("INSERT is out of bounds.");
                        byte[] data = reader.ReadBytes((int)length);
                        output.Write(data, 0, data.Length);
                    }
                    else throw new InvalidDataException("Unknown delta operation.");
                }
                if (input.Position != input.Length || output.Length != targetLength) throw new InvalidDataException("Delta length mismatch.");
                byte[] result = output.ToArray();
                if (Hash(result) != BitConverter.ToString(targetHash).Replace("-", "")) throw new InvalidDataException("Patched font checksum mismatch.");
                using (var target = new FileStream(outputPath, FileMode.CreateNew, FileAccess.Write, FileShare.None)) target.Write(result, 0, result.Length);
            }
        }
    }
}
