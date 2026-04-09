//
//  TraceView.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import SwiftUI

// MARK: Trace View

struct TraceView: View {
    @Environment(TraceViewModel.self) var viewModel
    let shape: ShapeDescriptor

    var body: some View {
        // Using DirectTouchContainer: wraps the entire tracing screen with
        // UIAccessibilityTraits.allowsDirectInteraction. This is the only
        // reliable way to make VoiceOver pass continuous drag gestures through
        // to SwiftUI's DragGesture. Without it, VoiceOver intercepts single-finger
        // drags for its own navigation, making tracing impossible.
        DirectTouchContainer {
            ZStack {
                TraceCanvasView(shape: shape)

                if case .tracing = viewModel.state {
                    FeedbackOverlayView()
                }
            }
        }
        .task {
            await viewModel.prepareFeedbackEngines()
            // Using announce immediately: VoiceOver user lands on this screen
            // and instantly knows what to do — no swiping to find a button.
            UIAccessibility.post(
                notification: .announcement,
                argument: "Tracing \(shape.type.displayName). Touch and drag anywhere to trace."
            )
        }
        .onDisappear {
            viewModel.tearDownEngines()
        }
        // Using hide status bar: prevents VoiceOver from focusing on
        // time/battery/network. The canvas becomes the only element.
        .ignoresSafeArea()
        .statusBarHidden(true)
    }
}
