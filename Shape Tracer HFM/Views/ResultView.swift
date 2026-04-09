//
//  ResultView.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import SwiftUI

// MARK: - Result View

struct ResultView: View {
    @Environment(TraceViewModel.self) var viewModel
    let result: TrialResult

    @State private var showMetrics = false

    private var shapeColor: Color { result.shape.type.themeColor }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {

                // MARK: - Header
                VStack(spacing: 8) {
                    Text("Review Your Tracing")
                        .font(.title.weight(.bold))
                        .accessibilityAddTraits(.isHeader)

                    Text(result.shape.type.displayName)
                        .font(.title3)
                        .foregroundStyle(.secondary)

                    if result.trialWasAbandoned {
                        Label("Trail incomplete", systemImage: "exclamationmark.triangle.fill")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(.orange.opacity(0.1))
                            .clipShape(Capsule())
                            .accessibilityLabel("Trial was incomplete. You lifted your finger before finishing the shape.")
                    }
                }
                .padding(.top, 32)

                // MARK: - Accuracy Hero
                VStack(spacing: 4) {
                    Text("Accuracy")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Text(String(format: "%.1f pt", result.meanAbsoluteDeviation))
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .foregroundStyle(shapeColor)

                    Text(accuracyQuality)
                        .font(.headline)
                        .foregroundStyle(qualityColor(for: accuracyQuality))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
                .background(shapeColor.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .padding(.horizontal, 20)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Accuracy: \(String(format: "%.1f", result.meanAbsoluteDeviation)) points")
                .accessibilityHint("Average deviation from the correct path")
                .accessibilityValue(accuracyQuality)

                // MARK: - Action Buttons
                VStack(spacing: 12) {
                    Button {
                        viewModel.tryAgain()
                    } label: {
                        HStack {
                            Image(systemName: "arrow.counterclockwise")
                            Text("Try Again")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(AccessibleButtonStyle(isPrimary: true, color: shapeColor))
                    .accessibilityLabel("Try Again")
                    .accessibilityHint("Double tap to trace the same shape again")
                    .accessibilityValue(result.shape.type.displayName)

                    Button {
                        viewModel.returnToHome()
                    } label: {
                        HStack {
                            Image(systemName: "chevron.left")
                            Text("Choose Another Shape")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(AccessibleButtonStyle(isPrimary: false, color: shapeColor))
                    .accessibilityLabel("Choose Another Shape")
                    .accessibilityHint("Double tap to return to shape selection")
                    .accessibilityValue("Return to home screen")

                    // MARK: - View Metrics Toggle
                    Button {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            showMetrics.toggle()
                        }
                    } label: {
                        HStack {
                            Image(systemName: showMetrics ? "chevron.up" : "chart.bar.xaxis")
                            Text(showMetrics ? "Hide Metrics" : "View Metrics & Analytics")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(AccessibleButtonStyle(isPrimary: false, color: .secondary))
                    .accessibilityLabel(showMetrics ? "Hide Metrics" : "View Metrics and Analytics")
                    .accessibilityHint("Double tap to \(showMetrics ? "hide" : "show") detailed performance data")
                    .accessibilityValue(showMetrics ? "Expanded" : "Collapsed")
                }
                .padding(.horizontal, 20)

                // MARK: - Expandable Metrics List
                if showMetrics {
                    VStack(spacing: 1) {
                        metricRow(
                            icon: "speedometer",
                            title: "Speed",
                            value: String(format: "%.0f pt/s", result.meanSpeed),
                            description: "Average tracing speed in points per second"
                        )

                        metricRow(
                            icon: "timer",
                            title: "Duration",
                            value: String(format: "%.1fs", result.completionTime),
                            description: "Total time from first touch to finger lift"
                        )

                        metricRow(
                            icon: "diamond.bottomhalf.filled",
                            title: "Vertices Hit",
                            value: "\(result.vertexHitCount) / \(result.shape.vertices.count)",
                            description: "Shape corners successfully contacted"
                        )

                        metricRow(
                            icon: "hand.raised.slash",
                            title: "Air Time",
                            value: String(format: "%.1fs", result.airTime),
                            description: "Time finger was lifted off screen during tracing"
                        )

                        metricRow(
                            icon: "square.resize",
                            title: "Size Match",
                            value: String(format: "%.0f%%", result.sizeConsistencyScore * 100),
                            description: "How closely the traced shape matched the target size"
                        )

                    }
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .padding(.horizontal, 16)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }

                Spacer(minLength: 40)
            }
        }
    }

    // MARK: - Metric Row

    private func metricRow(
        icon: String,
        title: String,
        value: String,
        description: String
    ) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(shapeColor)
                .frame(width: 28)

            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Spacer()

            Text(value)
                .font(.title3.weight(.semibold).monospacedDigit())
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Color(.systemBackground))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title): \(value)")
        .accessibilityHint(description)
        .accessibilityValue("")
    }

    // MARK: - Quality Labels

    private var accuracyQuality: String {
        if result.meanAbsoluteDeviation < 10 { return "Excellent" }
        if result.meanAbsoluteDeviation < 25 { return "Good" }
        if result.meanAbsoluteDeviation < 50 { return "Fair" }
        return "Needs Practice"
    }

    private func qualityColor(for quality: String) -> Color {
        switch quality {
        case "Excellent": return .green
        case "Good": return .yellow
        case "Fair": return .orange
        default: return .red
        }
    }
}
