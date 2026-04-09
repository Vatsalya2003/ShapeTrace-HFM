//
//  MockLoggingService.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import Foundation
import CoreGraphics
@testable import Shape_Tracer_HFM

final class MockLoggingService: LoggingServiceProtocol, @unchecked Sendable {
    
    // MARK: - Call Recording
    
    var beginTrialCalls: [(shape: ShapeDescriptor, participantID: String)] = []
    var recordedPoints: [TracePoint] = []
    var recordedVertexEvents: [VertexEvent] = []
    var endTrialCallCount = 0

    // MARK: - Configurable Returns

    var stubbedTrialResult: TrialResult?
    var endTrialError: Error?
    
    // MARK: - Protocol Conformance
    
    func beginTrial(shape: ShapeDescriptor, participantID: String) async {
        beginTrialCalls.append((shape, participantID))
    }
    
    func recordPoint(_ point: TracePoint) async {
        recordedPoints.append(point)
    }
    
    func recordVertexHit(_ event: VertexEvent) async {
        recordedVertexEvents.append(event)
    }
    
    func endTrial() async throws -> TrialResult {
        endTrialCallCount += 1
        if let error = endTrialError { throw error }
        guard let result = stubbedTrialResult else {
            fatalError("MockLoggingService.endTrial() called but stubbedTrialResult not set")
        }
        return result
    }
    
}
