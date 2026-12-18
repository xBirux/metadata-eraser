import Foundation

/// AVI (RIFF).
///
/// AVFoundation cannot read AVI, so this walks the RIFF tree directly and turns every chunk
/// that is not needed for playback (LIST INFO, IDIT, strd, strn, maker notes such as
/// LIST ncdt, …) into a zero-filled `JUNK` chunk **of the same size**. Because no byte
/// moves, the idx1 / OpenDML indexes and every offset stay valid, and the audio/video
/// data is untouched.
enum AVIEraser {
    /// Chunks kept inside each level; everything else is neutralised.
    private enum Level { case root, riff, hdrl, strl }

    static func erase(_ url: URL) throws {
        let file = try FileHandle(forUpdating: url)
        defer { try? file.close() }
        let fileSize = try file.seekToEnd()

        func read(_ offset: UInt64, _ count: Int) throws -> Data {
            try file.seek(toOffset: offset)
            return try file.read(upToCount: count) ?? Data()
        }
        func fourCC(_ data: Data) -> String { String(decoding: data, as: UTF8.self) }
        func uint32(_ data: Data) -> UInt64 {
            UInt64(data.withUnsafeBytes { UInt32(littleEndian: $0.loadUnaligned(as: UInt32.self)) })
        }
        func neutralise(_ offset: UInt64, _ end: UInt64) throws {
            try file.seek(toOffset: offset)
            try file.write(contentsOf: Data("JUNK".utf8))
            try file.seek(toOffset: offset + 8)
            let zeros = Data(count: 1 << 20)
            var left = end - (offset + 8)
            while left > 0 {
                let n = Int(min(left, UInt64(zeros.count)))
                try file.write(contentsOf: zeros.prefix(n))
                left -= UInt64(n)
            }
        }

        func walk(_ from: UInt64, _ to: UInt64, _ level: Level) throws {
            var offset = from
            while offset + 8 <= to {
                let header = try read(offset, 8)
                guard header.count == 8 else { return }
                let id = fourCC(header.prefix(4))
                let size = uint32(header.suffix(4))
                let end = min(offset + 8 + size, to)
                let isList = (id == "RIFF" || id == "LIST") && size >= 4
                let type = isList ? fourCC(try read(offset + 8, 4)) : ""

                switch level {
                case .root:
                    guard id == "RIFF", type == "AVI " || type == "AVIX" else { return } // trailing garbage
                    try walk(offset + 12, end, .riff)
                case .riff:
                    if id == "LIST" && type == "hdrl" { try walk(offset + 12, end, .hdrl) }
                    else if (id == "LIST" && type == "movi") || id == "idx1" { /* stream data + index */ }
                    else { try neutralise(offset, end) }
                case .hdrl:
                    if id == "LIST" && type == "strl" { try walk(offset + 12, end, .strl) }
                    else if id == "avih" || (id == "LIST" && type == "odml") { /* keep */ }
                    else { try neutralise(offset, end) }
                case .strl:
                    if !["strh", "strf", "indx", "vprp"].contains(id) { try neutralise(offset, end) }
                }
                offset += 8 + size + (size & 1)
            }
        }

        let head = try read(0, 12)
        guard head.count == 12, fourCC(head.prefix(4)) == "RIFF", fourCC(head.suffix(4)) == "AVI " else {
            throw EraserError.notAVI
        }
        try walk(0, fileSize, .root)
    }
}
