//
//  MockAudioService.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import Foundation
import CoreGraphics
@testable import Shape_Tracer_HFM

@MainActor
final class MockAudioService: AudioServiceProtocol {
    
    // MARK: - Call Recording
    
    var startCallCount = 0
    var frequencyHistory: [Float] = []
    var amplitudeHistory: [Float] = []
    var stopCallCount = 0
    
    // MARK: - Configurable Behavior
    
    var isRunning: Bool = false
    var startError: Error?
    
    // MARK: - Protocol Conformance
    
    func start() async throws {
        if let error = startError { throw error }
        startCallCount += 1
        isRunning = true
    }
    
    func setFrequency(_ hz: Float) {
        frequencyHistory.append(hz)
    }
    
    func setAmplitude(_ amplitude: Float) {
        amplitudeHistory.append(amplitude)
    }
    
    func stop() {
        stopCallCount += 1
        isRunning = false
    }
}
