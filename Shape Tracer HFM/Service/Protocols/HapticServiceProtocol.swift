//
//  HapticServiceProtocol.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import Foundation

// MARK: - Haptic Service Protocol
// WHY @MainActor: CHHapticEngine must be created and controlled from one
// thread. Since the ViewModel is @MainActor and calls haptic methods in
// response to touch events, constraining the protocol to @MainActor
// eliminates accidental cross-thread calls without manual synchronization.

@MainActor
protocol HapticServiceProtocol: AnyObject {
    
    /// Prepares the haptic engine. Call once at view appear.
    /// Engine start has ~50ms latency — do it before the first trial, not during.
    func prepare() async throws
    
    /// Updates running continuous haptic each frame.
    /// intensity [0,1]: maps to proximity — higher = further from path.
    /// sharpness [0,1]: maps to texture — higher = closer to path.
    func updateContinuous(intensity: Float, sharpness: Float)
    
    /// Fires enhanced vertex landmark pattern.
    /// WHY separate from updateContinuous: vertex feedback must be
    /// perceptually distinct — a transient burst, not a parameter change.
    func triggerVertex(index: Int)
    
    /// Stops continuous pattern. Call on finger lift or trial end.
    func stopContinuous()
    
    /// Fully tears down the engine. Call on view disappear.
    /// WHY explicit teardown: CHHapticEngine holds an audio session
    /// reference. Not releasing it blocks other apps' audio.
    func tearDown()
    
    /// False in Simulator or devices without Taptic Engine.
    /// ViewModel must not fail trials when this is false.
    var isAvailable: Bool { get }
}

