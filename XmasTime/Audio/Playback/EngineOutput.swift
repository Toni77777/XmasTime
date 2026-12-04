import AVFoundation
import Synchronization

/// An AVAudioEngine with one player node, made on the first play, running only while a phrase plays. Between phrases
/// the engine is stopped and holds no audio hardware. Every engine and node call runs on one serial queue, so starting
/// and stopping never hold up the main thread, and a stop followed by a play runs in that order. A device change that
/// stops the engine ends the phrase and lets the engine go, so the next play builds a fresh one for the new device.
/// The input node is never touched: it would ask for the microphone.
final class EngineOutput: MelodyOutput {
    /// At the default QoS, because the node's stop waits on a semaphore for the node's callback thread, which runs at the
    /// default QoS: a higher queue would be a higher-priority thread waiting on a lower one, a priority inversion.
    private let queue = DispatchQueue(label: "XmasTime.audio", qos: .default)
    private let parts: EngineParts
    private var following: Task<Void, Never>?
    private var finished: (() -> Void)?

    /// Follows configuration changes from the start, so a change while a new engine starts is not missed.
    init(center: NotificationCenter = .default, parts: EngineParts = EngineParts()) {
        self.parts = parts
        following = center.follow(.AVAudioEngineConfigurationChange) { [weak self] notification in
            guard let self, let changed = notification.object as AnyObject?,
                  ObjectIdentifier(changed) == parts.engineIdentity.withLock({ $0 }) else { return }
            let pending = finished
            discard()
            pending?()
        }
    }

    isolated deinit {
        following?.cancel()
        queue.async { [parts] in parts.stop() }
    }

    var isEngineRunning: Bool { queue.sync { parts.engine?.isRunning == true } }
    /// Whether an engine exists: only a play makes one.
    var hasEngine: Bool { queue.sync { parts.engine != nil } }
    /// The QoS every engine and node call runs at.
    var queueQoS: DispatchQoS { queue.qos }

    func play(_ samples: [Float], gain: Float, finished: @escaping () -> Void) async -> Bool {
        stop()
        let current = parts.phrase
        let done: @Sendable () -> Void = { [weak self] in
            Task { @MainActor [weak self] in self?.complete(current) }
        }
        let started = await withCheckedContinuation { continuation in
            queue.async { [parts] in
                continuation.resume(returning: parts.start(samples, gain: gain, phrase: current, done: done))
            }
        }
        guard started, current == parts.phrase else { return false }
        self.finished = finished
        return true
    }

    func setGain(_ gain: Float) {
        queue.async { [parts] in parts.node?.volume = gain }
    }

    func stop() {
        parts.advancePhrase()
        finished = nil
        queue.async { [parts] in parts.stop() }
    }

    /// Waits until the queue has run everything asked of it, such as the engine's stop. Safe on the main thread,
    /// because nothing on the queue waits for the main thread.
    func flush() {
        queue.sync {}
    }

    /// Ends the phrase `played` once its samples have played, unless a play or stop came since.
    private func complete(_ played: Int) {
        guard played == parts.phrase, let finished else { return }
        stop()
        finished()
    }

    /// Stops and lets go of the engine and its node, so the next play makes fresh ones.
    private func discard() {
        stop()
        queue.async { [parts] in parts.discard() }
    }
}

/// The engine and its node, touched only on the audio queue, with the phrase token and the engine's identity, which
/// the main actor reads too.
final nonisolated class EngineParts: @unchecked Sendable {
    fileprivate var engine: AVAudioEngine?
    fileprivate var node: AVAudioPlayerNode?
    private let token = Atomic(0)
    /// The engine made and not yet let go, published as soon as it is made, so a configuration change that comes
    /// while it starts is recognised.
    let engineIdentity = Mutex<ObjectIdentifier?>(nil)

    /// Advanced by every play and stop, so a start that waited behind a stop starts nothing and a completion that
    /// arrives late finishes nothing.
    var phrase: Int { token.load(ordering: .sequentiallyConsistent) }

    func advancePhrase() {
        token.add(1, ordering: .sequentiallyConsistent)
    }

    /// Makes the engine and its node when there are none, then starts `samples` unless the phrase moved on. Returns
    /// whether it started.
    func start(_ samples: [Float], gain: Float, phrase current: Int, done: @escaping @Sendable () -> Void) -> Bool {
        guard !samples.isEmpty,
              let format = AVAudioFormat(standardFormatWithSampleRate: MelodySynth.sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
              let channel = buffer.floatChannelData?[0] else { return false }
        buffer.frameLength = buffer.frameCapacity
        _ = UnsafeMutableBufferPointer(start: channel, count: samples.count).update(fromContentsOf: samples)
        if engine == nil || node == nil { make(format: format) }
        guard let engine, let node, phrase == current else { return false }
        do {
            try engine.start()
        } catch {
            discard()
            return false
        }
        node.scheduleBuffer(buffer, completionCallbackType: .dataPlayedBack) { _ in done() }
        node.volume = gain
        guard phrase == current else {
            stop()
            return false
        }
        node.play()
        return true
    }

    func stop() {
        node?.stop()
        engine?.stop()
    }

    func discard() {
        stop()
        engine = nil
        node = nil
        engineIdentity.withLock { $0 = nil }
    }

    /// Makes a new engine with its node connected to the main mixer in `format`, and publishes its identity. Makes
    /// none when the output has no usable format, as with no output device: the mixer would then raise an exception
    /// Swift cannot catch.
    private func make(format: AVAudioFormat) {
        let engine = AVAudioEngine()
        let device = engine.outputNode.outputFormat(forBus: 0)
        guard device.sampleRate > 0, device.channelCount > 0 else { return }
        let node = AVAudioPlayerNode()
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        self.engine = engine
        self.node = node
        engineIdentity.withLock { $0 = ObjectIdentifier(engine) }
    }
}
