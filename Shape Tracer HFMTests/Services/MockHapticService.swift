//
//  MockHapticService.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import Foundation
import CoreGraphics
@testable import Shape_Tracer_HFM

@MainActor
final class MockHapticService: HapticServiceProtocol {
    
    // MARK: - Call Recording
    
    var prepareCallCount = 0
    var updateContinuousHistory: [(intensity: Float, sharpness: Float)] = []
    var triggerVertexCalls: [Int] = []
    var stopContinuousCallCount = 0
    var tearDownCallCount = 0
    
    // MARK: - Configurable Behavior
    
    /// Set to true to simulate a device without Taptic Engine (e.g., Simulator)
    var isAvailable: Bool = true
    
    /// Set to non-nil to make prepare() throw, simulating engine failure
    var prepareError: Error?
    
    // MARK: - Protocol Conformance
    
    func prepare() async throws {
        if let error = prepareError { throw error }
        prepareCallCount += 1
    }
    
    func updateContinuous(intensity: Float, sharpness: Float) {
        updateContinuousHistory.append((intensity, sharpness))
    }
    
    func triggerVertex(index: Int) {
        triggerVertexCalls.append(index)
    }
    
    func stopContinuous() {
        stopContinuousCallCount += 1
    }
    
    func tearDown() {
        tearDownCallCount += 1
    }
}
