//
//  TraceCanvasView.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import SwiftUI

// MARK: - Trace Canvas View
// WHY dual-mode: VoiceOver users interact fundamentally differently.
// Without VoiceOver: DragGesture fires directly on touch.
// With VoiceOver: user must first activate direct touch (double-tap),
// then finger movements pass through. We detect VoiceOver at runtime
// and show appropriate instructions.

struct TraceCanvasView: View {
    @Environment(TraceViewModel.self) var viewModel
    @State private var trailPoints: [CGPoint] = []
    let shape: ShapeDescriptor

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // MARK: - Background
                Color.black
                    .ignoresSafeArea()

                // MARK: - Shape Outline
                ShapeOutlineShape(shapeType: shape.type)
                    .stroke(
                        Color.white,
                        style: StrokeStyle(
                            lineWidth: 3,
                            lineCap: .round,
                            lineJoin: .round
                        )
                    )

                // MARK: - Vertex Markers
                ForEach(Array(shape.vertices.enumerated()), id: \.offset) { index, vertex in
                    Circle()
                        .fill(Color.yellow)
                        .frame(width: 12, height: 12)
                        .position(vertex)
                        .accessibilityHidden(true)
                }

                // MARK: - Finger Trace Trail
                TraceLine(points: trailPoints)
                    .stroke(
                        deviationColor,
                        style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round)
                    )
                    .accessibilityHidden(true)

                // MARK: - Finger Position Indicator
                if isTracing {
                    Circle()
                        .fill(deviationColor.opacity(0.6))
                        .frame(width: 24, height: 24)
                        .position(trailPoints.last ?? .zero)
                        .accessibilityHidden(true)
                }

            }
            .coordinateSpace(name: "canvas")
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .named("canvas"))
                    .onChanged { value in
                        if case .awaitingTrial = viewModel.state {
                            viewModel.fingerDown(at: value.location)
                            trailPoints = []
                        }
                        trailPoints.append(value.location)
                        viewModel.fingerMoved(to: value.location, in: geometry.size)
                    }
                    .onEnded { _ in
                        viewModel.fingerLifted()
                    }
            )
            // WHY no accessibility modifiers here: the parent DirectTouchContainer
            // handles VoiceOver with .allowsDirectInteraction trait. That trait
            // passes all touches through, making DragGesture work with VoiceOver ON.
        }
    }

    private var isTracing: Bool {
        if case .tracing = viewModel.state { return true }
        return false
    }

    // MARK: - Deviation Color

    private var deviationColor: Color {
        let absDeviation = abs(viewModel.currentDeviation)
        let ratio = min(absDeviation / GeometryConstants.maximumToleratedDeviationPoints, 1.0)
        return Color(
            red: ratio,
            green: 1.0 - ratio,
            blue: 0
        )
    }
}

// MARK: - Trace Line Shape

private struct TraceLine: Shape {
    let points: [CGPoint]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        for point in points.dropFirst() {
            path.addLine(to: point)
        }
        return path
    }
}
