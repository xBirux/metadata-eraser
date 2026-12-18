import AVFoundation

/// MOV / MP4 / M4V.
///
/// Rebuilds the movie in a fresh composition holding only the video and audio tracks
/// (so track-level metadata and timed-metadata tracks such as iPhone GPS are dropped),
/// then exports it with the passthrough preset: no re-encoding, same quality.
enum QuickTimeEraser {
    static func export(_ input: URL, to output: URL, as fileType: AVFileType) async throws {
        let asset = AVURLAsset(url: input)
        let composition = AVMutableComposition()
        let range = CMTimeRange(start: .zero, duration: try await asset.load(.duration))

        var added = 0
        for type in [AVMediaType.video, .audio] {
            for track in try await asset.loadTracks(withMediaType: type) {
                guard let copy = composition.addMutableTrack(
                    withMediaType: type, preferredTrackID: kCMPersistentTrackID_Invalid
                ) else { continue }
                try copy.insertTimeRange(range, of: track, at: .zero)
                if type == .video {
                    copy.preferredTransform = try await track.load(.preferredTransform) // keep rotation
                }
                added += 1
            }
        }
        guard added > 0 else { throw EraserError.noTracks }

        guard let exporter = AVAssetExportSession(
            asset: composition, presetName: AVAssetExportPresetPassthrough
        ) else { throw EraserError.noExporter }
        exporter.metadata = []
        exporter.metadataItemFilter = .forSharing()
        exporter.shouldOptimizeForNetworkUse = true
        try await exporter.export(to: output, as: fileType)
    }
}
