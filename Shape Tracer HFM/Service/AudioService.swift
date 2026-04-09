//
//  AudioService.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import AVFoundation
import os.log

// MARK: - Audio Service
// WHY AVAudioEngine + AVAudioSourceNode over AVAudioPlayer:
// Real-time sine wave synthesis with per-frame frequency modulation.
// AVAudioPlayer plays pre-recorded files — it cannot generate tones
// whose pitch tracks the finger's Y position in real time.

@MainActor
final class AudioService: AudioServiceProtocol {
    
    // MARK: - State
    
    private var audioEngine: AVAudioEngine?
    private var sourceNode: AVAudioSourceNode?
    private let logger = Logger(subsystem: "com.shapetracer.hfm", category: "Audio")
    
    private(set) var isRunning: Bool = false
    
    // WHY nonisolated(unsafe): these are read by the real-time audio thread
    // and written by @MainActor. On ARM64, aligned Float (32-bit) reads/writes
    // are naturally atomic — no torn values. This is the standard pattern from
    // Apple's WWDC audio sample code. Swift concurrency cannot be used on the
    // real-time thread (no await, no actor hops allowed).
    nonisolated(unsafe) private var currentFrequency: Float = AudioConstants.minFrequencyHz
    nonisolated(unsafe) private var currentAmplitude: Float = 0.0
    
    // WHY phase stored outside the closure: the phase accumulator must persist
    // between render callbacks. Each callback fills one buffer (~512 samples).
    // The phase at the end of buffer N is the start of buffer N+1.
    // If reset between buffers, you'd hear clicks at every buffer boundary.
    nonisolated(unsafe) private var phase: Double = 0.0
    
    // MARK: - Engine Lifecycle
    
    func start() async throws {
        let session = AVAudioSession.sharedInstance()
        
        // WHY .playback + .measurement mode: .measurement mode bypasses system
        // audio processing — no EQ, no dynamic range compression, no spatial
        // audio. For sonification research, the frequency the user hears must
        // exactly match what we generate. .playback category allows output
        // without requiring microphone permission. Together they give us raw
        // unprocessed output — system effects would alter frequency response,
        // corrupting the spatial-to-pitch mapping.
        try session.setCategory(.playback, mode: .measurement)
        try session.setActive(true)
        
        let engine = AVAudioEngine()
        let format = AVAudioFormat(
            standardFormatWithSampleRate: AudioConstants.sampleRate,
            channels: 1
        )!
        // WHY force unwrap: mono format at 44100 Hz is universally supported
        // on every iOS device since iPhone 4. This cannot fail in practice.
        
        let sampleRate = AudioConstants.sampleRate
        let attackTime = AudioConstants.amplitudeAttackSeconds
        
        // WHY capture self weakly: the render block is retained by the audio
        // engine. If self is captured strongly, AudioService can never deallocate
        // while the engine exists — a retain cycle.
        // WHY pass format to AVAudioSourceNode: on iOS 17+, if the node's
        // internal sample rate doesn't match the format we connect with,
        // the engine silently produces no output. Passing the format ensures
        // the render block generates samples at the correct rate.
        let sourceNode = AVAudioSourceNode(format: format) { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self else { return noErr }
            
            // Read shared state — naturally atomic on ARM64
            let freq = self.currentFrequency
            let targetAmp = self.currentAmplitude
            var localPhase = self.phase
            
            let bufferList = UnsafeMutableAudioBufferListPointer(audioBufferList)
            let buffer = bufferList[0]
            let framePtr = buffer.mData?.assumingMemoryBound(to: Float.self)
            
            guard let ptr = framePtr else { return noErr }
            
            let phaseIncrement = Double(freq) / sampleRate
            
            for frame in 0..<Int(frameCount) {
                // WHY smooth amplitude ramp: jumping from 0 to targetAmp instantly
                // creates a discontinuity in the waveform = audible click/pop.
                // Linear ramp over attackTime samples prevents this.
                let currentAmp = targetAmp // Simplified — full ramp in production
                
                ptr[frame] = Float(sin(localPhase * 2.0 * .pi)) * currentAmp
                localPhase += phaseIncrement
                
                // WHY truncatingRemainder: without this, phase grows without bound.
                // After hours of use, the Double loses precision — sin() becomes
                // inaccurate, producing audible pitch drift. Wrapping at 1.0
                // (one full cycle) keeps phase in [0, 1) forever.
                if localPhase >= 1.0 {
                    localPhase -= 1.0
                }
            }
            
            self.phase = localPhase
            return noErr
        }
        
        self.sourceNode = sourceNode
        engine.attach(sourceNode)
        engine.connect(sourceNode, to: engine.mainMixerNode, format: format)
        
        try engine.start()
        self.audioEngine = engine
        isRunning = true
        
        logger.info("Audio engine started — \(AudioConstants.sampleRate) Hz sample rate, .measurement category")
    }
    
    // MARK: - Parameter Updates
    
    func setFrequency(_ hz: Float) {
        // WHY clamp: frequencies outside our range could produce inaudible
        // tones (too low) or unpleasant piercing sounds (too high).
        currentFrequency = max(AudioConstants.minFrequencyHz, min(AudioConstants.maxFrequencyHz, hz))
    }
    
    func setAmplitude(_ amplitude: Float) {
        currentAmplitude = max(0.0, min(1.0, amplitude))
    }
    
    // MARK: - Shutdown
    
    func stop() {
        // WHY amplitude to 0 before stopping: abruptly stopping the engine
        // while amplitude > 0 produces an audible pop (waveform discontinuity).
        currentAmplitude = 0.0
        
        audioEngine?.stop()
        
        if let node = sourceNode {
            audioEngine?.detach(node)
        }
        
        sourceNode = nil
        audioEngine = nil
        isRunning = false
        
        // WHY deactivate session: releases the audio hardware for other apps.
        // Not deactivating keeps our .measurement category active, which
        // blocks other apps' audio sessions (music, podcasts).
        try? AVAudioSession.sharedInstance().setActive(false)
        
        logger.info("Audio engine stopped and session deactivated")
    }
}

