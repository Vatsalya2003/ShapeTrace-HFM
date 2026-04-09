//
//  TraceViewModel.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import SwiftUI
import os.log

// MARK: - Tracing State

enum TracingState: Equatable {
    case idle
    case awaitingTrial(shape: ShapeDescriptor)
    case tracing(shape: ShapeDescriptor)
    case processingResult
    case showingResult(result: TrialResult)
    
    // WHY custom Equatable: TrialResult contains arrays (tracePoints),
    // which makes automatic Equatable synthesis expensive. We only need
    // to compare the case, not the associated values, for SwiftUI diffing.
    static func == (lhs: TracingState, rhs: TracingState) -> Bool {
        switch (lhs, rhs) {
        case (.idle, .idle),
             (.processingResult, .processingResult):
            return true
        case (.awaitingTrial(let a), .awaitingTrial(let b)):
            return a.id == b.id
        case (.tracing(let a), .tracing(let b)):
            return a.id == b.id
        case (.showingResult(let a), .showingResult(let b)):
            return a.id == b.id
        default:
            return false
        }
    }
}

// MARK: - Trace ViewModel

// WHY @Observable over ObservableObject: Swift 6 with
// SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY breaks Combine's
// @Published re-export from SwiftUI. @Observable (iOS 17+) is the modern
// replacement — no Combine dependency, finer-grained change tracking
// (only re-renders views that read the specific property that changed),
// and works natively with Swift 6 strict concurrency.
@MainActor
@Observable
final class TraceViewModel {

    // MARK: - Observable State (observed by Views)
    // WHY no @Published: @Observable tracks all stored properties automatically.
    // private(set) still works — views can read, only the ViewModel can write.

    private(set) var state: TracingState = .idle
    private(set) var currentDeviation: CGFloat = 0
    private(set) var currentProgress: Double = 0
    private(set) var lastVertexHitIndex: Int? = nil
    
    // MARK: - Services (injected via protocols)
    
    private let haptic: any HapticServiceProtocol
    private let audio: any AudioServiceProtocol
    private let logging: any LoggingServiceProtocol
    private let logger = Logger(subsystem: "com.shapetracer.hfm", category: "ViewModel")
    
    // MARK: - Internal State
    
    private var pathSamples: [CGPoint] = []
    private var lastPosition: CGPoint = .zero
    private var lastTimestamp: TimeInterval = 0
    private var pendingPoints: [TracePoint] = []
    private var lastFlushTime: TimeInterval = 0
    private var hitVertices: Set<Int> = []
    
    // WHY participantID here: in a real study, this would come from a
    // login screen or configuration. For the demo, a default value works.
    // The architecture supports changing it without touching any other code.
    var participantID: String = "demo-participant"
    
    // MARK: - Init
    
    init(hapticService: any HapticServiceProtocol,
         audioService: any AudioServiceProtocol,
         loggingService: any LoggingServiceProtocol) {
        self.haptic = hapticService
        self.audio = audioService
        self.logging = loggingService
    }
    
    // MARK: - Shape Selection
    
    func selectShape(_ type: ShapeType, in viewSize: CGSize) {
        let boundingRect = CGRect(origin: .zero, size: viewSize)

        let vertices: [CGPoint]
        switch type {
        case .square:
            let rect = PathSampler.centeredSquareRect(in: boundingRect)
            vertices = [
                CGPoint(x: rect.minX, y: rect.minY),
                CGPoint(x: rect.maxX, y: rect.minY),
                CGPoint(x: rect.maxX, y: rect.maxY),
                CGPoint(x: rect.minX, y: rect.maxY),
            ]
        case .circle:
            vertices = []
        case .triangle:
            vertices = PathSampler.triangleVertices(in: boundingRect)
        case .rectangle:
            vertices = PathSampler.rectangleVertices(in: boundingRect)
        case .star:
            vertices = PathSampler.starVertices(in: boundingRect)
        }
        
        let shape = ShapeDescriptor(
            type: type,
            boundingRect: boundingRect,
            vertices: vertices
        )
        
        pathSamples = PathSampler.samplePoints(for: shape)
        state = .awaitingTrial(shape: shape)
        hitVertices = []
        
        logger.info("Shape selected: \(type.rawValue), \(self.pathSamples.count) path samples")
    }
    
    // MARK: - Trial Lifecycle
    
    func prepareFeedbackEngines() async {
        do {
            try await haptic.prepare()
            try await audio.start()
        } catch {
            logger.error("Failed to prepare feedback engines: \(error.localizedDescription)")
        }
    }
    
    func fingerDown(at position: CGPoint) {
        guard case .awaitingTrial(let shape) = state else { return }

        state = .tracing(shape: shape)
        lastPosition = position
        lastTimestamp = ProcessInfo.processInfo.systemUptime
        pendingPoints = []
        lastFlushTime = lastTimestamp
        hitVertices = []
        currentDeviation = 0
        currentProgress = 0
        lastVertexHitIndex = nil

        // WHY set amplitude immediately: audio engine starts with amplitude 0.
        // Without this, there's silence until the first fingerMoved processes.
        // Setting it here ensures the tone is audible from the first touch.
        audio.setAmplitude(AudioConstants.onPathAmplitude)
        
        Task {
            await logging.beginTrial(shape: shape, participantID: participantID)
        }
        
        logger.info("Trial started")
    }
    
    func fingerMoved(to position: CGPoint, in viewSize: CGSize) {
        guard case .tracing(let shape) = state else { return }
        guard !pathSamples.isEmpty else { return }
        
        let now = ProcessInfo.processInfo.systemUptime
        let deltaTime = now - lastTimestamp
        
        // MARK: Geometry calculations
        let deviation = GeometryEngine.deviation(from: position, toPathSamples: pathSamples)
        let progress = GeometryEngine.pathProgress(from: position, pathSamples: pathSamples)
        let speed = GeometryEngine.velocity(from: lastPosition, to: position, deltaTime: deltaTime)
        
        // MARK: Audio — pitch maps to Y position
        // WHY inverted Y: screen Y increases downward, but humans associate
        // "up = high pitch." Inverting creates the natural spatial metaphor.
        let normalizedY = Float(1.0 - position.y / viewSize.height)
        let frequency = AudioConstants.minFrequencyHz +
            normalizedY * (AudioConstants.maxFrequencyHz - AudioConstants.minFrequencyHz)
        audio.setFrequency(frequency)
        
        // MARK: Haptics — intensity maps to deviation
        let absDeviation = abs(deviation)
        let deviationRatio = Float(min(absDeviation / GeometryConstants.maximumToleratedDeviationPoints, 1.0))
        let intensity = HapticConstants.correctPathIntensity +
            deviationRatio * (HapticConstants.maxDeviationIntensity - HapticConstants.correctPathIntensity)
        let sharpness = HapticConstants.baseSharpness * (1.0 - deviationRatio) +
            HapticConstants.vertexSharpness * deviationRatio
        haptic.updateContinuous(intensity: intensity, sharpness: sharpness)
        
        // MARK: Vertex detection
        if let vertexIndex = GeometryEngine.nearestVertex(
            to: position,
            vertices: shape.vertices,
            radius: HapticConstants.vertexHitRadiusPoints
        ) {
            // WHY hitVertices set: prevent re-triggering the same vertex 60 times
            // per second while the finger lingers near a corner. One trigger per
            // vertex per trial — after that, continuous feedback only.
            if !hitVertices.contains(vertexIndex) {
                hitVertices.insert(vertexIndex)
                haptic.triggerVertex(index: vertexIndex)
                audio.setAmplitude(AudioConstants.vertexAmplitude)
                lastVertexHitIndex = vertexIndex
                
                let event = VertexEvent(
                    vertexIndex: vertexIndex,
                    timestamp: now,
                    fingerPosition: position,
                    deviationAtHit: absDeviation
                )
                Task { await logging.recordVertexHit(event) }
                
                // WHY announcement: VoiceOver users can't see the visual flash.
                // Audio announcement confirms they hit a landmark.
                let remaining = shape.vertices.count - hitVertices.count
                let announcement = remaining > 0
                    ? "Corner \(vertexIndex + 1) reached. \(remaining) remaining."
                    : "Corner \(vertexIndex + 1) reached. All corners hit!"
                UIAccessibility.post(
                    notification: .announcement,
                    argument: announcement
                )
            }
        } else {
            // WHY deviation-scaled amplitude: on-path = steady moderate volume,
            // off-path = volume rises with distance. Louder = "you're going wrong."
            // This gives the user TWO audio cues: pitch (Y position) and volume (accuracy).
            let amplitude = AudioConstants.onPathAmplitude +
                deviationRatio * (AudioConstants.offPathMaxAmplitude - AudioConstants.onPathAmplitude)
            audio.setAmplitude(amplitude)
        }
        
        // MARK: Record trace point
        let point = TracePoint(
            position: position,
            timestamp: now,
            deviationFromPath: deviation,
            pathProgress: progress,
            velocity: speed
        )
        pendingPoints.append(point)
        
        // MARK: Update published state
        currentDeviation = deviation
        currentProgress = progress
        lastPosition = position
        lastTimestamp = now
        
        // MARK: Batch flush to logging actor
        // WHY batch: 60 actor hops/second is wasteful. Flushing every 100ms
        // batches ~6 points per hop — 10x fewer context switches.
        if now - lastFlushTime > 0.1 {
            let pointsToFlush = pendingPoints
            pendingPoints = []
            lastFlushTime = now
            Task {
                for point in pointsToFlush {
                    await logging.recordPoint(point)
                }
            }
        }
    }
    
    func fingerLifted() {
        guard case .tracing = state else { return }
        
        state = .processingResult
        
        // Stop feedback immediately — causality principle
        haptic.stopContinuous()
        audio.setAmplitude(0)
        
        // Flush remaining buffered points before ending trial
        let remainingPoints = pendingPoints
        pendingPoints = []
        
        Task {
            for point in remainingPoints {
                await logging.recordPoint(point)
            }
            
            do {
                let result = try await logging.endTrial()
                state = .showingResult(result: result)
                logger.info("Trial completed — deviation: \(result.meanAbsoluteDeviation, format: .fixed(precision: 1))pt")

                // WHY announce full summary: BLV users can't read the ResultView
                // visually. This spoken summary gives them immediate, independent
                // understanding of their performance — making the research
                // instrument itself accessible, not just the UI chrome.
                let summary = trialSummaryAnnouncement(result)
                UIAccessibility.post(notification: .announcement, argument: summary)
            } catch LoggingError.trialTooShort {
                logger.info("Trial too short — discarded")
                // Return to awaiting so user can try again
                if case .processingResult = state {
                    state = .idle
                }
            } catch {
                logger.error("End trial failed: \(error.localizedDescription)")
                state = .idle
            }
        }
    }
    
    // MARK: - Navigation
    
    func returnToHome() {
        state = .idle
        currentDeviation = 0
        currentProgress = 0
        lastVertexHitIndex = nil
    }
    
    func tryAgain() {
        guard case .showingResult(let result) = state else { return }
        selectShape(result.shape.type, in: result.shape.boundingRect.size)
    }
    
    // MARK: - Accessibility Announcements

    /// Builds a spoken summary of the trial for VoiceOver users.
    /// WHY a full sentence: individual metric labels ("3.8 pt") mean nothing
    /// without context. A natural sentence ("Your accuracy was 3.8 points,
    /// which is excellent") gives BLV users the same understanding a sighted
    /// user gets from scanning the ResultView at a glance.
    private func trialSummaryAnnouncement(_ result: TrialResult) -> String {
        let shapeName = result.shape.type.displayName
        let accuracy = String(format: "%.1f", result.meanAbsoluteDeviation)
        let time = String(format: "%.1f", result.completionTime)
        let vertexTotal = result.shape.vertices.count
        let vertexHit = result.vertexHitCount

        let qualityWord: String
        if result.meanAbsoluteDeviation < 10 { qualityWord = "excellent" }
        else if result.meanAbsoluteDeviation < 25 { qualityWord = "good" }
        else if result.meanAbsoluteDeviation < 50 { qualityWord = "fair" }
        else { qualityWord = "needs practice" }

        var summary = "\(shapeName) trace complete. "
        summary += "Accuracy \(accuracy) points, \(qualityWord). "
        summary += "Time \(time) seconds. "

        if vertexTotal > 0 {
            summary += "\(vertexHit) of \(vertexTotal) corners hit. "
        }

        if result.trialWasAbandoned {
            summary += "Trail was incomplete."
        }

        return summary
    }

    // MARK: - Cleanup

    func tearDownEngines() {
        haptic.tearDown()
        audio.stop()
    }
}
