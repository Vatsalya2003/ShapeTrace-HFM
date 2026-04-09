//
//  LoggingService.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import Foundation
internal import CoreGraphics

// MARK: - Logging Service
// WHY actor: finger samples arrive at ~60 Hz. Array appends and metric
// computation must be serialized without blocking the main thread.
// Actor isolation gives compiler-guaranteed thread safety with zero locks.

actor LoggingService: LoggingServiceProtocol {
    
    // MARK: - State
    
    private var currentShape: ShapeDescriptor?
    private var currentParticipantID: String = ""
    private var tracePoints: [TracePoint] = []
    private var vertexEvents: [VertexEvent] = []
    private var trialStartTime: TimeInterval = 0
    private var completedTrials: [TrialResult] = []
    
    // MARK: - Trial Lifecycle
    
    func beginTrial(shape: ShapeDescriptor, participantID: String) {
        // WHY clear buffers here: ensures no leftover data from a previous
        // trial leaks into the new one. Defensive reset — even if endTrial()
        // was called correctly, belt-and-suspenders for data integrity.
        currentShape = shape
        currentParticipantID = participantID
        tracePoints = []
        vertexEvents = []
        trialStartTime = ProcessInfo.processInfo.systemUptime
    }
    
    func recordPoint(_ point: TracePoint) {
        tracePoints.append(point)
    }
    
    func recordVertexHit(_ event: VertexEvent) {
        vertexEvents.append(event)
    }
    
    func endTrial() throws -> TrialResult {
        guard let shape = currentShape else {
            throw LoggingError.noActiveTrialToEnd
        }
        
        let endTime = ProcessInfo.processInfo.systemUptime
        let completionTime = endTime - trialStartTime
        
        // WHY check minimum duration: accidental taps produce sub-second
        // "trials" with 1-2 data points. These pollute datasets.
        guard completionTime >= TrialConstants.minimumTrialDurationSeconds else {
            throw LoggingError.trialTooShort(duration: completionTime)
        }
        
        let result = TrialResult(
            id: UUID(),
            participantID: currentParticipantID,
            shape: shape,
            startTime: trialStartTime,
            endTime: endTime,
            tracePoints: tracePoints,
            vertexEvents: vertexEvents,
            meanAbsoluteDeviation: computeMeanAbsoluteDeviation(),
            meanSpeed: computeMeanSpeed(),
            airTime: computeAirTime(),
            completionTime: completionTime,
            vertexHitCount: vertexEvents.count,
            sizeConsistencyScore: computeSizeConsistency(),
            trialWasAbandoned: computeWasAbandoned()
        )
        
        completedTrials.append(result)
        
        // Clear for next trial
        currentShape = nil
        tracePoints = []
        vertexEvents = []
        
        return result
    }
    
    func exportSession() throws -> URL {
        let session = SessionLog(
            sessionID: UUID(),
            exportTimestamp: Date(),
            appVersion: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "unknown",
            deviceModel: deviceModelIdentifier(),
            osVersion: ProcessInfo.processInfo.operatingSystemVersionString,
            participantID: currentParticipantID,
            trials: completedTrials
        )
        
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        // WHY .prettyPrinted + .sortedKeys: researchers open these files
        // in text editors and diff tools. Readable JSON with stable key
        // ordering makes manual inspection and version control practical.
        encoder.dateEncodingStrategy = .iso8601
        
        let data = try encoder.encode(session)
        
        let fileName = "ShapeTrace_\(session.sessionID.uuidString.prefix(8))_\(ISO8601DateFormatter().string(from: Date())).json"
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(fileName)
        
        try data.write(to: url, options: .atomic)
        // WHY .atomic: writes to a temp file first, then renames. If the
        // app crashes mid-write, you get either the complete file or nothing —
        // never a corrupted partial file. Critical for research data integrity.
        
        return url
    }
    
    // MARK: - Metric Computation
    
    private func computeMeanAbsoluteDeviation() -> CGFloat {
        guard !tracePoints.isEmpty else { return 0 }
        let totalDeviation = tracePoints.reduce(CGFloat(0)) { $0 + abs($1.deviationFromPath) }
        return totalDeviation / CGFloat(tracePoints.count)
    }
    
    private func computeMeanSpeed() -> CGFloat {
        guard !tracePoints.isEmpty else { return 0 }
        let totalSpeed = tracePoints.reduce(CGFloat(0)) { $0 + $1.velocity }
        return totalSpeed / CGFloat(tracePoints.count)
    }
    
    private func computeAirTime() -> TimeInterval {
        // WHY: "air time" = gaps where no data was recorded.
        // If the expected interval is ~16ms (60 Hz) but the actual gap
        // is > 100ms, the finger was likely lifted off screen.
        guard tracePoints.count >= 2 else { return 0 }
        
        let gapThreshold: TimeInterval = 0.1 // 100ms = clearly a finger lift, not jitter
        var totalAirTime: TimeInterval = 0
        
        for i in 1..<tracePoints.count {
            let gap = tracePoints[i].timestamp - tracePoints[i - 1].timestamp
            if gap > gapThreshold {
                totalAirTime += gap
            }
        }
        
        return totalAirTime
    }
    
    private func computeSizeConsistency() -> Double {
        // WHY bounding box comparison: if the user's trace stays tight to the
        // template, its bounding box matches. Large deviation = inconsistent size.
        guard !tracePoints.isEmpty, let shape = currentShape else { return 0 }
        
        let xs = tracePoints.map { $0.position.x }
        let ys = tracePoints.map { $0.position.y }
        
        guard let minX = xs.min(), let maxX = xs.max(),
              let minY = ys.min(), let maxY = ys.max() else { return 0 }
        
        let traceWidth = maxX - minX
        let traceHeight = maxY - minY
        let expectedWidth = shape.boundingRect.width
        let expectedHeight = shape.boundingRect.height
        
        guard expectedWidth > 0, expectedHeight > 0 else { return 0 }
        
        let widthRatio = traceWidth / expectedWidth
        let heightRatio = traceHeight / expectedHeight
        
        // WHY average of ratios: a perfect trace returns 1.0.
        // Values > 1 = trace was larger. Values < 1 = trace was smaller.
        return (Double(widthRatio) + Double(heightRatio)) / 2.0
    }
    
    private func computeWasAbandoned() -> Bool {
        // WHY max progress not last point: on a closed path (circle, square),
        // completing the full loop brings the finger back near the start.
        // The last point's progress wraps to ~0.0, which looks like "barely
        // started." Tracking the maximum progress ever reached avoids this —
        // if progress hit 0.9 at any point during the trace, the user
        // completed the shape even if their final position wraps around.
        guard !tracePoints.isEmpty else { return true }
        let maxProgress = tracePoints.map(\.pathProgress).max() ?? 0
        return maxProgress < 0.9
    }
    
    // MARK: - Helpers
    
    private func deviceModelIdentifier() -> String {
        var systemInfo = utsname()
        uname(&systemInfo)
        return withUnsafePointer(to: &systemInfo.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: 1) {
                String(validatingCString: $0) ?? "unknown"
            }
        }
    }
}

// MARK: - Errors

enum LoggingError: Error, LocalizedError {
    case noActiveTrialToEnd
    case trialTooShort(duration: TimeInterval)
    
    var errorDescription: String? {
        switch self {
        case .noActiveTrialToEnd:
            return "No active trial to end. Call beginTrial() first."
        case .trialTooShort(let duration):
            return "Trial duration \(String(format: "%.2f", duration))s is below minimum \(TrialConstants.minimumTrialDurationSeconds)s."
        }
    }
}
