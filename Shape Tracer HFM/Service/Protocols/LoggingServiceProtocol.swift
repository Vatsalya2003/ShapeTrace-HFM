//
//  LoggingServiceProtocol.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import Foundation

// MARK: - Logging Service Protocol
// WHY Sendable (not @MainActor): the concrete implementation is an actor,
// which is inherently Sendable. The ViewModel (@MainActor) calls these
// methods with `await`, crossing the actor boundary safely.
// AnyObject because the service accumulates state across a trial's lifetime.

protocol LoggingServiceProtocol: AnyObject, Sendable {
    
    /// Creates a new trial context. Must be called before recordPoint.
    /// Resets internal buffers from any previous trial.
    func beginTrial(shape: ShapeDescriptor, participantID: String) async
    
    /// Appends a single finger sample. Called ~60 times/second.
    /// WHY async: the concrete actor serializes writes. The await hop
    /// from @MainActor is ~1µs — cheaper than a DispatchQueue.
    func recordPoint(_ point: TracePoint) async
    
    /// Records a vertex contact event.
    /// WHY not batched like points: vertex timestamps must be precise
    /// for landmark timing analysis. Batching adds up to 100ms delay.
    func recordVertexHit(_ event: VertexEvent) async
    
    /// Closes current trial, computes Fitts' Law metrics, returns result.
    /// Clears internal buffer for next trial.
    func endTrial() async throws -> TrialResult
    
    /// Serializes all trials to JSON in Documents directory.
    /// Returns file URL for sharing via ShareLink.
    func exportSession() async throws -> URL
}
