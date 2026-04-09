//
//  ResultTrial.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import Foundation

struct TrialResult: Codable, Sendable, Identifiable {
    let id: UUID
    let participantID: String
    let shape: ShapeDescriptor
    let startTime: TimeInterval
    let endTime: TimeInterval
    
    // WHY store raw points in the result: aggregated metrics (mean deviation)
    // lose information. Raw points let researchers compute metrics we didn't
    // anticipate — e.g., deviation variance per edge, acceleration profiles,
    // or per-quadrant accuracy breakdowns.
    let tracePoints: [TracePoint]
    let vertexEvents: [VertexEvent]
    
    // MARK: - Computed Fitts' Law Metrics
    // WHY pre-computed AND raw data: pre-computed for quick display in
    // ResultView, raw data for deep analysis in external tools (R, Python).
    
    // Primary accuracy: average absolute distance from correct path (points)
    let meanAbsoluteDeviation: CGFloat
    
    // Average finger velocity (points/second) for speed-accuracy tradeoff
    let meanSpeed: CGFloat
    
    // Total seconds finger was off screen — measures re-orientation difficulty
    let airTime: TimeInterval
    
    // End-to-end trial duration in seconds
    let completionTime: TimeInterval
    
    // How many of the shape's vertices the user successfully contacted
    let vertexHitCount: Int
    
    // WHY this metric: std deviation of trace bounding box vs expected size.
    // High value = user's traced shape was inconsistently sized, suggesting
    // poor spatial calibration. Important for BLV spatial awareness studies.
    let sizeConsistencyScore: Double
    
    // WHY explicit flag: a lifted finger before path closure isn't a "bad
    // trial" — it's a different kind of data. Researchers may want to
    // analyze abandoned vs completed trials separately, not discard them.
    let trialWasAbandoned: Bool
}

