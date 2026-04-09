//
//  FeedbackOverlayView.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import SwiftUI

// MARK: - Feedback Overlay View
// WHY separate overlay: deviation text and progress indicator must not
// interfere with DragGesture on the canvas. Overlaying with
// allowsHitTesting(false) lets touches pass through to the canvas.

struct FeedbackOverlayView: View {
    @Environment(TraceViewModel.self) var viewModel
    
    var body: some View {
        VStack {
            // MARK: - Deviation Indicator
            HStack(spacing: 8) {
                Circle()
                    .fill(deviationColor)
                    .frame(width: 12, height: 12)
                
                Text(deviationText)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(.ultraThinMaterial)
            .clipShape(Capsule())
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Tracing deviation: \(deviationText)")
            .accessibilityHint("Shows how far your finger is from the correct path")
            .accessibilityValue(deviationQuality)
            
            Spacer()
            
            // MARK: - Progress Bar
            ProgressView(value: viewModel.currentProgress)
                .tint(.white)
                .padding(.horizontal, 32)
                .accessibilityLabel("Tracing progress")
                .accessibilityHint("Shows how much of the shape you have traced")
                .accessibilityValue("\(Int(viewModel.currentProgress * 100)) percent complete")
        }
        .padding(.top, 16)
        .padding(.bottom, 24)
        .allowsHitTesting(false)
        // WHY allowsHitTesting(false): overlay is purely visual.
        // Without this, it would intercept touches meant for the canvas.
    }
    
    // MARK: - Computed Properties
    
    private var deviationColor: Color {
        let absDeviation = abs(viewModel.currentDeviation)
        let ratio = min(absDeviation / GeometryConstants.maximumToleratedDeviationPoints, 1.0)
        return Color(red: ratio, green: 1.0 - ratio, blue: 0)
    }
    
    private var deviationText: String {
        let absDeviation = abs(viewModel.currentDeviation)
        return String(format: "%.1f pt", absDeviation)
    }
    
    private var deviationQuality: String {
        let absDeviation = abs(viewModel.currentDeviation)
        if absDeviation < 10 { return "Excellent" }
        if absDeviation < 25 { return "Good" }
        if absDeviation < 50 { return "Fair" }
        return "Off path"
    }
}
