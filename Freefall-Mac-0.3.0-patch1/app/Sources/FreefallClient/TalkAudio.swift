import Foundation

/// The mic thread writes PCM. The session owns begin/end, error handling
/// and cancellation. A late response must never select a newer utterance.
final class TalkAudio: @unchecked Sendable {
    private let lock = NSLock()
    private let maxBytes: Int
    private var pcm = Data()
    private var keeping = false
    private var id: String?
    private var hasStarted = false
    private var ambiguous = false

    init(maxBytes: Int) { self.maxBytes = maxBytes }

    func begin(keeping on: Bool) {
        lock.withLock {
            ambiguous = hasStarted
            hasStarted = true
            id = UUID().uuidString
            pcm = Data()
            keeping = on
        }
    }

    func keep(_ chunk: Data) {
        lock.withLock {
            guard keeping else { return }
            guard chunk.count <= maxBytes - pcm.count else {
                // Never transcribe just the beginning of a long request.
                keeping = false
                pcm = Data()
                return
            }
            pcm.append(chunk)
        }
    }

    func end() -> String? {
        lock.withLock {
            keeping = false
            return id
        }
    }

    func discard(_ requested: String? = nil) {
        lock.withLock {
            guard requested == nil || requested == id else { return }
            pcm = Data()
            keeping = false
            id = nil
        }
    }

    /// With an old brain an error has no ID. Only the first recording
    /// in a session can then be associated unambiguously.
    func take(_ requested: String?) -> (Data, String)? {
        lock.withLock {
            guard !keeping, let current = id, !pcm.isEmpty,
                  requested == current || (requested == nil && !ambiguous) else { return nil }
            defer { pcm = Data() }
            return (pcm, current)
        }
    }

    func isCurrent(_ token: String) -> Bool { lock.withLock { token == id } }
    var copy: Data { lock.withLock { pcm } }
}
