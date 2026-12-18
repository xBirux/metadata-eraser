import AVFoundation
import CoreVideo
@testable import EraserCore
import XCTest

final class AVIEraserTests: XCTestCase {
    func testRemovesMetadataChunksAndKeepsStreamDataIntact() throws {
        let url = try temporaryFile("avi")
        let original = Fixtures.avi()
        try original.write(to: url)

        try AVIEraser.erase(url)
        let cleaned = try Data(contentsOf: url)

        XCTAssertEqual(cleaned.count, original.count, "no byte may move")
        XCTAssertNil(cleaned.range(of: Data("SECRET".utf8)))
        XCTAssertNil(cleaned.range(of: Data("2024".utf8)), "IDIT date must be gone")
        for id in ["movi", "idx1", "avih", "strh", "strf"] {
            XCTAssertEqual(Fixtures.chunk(id, in: cleaned), Fixtures.chunk(id, in: original), "\(id) changed")
        }
        for id in ["INFO", "IDIT", "strd", "strn", "ncdt"] {
            XCTAssertNil(cleaned.range(of: Data(id.utf8)), "\(id) still present")
        }
    }

    func testRejectsNonAVIFiles() throws {
        let url = try temporaryFile("avi")
        try Data("this is not a video".utf8).write(to: url)
        XCTAssertThrowsError(try AVIEraser.erase(url)) {
            XCTAssertEqual($0 as? EraserError, .notAVI)
        }
    }
}

final class QuickTimeEraserTests: XCTestCase {
    func testRemovesMetadataAndKeepsRotation() async throws {
        let input = try temporaryFile("mov")
        let output = try temporaryFile("mov")
        try await Fixtures.writeMovie(to: input)
        let before = try await AVURLAsset(url: input).load(.metadata)
        XCTAssertFalse(before.isEmpty, "fixture should carry metadata")

        try await Eraser.writeClean(input, to: output)

        let asset = AVURLAsset(url: output)
        let metadata = try await asset.load(.metadata)
        XCTAssertTrue(metadata.isEmpty, "left: \(metadata.map(\.identifier))")
        let tracks = try await asset.loadTracks(withMediaType: .video)
        let track = try XCTUnwrap(tracks.first)
        let transform = try await track.load(.preferredTransform)
        XCTAssertEqual(transform.b, 1, accuracy: 0.001, "rotation lost")
        let duration = try await asset.load(.duration).seconds
        XCTAssertEqual(duration, 1, accuracy: 0.05)
        XCTAssertNil(try Data(contentsOf: output).range(of: Data("SECRET".utf8)))
    }
}

final class EraserTests: XCTestCase {
    func testRejectsUnsupportedExtensionWithoutTouchingTheFile() async throws {
        let url = try temporaryFile("mkv")
        try Data("x".utf8).write(to: url)
        do {
            try await Eraser.eraseInPlace(url)
            XCTFail("should throw")
        } catch {
            XCTAssertEqual(error as? EraserError, .unsupportedFormat("mkv"))
        }
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))
    }
}

// MARK: - Helpers

extension XCTestCase {
    func temporaryFile(_ ext: String) throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("EraserTests-\(UUID())")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: dir) }
        return dir.appendingPathComponent("video.\(ext)")
    }
}

enum Fixtures {
    /// A small but structurally complete AVI full of metadata.
    static func avi() -> Data {
        func le(_ v: Int) -> Data { withUnsafeBytes(of: UInt32(v).littleEndian) { Data($0) } }
        func chunk(_ id: String, _ body: Data) -> Data {
            var d = Data(id.utf8) + le(body.count) + body
            if body.count % 2 == 1 { d.append(0) }
            return d
        }
        func list(_ id: String, _ type: String, _ children: Data...) -> Data {
            chunk(id, Data(type.utf8) + children.reduce(Data(), +))
        }
        func s(_ text: String) -> Data { Data(text.utf8) }

        let frames = (0..<10).map { s("FRAME-\($0)") }
        let movi = list("LIST", "movi", frames.map { chunk("00dc", $0) }.reduce(Data(), +))
        var index = Data(), offset = 4
        for f in frames {
            index += s("00dc") + le(0x10) + le(offset) + le(f.count)
            offset += 8 + f.count + f.count % 2
        }
        let hdrl = list("LIST", "hdrl",
            chunk("avih", Data(repeating: 0x41, count: 56)),
            list("LIST", "strl",
                 chunk("strh", s("vidsMJPG") + Data(repeating: 0x53, count: 48)),
                 chunk("strf", Data(repeating: 0x46, count: 40)),
                 chunk("strd", s("EXIF camera SECRET")),
                 chunk("strn", s("stream name SECRET"))),
            chunk("IDIT", s("Mon Jul 01 10:00:00 2024\n\0")),
            list("LIST", "INFO", chunk("ISFT", s("CameraX SECRET\0")), chunk("INAM", s("Title SECRET\0"))))
        let body = s("AVI ") + hdrl
            + list("LIST", "ncdt", chunk("nctg", s("maker GPS SECRET")))
            + movi + chunk("idx1", index)
        return s("RIFF") + le(body.count) + body
    }

    /// Bytes of the first chunk (or list) whose id/type is `id`.
    static func chunk(_ id: String, in data: Data) -> Data? {
        guard let r = data.range(of: Data(id.utf8)) else { return nil }
        let isListType = r.lowerBound >= 8 && ["LIST", "RIFF"].contains(
            String(decoding: data[(r.lowerBound - 8)..<(r.lowerBound - 4)], as: UTF8.self))
        let start = isListType ? r.lowerBound - 8 : r.lowerBound
        let size = data[(start + 4)..<(start + 8)].withUnsafeBytes { Int(UInt32(littleEndian: $0.loadUnaligned(as: UInt32.self))) }
        return data[start..<(start + 8 + size)]
    }

    /// A 1-second, rotated H.264 movie with title, GPS and camera-make metadata.
    static func writeMovie(to url: URL) async throws {
        let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
        func item(_ id: AVMetadataIdentifier, _ value: String) -> AVMetadataItem {
            let m = AVMutableMetadataItem(); m.identifier = id; m.value = value as NSString; return m
        }
        writer.metadata = [
            item(.commonIdentifierTitle, "SECRET title"),
            item(.quickTimeMetadataLocationISO6709, "+40.4168-003.7038/"),
            item(.quickTimeMetadataMake, "SECRET camera"),
        ]
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 160, AVVideoHeightKey: 120,
        ])
        input.transform = CGAffineTransform(rotationAngle: .pi / 2)
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: 160, kCVPixelBufferHeightKey as String: 120,
        ])
        writer.add(input)
        writer.startWriting()
        writer.startSession(atSourceTime: .zero)
        for frame in 0..<30 {
            while !input.isReadyForMoreMediaData { try await Task.sleep(for: .milliseconds(5)) }
            var buffer: CVPixelBuffer?
            CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &buffer)
            adaptor.append(buffer!, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: 30))
        }
        input.markAsFinished()
        await writer.finishWriting()
    }
}
