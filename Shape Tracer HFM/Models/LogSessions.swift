//
//  LogSessions.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import Foundation

struct SessionLog: Codable, Sendable {
    let sessionID: UUID
    
    // WHY Date here but TimeInterval in TracePoint: session export
    // needs a human-readable wall-clock timestamp for filing/labeling.
    // Within-trial timing uses monotonic time for accuracy.
    // These serve different purposes — don't unify them.
    let exportTimestamp: Date
    
    // WHY device metadata: Taptic Engine strength varies across iPhone
    // generations. Screen size affects shape dimensions in points.
    // Without this, hardware becomes a confounding variable that
    // researchers can't control for in analysis.
    let appVersion: String
    let deviceModel: String
    let osVersion: String
    
    let participantID: String
    let trials: [TrialResult]
}
