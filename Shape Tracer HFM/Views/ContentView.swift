//
//  ContentView.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import SwiftUI

// MARK: Content View
// WHY state-driven routing: the ViewModel's TracingState enum is the single
// source of truth for which screen is shown. No NavigationPath to manage,
// no binding booleans, no state synchronization bugs. The view simply
// renders whatever state the ViewModel is in.

struct ContentView: View {
    @Environment(TraceViewModel.self) var viewModel
    
    var body: some View {
        Group {
            switch viewModel.state {
            case .idle:
                HomeView()
                
            case .awaitingTrial(let shape), .tracing(let shape):
                TraceView(shape: shape)
                
            case .processingResult:
                // Using explicit loading state: endTrial() is async (actor hop +
                // metric computation). Without a loading indicator, the screen
                // freezes momentarily — user thinks the app crashed.
                ProgressView("Computing results...")
                    .accessibilityLabel("Processing your tracing results")
                
            case .showingResult(let result):
                ResultView(result: result)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: viewModel.state)
        // Using animation: smooth crossfade between screens instead of abrupt
        // cut. Gentle transitions are less disorienting for all users,
        // especially those with vestibular sensitivities.
    }
}
