//
//  ShapeOutlineShape.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import SwiftUI

// MARK: - Shape Outline
// WHY custom Shape: the visual outline must use the exact same geometry
// as PathSampler and GeometryEngine. Using SwiftUI's built-in Rectangle()
// or Circle() with padding/frame modifiers risks coordinate mismatch —
// the visual and mathematical shapes would disagree on position.

struct ShapeOutlineShape: Shape {
    let shapeType: ShapeType
    
    func path(in rect: CGRect) -> Path {
        switch shapeType {
        case .square:
            return squarePath(in: rect)
        case .circle:
            return circlePath(in: rect)
        case .triangle:
            return polygonPath(vertices: PathSampler.triangleVertices(in: rect))
        case .rectangle:
            return polygonPath(vertices: PathSampler.rectangleVertices(in: rect))
        case .star:
            return polygonPath(vertices: PathSampler.starVertices(in: rect))
        }
    }

    // MARK: - Square

    private func squarePath(in rect: CGRect) -> Path {
        let shapeRect = PathSampler.centeredSquareRect(in: rect)
        var path = Path()
        path.addRect(shapeRect)
        return path
    }

    // MARK: - Circle

    private func circlePath(in rect: CGRect) -> Path {
        let shapeRect = PathSampler.centeredCircleRect(in: rect)
        var path = Path()
        path.addEllipse(in: shapeRect)
        return path
    }

    // MARK: - Generic Polygon

    private func polygonPath(vertices: [CGPoint]) -> Path {
        var path = Path()
        guard let first = vertices.first else { return path }
        path.move(to: first)
        for vertex in vertices.dropFirst() {
            path.addLine(to: vertex)
        }
        path.closeSubpath()
        return path
    }
}
