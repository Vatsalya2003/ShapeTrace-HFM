//
//  AudioServiceProtocol.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import Foundation

// MARK: - Audio Service Protocol
// WHY @MainActor: same reasoning as HapticServiceProtocol. AVAudioEngine's
// control methods (start/stop) must be called from a consistent thread.
// The render block runs on its own real-time thread internally — that's
// AVAudioEngine's responsibility, not ours.

@MainActor
protocol AudioServiceProtocol: AnyObject {
    
    /// Configures AVAudioSession with .measurement category and starts engine.
    /// WHY .measurement: bypasses system audio processing (EQ, ducking,
    /// spatial audio). For sonification research, we need raw unprocessed
    /// output — system effects would alter the frequency the user perceives,
    /// corrupting the spatial-to-pitch mapping.
    func start() async throws
    
    /// Sets sine oscillator frequency in Hz.
    /// WHY Hz not "pitch": Hz is the physical parameter. The caller
    /// (ViewModel) computes Hz from screen Y position. This service
    /// doesn't know about screen coordinates — separation of concerns.
    func setFrequency(_ hz: Float)
    
    /// Sets master amplitude [0, 1].
    /// Used for vertex swell (louder at landmarks) and fade-out on finger lift.
    func setAmplitude(_ amplitude: Float)
    
    /// Stops synthesis and deactivates audio session.
    func stop()
    
    var isRunning: Bool { get }
}
