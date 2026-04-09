//
//  Shape_Tracer_HFMApp.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import SwiftUI

// MARK: App Entry Point (Composition Root)
// Using all services created here: this is the single place that decides
// which implementations to use. Production: real services. Tests: mocks.
// No other file in the app creates a service — they only receive protocols.
// This prevents duplicate AVAudioSession activations and ensures one
// CHHapticEngine instance exists app-wide.

@main
struct Shape_Tracer_HFMApp: App {
    
    // Using @State with @Observable: with @Observable (Swift 5.9+ / iOS 17+),
    // @State replaces @StateObject. @State keeps the ViewModel alive across
    // view re-renders — same lifecycle guarantee, no Combine dependency.
    @State private var viewModel: TraceViewModel

    init() {
        let haptic = HapticService()
        let audio = AudioService()
        let logging = LoggingService()

        _viewModel = State(initialValue: TraceViewModel(
            hapticService: haptic,
            audioService: audio,
            loggingService: logging
        ))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(viewModel)
        }
    }
}
