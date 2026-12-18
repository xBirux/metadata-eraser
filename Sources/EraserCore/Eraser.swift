import AVFoundation
import Foundation

public enum EraserError: LocalizedError, Equatable {
    case unsupportedFormat(String)
    case noExporter
    case noTracks
    case notAVI

    public var errorDescription: String? {
        switch self {
        case .unsupportedFormat(let ext): return "Formato no soportado: .\(ext)"
        case .noExporter: return "No se pudo crear el exportador"
        case .noTracks: return "El archivo no tiene pistas de vídeo/audio"
        case .notAVI: return "No es un archivo AVI válido"
        }
    }
}

public enum Eraser {
    /// File extensions the eraser can handle.
    public static let supportedExtensions: Set<String> = ["mov", "mp4", "m4v", "avi"]

    /// Erases the metadata of a video **in its current folder**.
    ///
    /// The clean version is written to a hidden temporary file next to the original;
    /// then the original (still holding its metadata) is moved to the Trash and the clean
    /// file takes its place and name. Nothing is re-encoded.
    ///
    /// - Returns: the URL of the cleaned file (same as `input`).
    @discardableResult
    public static func eraseInPlace(_ input: URL) async throws -> URL {
        let ext = input.pathExtension.lowercased()
        guard supportedExtensions.contains(ext) else { throw EraserError.unsupportedFormat(ext) }

        let temp = input.deletingLastPathComponent()
            .appendingPathComponent(".erasing-\(UUID().uuidString).\(ext)")
        defer { try? FileManager.default.removeItem(at: temp) }

        try await writeClean(input, to: temp)
        removeExtendedAttributes(temp)

        try FileManager.default.trashItem(at: input, resultingItemURL: nil)
        try FileManager.default.moveItem(at: temp, to: input)
        return input
    }

    /// Writes a metadata-free copy of `input` to `output` (which must not exist).
    public static func writeClean(_ input: URL, to output: URL) async throws {
        switch input.pathExtension.lowercased() {
        case "avi":
            try FileManager.default.copyItem(at: input, to: output) // APFS clone: instant
            try AVIEraser.erase(output)
        case "mov":
            try await QuickTimeEraser.export(input, to: output, as: .mov)
        case "m4v":
            try await QuickTimeEraser.export(input, to: output, as: .m4v)
        case "mp4":
            try await QuickTimeEraser.export(input, to: output, as: .mp4)
        case let ext:
            throw EraserError.unsupportedFormat(ext)
        }
    }

    /// Removes extended attributes (Finder tags, quarantine, "Where from", …).
    static func removeExtendedAttributes(_ url: URL) {
        url.withUnsafeFileSystemRepresentation { path in
            guard let path else { return }
            let size = listxattr(path, nil, 0, 0)
            guard size > 0 else { return }
            var buffer = [CChar](repeating: 0, count: size)
            listxattr(path, &buffer, size, 0)
            let names = String(decoding: buffer.map { UInt8(bitPattern: $0) }, as: UTF8.self)
            for name in names.split(separator: "\0") {
                removexattr(path, String(name), 0)
            }
        }
    }
}
