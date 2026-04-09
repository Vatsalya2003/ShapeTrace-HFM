//
//  AccessibleButtonStyle.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import SwiftUI

// MARK: - Accessible Button Style
// Using a shared style: enforces 44pt minimum tap target (Apple HIG)
// across all buttons without repeating frame/padding modifiers.
// Also provides high-contrast colors for users with residual vision.

struct AccessibleButtonStyle: ButtonStyle {

    var isPrimary: Bool = true
    /// Custom color for shape-specific buttons. Falls back to accentColor.
    var color: Color = .accentColor

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title3.weight(.semibold))
            .foregroundStyle(isPrimary ? Color.white : color)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .frame(minWidth: 44, minHeight: 44)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isPrimary ? color : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(color, lineWidth: isPrimary ? 0 : 2)
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}
