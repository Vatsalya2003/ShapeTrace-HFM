//
//  FBConstants.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import Foundation

// MARK: HapticConstants
// WHY nonisolated: constants must be accessible from any isolation context —
// @MainActor ViewModel, nonisolated actor, and the audio render thread.
// Without nonisolated, SWIFT_DEFAULT_ACTOR_ISOLATION makes them @MainActor,
// causing compiler errors when accessed from non-main-actor contexts.
nonisolated enum HapticConstants{
    
    //Correct Path of shape then 0.3 haptic
    static let correctPathIntensity: Float = 0.3
    //incorrect Path of shape then 0.9 haptic drift
    static let maxDeviationIntensity: Float = 0.9
    //CHHapticEngine viration texture 0.4
    static let baseSharpness: Float = 0.4
    //corner/vertices sharp drift haptic 0.95
    static let vertexSharpness: Float = 0.95
    //vertice intensity 1.0
    static let vertexIntensity: Float = 1.0
    static let vertexPatternDuration: TimeInterval = 0.12
    //22pt around half a fingertip width (~44pt tap target / 2)
    //close screen vertext count hitting 22.0
    static let vertexHitRadiusPoints: CGFloat = 22.0
}

// MARK: Geometry Parameters
nonisolated enum GeometryConstants {
    //beyond this 80pt deviation, the user has clearly "lost" the path
    //Logging continues but the trial is flagged for exclusion in analysis
    static let maximumToleratedDeviationPoints: CGFloat = 80.0
    
    //2.0 points sampled per screen point along the path perimeter
    //Higher = more accurate nearest-point lookup but more memory
    //2.0 gives sub-pixel accuracy without noticeable memory cost
    static let pathSampleDensity: CGFloat = 2.0
    
    //shape occupies 65% of the smaller screen dimension.(0.65)
    //Leaves margin for fingers at edges and avoids system gestures
    //(swipe-from-bottom, swipe-from-top) that iOS intercepts
    static let squareSizeFraction: CGFloat = 0.65
    static let circleSizeFraction: CGFloat = 0.65
}

// MARK: Trial Parameters
nonisolated enum TrialConstants {
    //accidental taps produce traces < 1 second.(1.0s)
    //Discarding these prevents junk data in research datasets
    static let minimumTrialDurationSeconds: TimeInterval = 1.0
}

// MARK: Audio Feedback Parameters
nonisolated enum AudioConstants {
    //below 220 Hz, many hearing aids and cochlear implants
    // have "dead regions" frequencies the user physically cannot perceive
    // 220 Hz (A3) is a safe lower bound for most users
    static let minFrequencyHz: Float = 220.0
    
    //two octaves above minimum (220 → 440 → 880).
    //Beyond 880 Hz, pitch discrimination degrades, users can't tell
    //"slightly higher" from "much higher." Two octaves gives a wide
    //perceptual range without crossing into ambiguous territory
    static let maxFrequencyHz: Float = 880.0
    
    //0.008s audio clicks occur when amplitude jumps instantly
    //from 0 to 1 (discontinuity in the waveform). An 8ms attack
    //ramp smooths the transition. Shorter = still clicks. Longer =
    //noticeable delay that breaks causality (feedback feels late).
    static let amplitudeAttackSeconds: Float = 0.008
    
    // WHY 0.95: vertex swell reinforces haptic landmark. Near-max volume
    // creates a clear perceptual "ping" at corners.
    static let vertexAmplitude: Float = 0.95

    // WHY 0.7: on-path volume — clearly audible confirmation that the
    // user is tracing correctly. Higher than before (was 0.5) so the
    // tone is always present and guiding.
    static let onPathAmplitude: Float = 0.7

    // WHY 0.9: off-path volume increases with deviation — louder = "wrong."
    // This maximum is reached at full deviation (80pt off path).
    // The rising volume acts as an auditory warning alongside haptic intensity.
    static let offPathMaxAmplitude: Float = 0.9
    
    //CD-quality sample rate = 44100 . AVAudioEngine default on iOS.
    // Higher rates waste CPU with no perceptual benefit for sine tones.
    static let sampleRate: Double = 44100.0
}

