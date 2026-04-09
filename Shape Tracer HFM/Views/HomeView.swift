//
//  HomeView.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import SwiftUI

// MARK: - Home View

struct HomeView: View {
    @Environment(TraceViewModel.self) var viewModel

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 28) {

                    // MARK: - Header
                    VStack(spacing: 6) {
                        Text("R138736 Technical Round")
                            .font(.title2.weight(.bold))
                            .accessibilityAddTraits(.isHeader)

                        Text("Select a shape to begin tracing")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .padding(.top, 4)
                    }
                    .padding(.top, 60)

                    // MARK: - Shape Selection Grid
                    LazyVGrid(columns: [
                        GridItem(.flexible(), spacing: 12),
                        GridItem(.flexible(), spacing: 12)
                    ], spacing: 12) {
                        ForEach(ShapeType.allCases, id: \.self) { shapeType in
                            Button {
                                viewModel.selectShape(shapeType, in: geometry.size)
                            } label: {
                                VStack(spacing: 10) {
                                    Image(systemName: shapeType.iconName)
                                        .font(.system(size: 32, weight: .medium))
                                        .foregroundStyle(shapeType.themeColor)
                                        .frame(height: 40)

                                    Text(shapeType.displayName)
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 20)
                                .background(
                                    RoundedRectangle(cornerRadius: 16)
                                        .fill(shapeType.themeColor.opacity(0.1))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(shapeType.themeColor.opacity(0.3), lineWidth: 1.5)
                                )
                            }
                            .accessibilityLabel("Select \(shapeType.displayName)")
                            .accessibilityHint(shapeType.accessibilityLabel + ". Double tap to begin tracing.")
                            .accessibilityValue("Available")
                        }
                    }
                    .padding(.horizontal, 20)
                }
            }
        }
    }
}
