import Foundation
import Observation
import TalkeyCore

/// Downloads and deletes models for the Models page, independent of the one in use.
@MainActor
@Observable
final class ModelManager {
    enum Status: Equatable {
        case notDownloaded
        case downloading(Double)
        case downloaded(bytes: Int64)
        case failed(String)
    }

    private(set) var status: [EngineID: Status] = [:]
    private var tasks: [EngineID: Task<Void, Never>] = [:]

    init() { refresh() }

    func refresh() {
        for id in EngineID.allCases where tasks[id] == nil {
            status[id] = id.isDownloaded ? .downloaded(bytes: id.bytesOnDisk) : .notDownloaded
        }
    }

    func download(_ id: EngineID) {
        guard tasks[id] == nil else { return }
        status[id] = .downloading(0)
        tasks[id] = Task { [weak self] in
            // Loading downloads the files; the engine is then dropped to free memory.
            let engine = EngineFactory.make(id)
            do {
                try await engine.load { fraction in
                    Task { @MainActor in self?.status[id] = .downloading(min(fraction, 0.99)) }
                }
                self?.status[id] = .downloaded(bytes: id.bytesOnDisk)
            } catch {
                self?.status[id] = .failed(error.localizedDescription)
            }
            self?.tasks[id] = nil
        }
    }

    func delete(_ id: EngineID) {
        tasks[id]?.cancel()
        tasks[id] = nil
        do {
            try id.deleteFiles()
            status[id] = .notDownloaded
        } catch {
            status[id] = .failed(error.localizedDescription)
        }
    }
}
