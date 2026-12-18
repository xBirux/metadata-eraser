import EraserCore
import Foundation

struct Job: Identifiable {
    enum State { case working, done(URL), failed(String) }
    let id = UUID()
    let url: URL
    var state: State = .working
}

@MainActor
final class EraserModel: ObservableObject {
    @Published var jobs: [Job] = []

    func add(_ urls: [URL]) {
        for url in urls {
            let job = Job(url: url)
            jobs.insert(job, at: 0)
            Task {
                let state: Job.State
                do { state = .done(try await Eraser.eraseInPlace(url)) }
                catch { state = .failed(error.localizedDescription) }
                if let i = jobs.firstIndex(where: { $0.id == job.id }) { jobs[i].state = state }
            }
        }
    }
}
