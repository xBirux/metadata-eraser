import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var model = EraserModel()
    @State private var isTargeted = false
    @State private var isPicking = false

    var body: some View {
        VStack(spacing: 16) {
            dropZone
            jobList
        }
        .padding()
        .frame(minWidth: 460, minHeight: 460)
    }

    private var dropZone: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [8]))
                .foregroundStyle(isTargeted ? Color.accentColor : .secondary)
                .background(RoundedRectangle(cornerRadius: 16)
                    .fill(isTargeted ? Color.accentColor.opacity(0.08) : .clear))
            VStack(spacing: 8) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable().frame(width: 64, height: 64)
                Text("Arrastra vídeos aquí").font(.title3.weight(.semibold))
                Text("MOV, MP4, M4V y AVI. Se limpian en su carpeta, con el mismo nombre y sin recodificar.\nEl original con metadatos va a la Papelera.")
                    .font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center)
                Button("Elegir archivos…") { isPicking = true }.padding(.top, 4)
            }
            .padding()
        }
        .frame(height: 230)
        .onDrop(of: [.fileURL], isTargeted: $isTargeted) { providers in
            for provider in providers {
                _ = provider.loadObject(ofClass: URL.self) { url, _ in
                    if let url { Task { @MainActor in model.add([url]) } }
                }
            }
            return true
        }
        .fileImporter(isPresented: $isPicking, allowedContentTypes: [.movie],
                      allowsMultipleSelection: true) { result in
            if case .success(let urls) = result { model.add(urls) }
        }
    }

    private var jobList: some View {
        List(model.jobs) { job in
            HStack {
                switch job.state {
                case .working: ProgressView().controlSize(.small)
                case .done: Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                case .failed: Image(systemName: "xmark.octagon.fill").foregroundStyle(.red)
                }
                VStack(alignment: .leading) {
                    Text(job.url.lastPathComponent).lineLimit(1)
                    if case .failed(let message) = job.state {
                        Text(message).font(.caption).foregroundStyle(.red)
                    }
                }
                Spacer()
                if case .done(let url) = job.state {
                    Button("Mostrar") { NSWorkspace.shared.activateFileViewerSelecting([url]) }
                }
            }
        }
        .overlay {
            if model.jobs.isEmpty { Text("Sin archivos todavía").foregroundStyle(.tertiary) }
        }
    }
}
