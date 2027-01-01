import Foundation
import OSLog

/// Repeat behavior when reaching the end of a queue.
nonisolated enum QueueRepeatMode: String, Codable, CaseIterable, Sendable {
    case off
    case all
    case one
}

/// Serializable entry in a named playback queue.
nonisolated struct QueueEntry: Codable, Hashable, Identifiable, Sendable {
    var id: String { videoID }
    let videoID: String
    var title: String
    var channel: String?
    var duration: Double?
    var thumbnailURL: URL?
    var addedAt: Date
}

/// A named queue with shuffle-safe original order tracking.
nonisolated struct NamedQueue: Codable, Identifiable, Sendable {
    let id: UUID
    var name: String
    var items: [QueueEntry]
    /// Original unshuffled order, kept when `isShuffled` is true.
    var originalItems: [QueueEntry]?
}

/// Persisted snapshot of all queues and playback state.
nonisolated struct QueueSnapshot: Codable, Sendable {
    var queues: [NamedQueue]
    var activeQueueID: UUID
    var currentIndex: Int
    var isShuffled: Bool
    var repeatMode: QueueRepeatMode
}

/// Injectable persistence layer so tests can swap an in-memory mock.
nonisolated protocol QueueStore: Sendable {
    func load() -> QueueSnapshot?
    func save(_ snapshot: QueueSnapshot)
}

/// Atomic JSON store at `~/Library/Application Support/viora/queues.json`.
nonisolated struct FileQueueStore: QueueStore {
    let url: URL
    private static let log = Logger(subsystem: "viora", category: "Queue")

    init(url: URL? = nil) {
        if let url {
            self.url = url
        } else {
            let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
                .appending(path: "viora", directoryHint: .isDirectory)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            self.url = dir.appending(path: "queues.json")
        }
    }

    func load() -> QueueSnapshot? {
        if let data = try? Data(contentsOf: url),
           let snapshot = try? JSONDecoder().decode(QueueSnapshot.self, from: data) {
            return snapshot
        }
        // One-time migration from legacy com.subhash.Velvet/queues.json.
        let legacyURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appending(path: "com.subhash.Velvet/queues.json")
        guard let legacyData = try? Data(contentsOf: legacyURL),
              let snapshot = try? JSONDecoder().decode(QueueSnapshot.self, from: legacyData) else {
            return nil
        }
        try? legacyData.write(to: url, options: [.atomic])
        return snapshot
    }

    func save(_ snapshot: QueueSnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        do {
            try data.write(to: url, options: [.atomic])
        } catch {
            Self.log.error("Queue save failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}

/// Manages multiple named queues, shuffle/repeat modes, drag-and-drop reordering, and persistence.
@MainActor
@Observable
final class QueueManager {
    private(set) var queues: [NamedQueue]
    private(set) var activeQueueID: UUID
    var currentIndex: Int = 0 { didSet { scheduleSave() } }
    private(set) var isShuffled: Bool = false
    var repeatMode: QueueRepeatMode = .off { didSet { scheduleSave() } }

    @ObservationIgnored private let store: any QueueStore
    @ObservationIgnored private var saveTask: Task<Void, Never>?

    init(store: any QueueStore = FileQueueStore()) {
        self.store = store
        if let saved = store.load(), !saved.queues.isEmpty {
            queues = saved.queues
            activeQueueID = saved.queues.contains(where: { $0.id == saved.activeQueueID })
                ? saved.activeQueueID : saved.queues[0].id
            currentIndex = max(0, saved.currentIndex)
            isShuffled = saved.isShuffled
            repeatMode = saved.repeatMode
        } else {
            let defaultQueue = NamedQueue(id: UUID(), name: "Up Next", items: [], originalItems: nil)
            queues = [defaultQueue]
            activeQueueID = defaultQueue.id
        }
    }

    var activeQueue: NamedQueue? {
        queues.first { $0.id == activeQueueID }
    }

    var currentItem: QueueEntry? {
        guard let items = activeQueue?.items, items.indices.contains(currentIndex) else { return nil }
        return items[currentIndex]
    }

    func createQueue(name: String) -> NamedQueue {
        let queue = NamedQueue(id: UUID(), name: name, items: [], originalItems: nil)
        queues.append(queue)
        scheduleSave()
        return queue
    }

    func selectQueue(_ id: UUID) {
        guard queues.contains(where: { $0.id == id }) else { return }
        activeQueueID = id
        currentIndex = 0
        scheduleSave()
    }

    func append(_ entry: QueueEntry) {
        guard let idx = activeQueueIndex else { return }
        queues[idx].items.append(entry)
        queues[idx].originalItems?.append(entry)
        scheduleSave()
    }

    func toggleShuffle() {
        guard let idx = activeQueueIndex else { return }
        if isShuffled {
            let currentID = currentItem?.videoID
            if let original = queues[idx].originalItems {
                queues[idx].items = original
                queues[idx].originalItems = nil
                if let currentID, let newIndex = original.firstIndex(where: { $0.videoID == currentID }) {
                    currentIndex = newIndex
                }
            }
            isShuffled = false
        } else {
            var items = queues[idx].items
            guard items.count > 1 else {
                isShuffled = true
                scheduleSave()
                return
            }
            queues[idx].originalItems = items
            let current = items.indices.contains(currentIndex) ? items.remove(at: currentIndex) : nil
            items.shuffle()
            if let current { items.insert(current, at: 0) }
            queues[idx].items = items
            currentIndex = 0
            isShuffled = true
        }
        scheduleSave()
    }

    /// Reorders items while keeping `currentIndex` pointing at the same active item.
    func moveItems(from source: IndexSet, to destination: Int) {
        guard let idx = activeQueueIndex else { return }
        let currentID = currentItem?.videoID
        var items = queues[idx].items
        let moving = source.sorted().map { items[$0] }
        let removedBeforeDestination = source.filter { $0 < destination }.count
        for i in source.sorted(by: >) {
            items.remove(at: i)
        }
        let insertAt = max(0, min(items.count, destination - removedBeforeDestination))
        items.insert(contentsOf: moving, at: insertAt)
        queues[idx].items = items
        if let currentID, let newIndex = items.firstIndex(where: { $0.videoID == currentID }) {
            currentIndex = newIndex
        }
        scheduleSave()
    }

    /// Returns the next item to play respecting `repeatMode`, or `nil` at the end with `.off`.
    func advance() -> QueueEntry? {
        guard let items = activeQueue?.items, !items.isEmpty else { return nil }
        switch repeatMode {
        case .one:
            return currentItem
        case .all:
            currentIndex = (currentIndex + 1) % items.count
            return items[currentIndex]
        case .off:
            guard currentIndex + 1 < items.count else { return nil }
            currentIndex += 1
            return items[currentIndex]
        }
    }

    func flush() {
        saveTask?.cancel()
        saveTask = nil
        store.save(QueueSnapshot(
            queues: queues,
            activeQueueID: activeQueueID,
            currentIndex: currentIndex,
            isShuffled: isShuffled,
            repeatMode: repeatMode
        ))
    }

    private var activeQueueIndex: Int? {
        queues.firstIndex { $0.id == activeQueueID }
    }

    private func scheduleSave() {
        saveTask?.cancel()
        let snapshot = QueueSnapshot(
            queues: queues,
            activeQueueID: activeQueueID,
            currentIndex: currentIndex,
            isShuffled: isShuffled,
            repeatMode: repeatMode
        )
        let store = self.store
        saveTask = Task {
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled else { return }
            store.save(snapshot)
        }
    }
}
