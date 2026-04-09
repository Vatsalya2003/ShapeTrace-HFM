//
//  HapticService.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import CoreHaptics
import os.log

// MARK: - Haptic Service
// WHY CHHapticEngine over UIImpactFeedbackGenerator: parametric control
// over intensity and sharpness enables continuous feedback that maps
// directly to tracing deviation — impossible with preset impact styles.

@MainActor
final class HapticService: HapticServiceProtocol {
    
    // MARK: - State
    
    private var engine: CHHapticEngine?
    private var continuousPlayer: CHHapticAdvancedPatternPlayer?
    private let logger = Logger(subsystem: "com.shapetracer.hfm", category: "Haptics")
    
    private(set) var isAvailable: Bool = false
    
    // MARK: - Engine Lifecycle
    
    func prepare() async throws {
        // WHY check supportsHaptics first: Simulator and iPod Touch return false.
        // Attempting to create CHHapticEngine on unsupported hardware throws.
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            logger.info("Device does not support haptics — service disabled")
            isAvailable = false
            return
        }
        
        do {
            let engine = try CHHapticEngine()
            
            // WHY stoppedHandler: engine can stop due to audio session interruption
            // (phone call, Siri). Without handling this, all haptics silently die.
            engine.stoppedHandler = { [weak self] reason in
                Task { @MainActor in
                    self?.logger.warning("Haptic engine stopped: \(String(describing: reason))")
                }
            }
            
            // WHY resetHandler: after system reset, engine must be restarted.
            // Without this, the engine object exists but produces no output —
            // a silent failure that's extremely hard to debug.
            engine.resetHandler = { [weak self] in
                Task { @MainActor in
                    self?.logger.info("Haptic engine reset — restarting")
                    try? self?.engine?.start()
                }
            }
            
            try await engine.start()
            self.engine = engine
            self.isAvailable = true
            
            try createContinuousPlayer()
            
            logger.info("Haptic engine prepared and started")
        } catch {
            logger.error("Failed to prepare haptic engine: \(error.localizedDescription)")
            isAvailable = false
            throw error
        }
    }
    
    // MARK: - Continuous Feedback
    
    func updateContinuous(intensity: Float, sharpness: Float) {
        guard isAvailable, let player = continuousPlayer else { return }
        
        // WHY CHHapticDynamicParameter at CHHapticTimeImmediate: updates the
        // running pattern THIS frame, not "at some future time." Causality
        // principle — user feels the change exactly when their finger moves.
        let intensityParam = CHHapticDynamicParameter(
            parameterID: .hapticIntensityControl,
            value: intensity,
            relativeTime: CHHapticTimeImmediate
        )
        let sharpnessParam = CHHapticDynamicParameter(
            parameterID: .hapticSharpnessControl,
            value: sharpness,
            relativeTime: CHHapticTimeImmediate
        )
        
        do {
            try player.sendParameters([intensityParam, sharpnessParam], atTime: CHHapticTimeImmediate)
        } catch {
            // WHY catch silently: haptic parameter failures are non-fatal.
            // Logging every failed frame at 60 Hz would flood the console.
            // Log once on first failure, then suppress.
            logger.debug("Parameter send failed: \(error.localizedDescription)")
        }
    }
    
    func triggerVertex(index: Int) {
        guard isAvailable, let engine = engine else { return }
        
        // WHY separate transient pattern: vertex feedback must feel distinct
        // from continuous guidance. A sharp transient burst at max intensity
        // creates a "click" that BLV users recognize as a spatial landmark.
        do {
            let sharpTransient = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: HapticConstants.vertexIntensity),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: HapticConstants.vertexSharpness)
                ],
                relativeTime: 0
            )
            
            // WHY double pulse: two transients 60ms apart create a distinctive
            // "double tap" feel that's perceptually different from the single
            // continuous vibration. Users learn to associate it with corners.
            let secondPulse = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: HapticConstants.vertexIntensity),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: HapticConstants.vertexSharpness)
                ],
                relativeTime: HapticConstants.vertexPatternDuration / 2.0
            )
            
            let pattern = try CHHapticPattern(events: [sharpTransient, secondPulse], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            logger.error("Vertex haptic failed: \(error.localizedDescription)")
        }
    }
    
    func stopContinuous() {
        guard let player = continuousPlayer else { return }
        
        do {
            try player.stop(atTime: CHHapticTimeImmediate)
        } catch {
            // WHY catch: error -4806 occurs if engine already stopped.
            // Non-fatal — the user experience is correct (no vibration).
            logger.debug("Stop continuous failed: \(error.localizedDescription)")
        }
    }
    
    func tearDown() {
        continuousPlayer = nil
        engine?.stop()
        engine = nil
        isAvailable = false
        logger.info("Haptic engine torn down")
    }
    
    // MARK: - Private
    
    private func createContinuousPlayer() throws {
        guard let engine = engine else { return }
        
        // WHY long duration: the continuous event runs for the entire trial.
        // 30 seconds is an upper bound — we stop it explicitly on finger lift.
        // CHHapticEngine requires a finite duration; infinity is not accepted.
        let continuousEvent = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: HapticConstants.correctPathIntensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: HapticConstants.baseSharpness)
            ],
            relativeTime: 0,
            duration: 30.0
        )
        
        let pattern = try CHHapticPattern(events: [continuousEvent], parameters: [])
        continuousPlayer = try engine.makeAdvancedPlayer(with: pattern)
        
        // WHY start immediately after creation: the player begins in a paused state.
        // Starting it here means updateContinuous() can send parameters right away
        // without a separate "resume" step.
        try continuousPlayer?.start(atTime: CHHapticTimeImmediate)
    }
}
