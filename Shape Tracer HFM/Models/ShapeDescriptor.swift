//
//  ShapeDescriptor.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import Foundation
import SwiftUI

// MARK: Shape Type
enum ShapeType: String, Codable, CaseIterable, Sendable {
    case square
    case circle
    case triangle
    case rectangle
    case star

    var displayName: String {
        switch self {
        case .square: return "Square"
        case .circle: return "Circle"
        case .triangle: return "Triangle"
        case .rectangle: return "Rectangle"
        case .star: return "Star"
        }
    }

    var accessibilityLabel: String {
        switch self {
        case .square: return "Square shape with four corners"
        case .circle: return "Circle shape, continuous curve"
        case .triangle: return "Triangle shape with three corners"
        case .rectangle: return "Vertical rectangle with four corners"
        case .star: return "Five-pointed star with ten corners"
        }
    }

    /// SF Symbol name for each shape
    var iconName: String {
        switch self {
        case .square: return "square"
        case .circle: return "circle"
        case .triangle: return "triangle"
        case .rectangle: return "rectangle.portrait"
        case .star: return "star"
        }
    }

    /// Unique accent color for each shape button
    var themeColor: Color {
        switch self {
        case .square: return .blue
        case .circle: return .green
        case .triangle: return .orange
        case .rectangle: return .purple
        case .star: return .pink
        }
    }
}

// MARK: Shape Definition

struct ShapeDescriptor: Codable, Sendable, Identifiable {
    let id: UUID
    let type: ShapeType
    let boundingRect: CGRect
    let vertices: [CGPoint]
    
    //here default parameter for id: each trial gets a unique shape instance
    //UUID() generates one automatically, but tests can inject a known ID
    //for deterministic assertions
    init(type: ShapeType, boundingRect: CGRect, vertices: [CGPoint], id: UUID = UUID()) {
        self.id = id
        self.type = type
        self.boundingRect = boundingRect
        self.vertices = vertices
    }
}
