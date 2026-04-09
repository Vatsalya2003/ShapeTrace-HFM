//
//  PathSampler.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import Foundation
internal import CoreGraphics

// MARK: - Path Sampler
// WHY a separate type: sampling is a preprocessing step done once per shape,
// not per frame. Separating it from GeometryEngine keeps the per-frame
// code focused on fast lookups against the pre-computed sample array.

enum PathSampler {
    
    // MARK: - Public API
    
    /// Returns evenly-spaced points along the shape's perimeter.
    /// Called once when a trial begins, not every frame.
    static func samplePoints(for shape: ShapeDescriptor) -> [CGPoint] {
        switch shape.type {
        case .square:
            return sampleSquare(boundingRect: shape.boundingRect)
        case .circle:
            return sampleCircle(boundingRect: shape.boundingRect)
        case .triangle:
            return samplePolygon(corners: triangleVertices(in: shape.boundingRect))
        case .rectangle:
            return samplePolygon(corners: rectangleVertices(in: shape.boundingRect))
        case .star:
            return samplePolygon(corners: starVertices(in: shape.boundingRect))
        }
    }
    
    // MARK: - Square Sampling
    
    private static func sampleSquare(boundingRect: CGRect) -> [CGPoint] {
        let rect = centeredSquareRect(in: boundingRect)
        
        // WHY this vertex order: top-left → top-right → bottom-right →
        // bottom-left → close. Clockwise winding matches UIKit's coordinate
        // system where Y increases downward. Path progress 0.0 starts at
        // top-left, 0.25 = top-right, 0.5 = bottom-right, 0.75 = bottom-left.
        let corners = [
            CGPoint(x: rect.minX, y: rect.minY),  // top-left
            CGPoint(x: rect.maxX, y: rect.minY),  // top-right
            CGPoint(x: rect.maxX, y: rect.maxY),  // bottom-right
            CGPoint(x: rect.minX, y: rect.maxY),  // bottom-left
        ]
        
        var points: [CGPoint] = []
        
        for i in 0..<corners.count {
            let start = corners[i]
            let end = corners[(i + 1) % corners.count]
            let edgeLength = hypot(end.x - start.x, end.y - start.y)
            let sampleCount = Int(edgeLength * GeometryConstants.pathSampleDensity)
            
            // WHY exclude endpoint: next edge starts at the same point.
            // Including it would create a duplicate sample at each corner,
            // biasing nearest-point lookups toward vertices.
            for j in 0..<sampleCount {
                let t = CGFloat(j) / CGFloat(sampleCount)
                let x = start.x + t * (end.x - start.x)
                let y = start.y + t * (end.y - start.y)
                points.append(CGPoint(x: x, y: y))
            }
        }
        
        return points
    }
    
    // MARK: - Circle Sampling
    
    private static func sampleCircle(boundingRect: CGRect) -> [CGPoint] {
        let rect = centeredCircleRect(in: boundingRect)
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2.0
        let circumference = 2.0 * .pi * radius
        let sampleCount = Int(circumference * GeometryConstants.pathSampleDensity)
        
        var points: [CGPoint] = []
        
        // WHY start at angle 0 (3 o'clock) and go clockwise:
        // Matches standard trigonometric convention. Progress 0.0 = rightmost
        // point, 0.25 = bottom (Y-down in UIKit), 0.5 = left, 0.75 = top.
        for i in 0..<sampleCount {
            let angle = (2.0 * .pi * CGFloat(i)) / CGFloat(sampleCount)
            let x = center.x + radius * cos(angle)
            let y = center.y + radius * sin(angle)
            points.append(CGPoint(x: x, y: y))
        }
        
        return points
    }
    
    // MARK: - Generic Polygon Sampling

    /// Samples any closed polygon defined by ordered corner points.
    /// Reuses the same edge-walking logic as sampleSquare but generalized.
    private static func samplePolygon(corners: [CGPoint]) -> [CGPoint] {
        var points: [CGPoint] = []
        for i in 0..<corners.count {
            let start = corners[i]
            let end = corners[(i + 1) % corners.count]
            let edgeLength = hypot(end.x - start.x, end.y - start.y)
            let sampleCount = max(2, Int(edgeLength * GeometryConstants.pathSampleDensity))
            for j in 0..<sampleCount {
                let t = CGFloat(j) / CGFloat(sampleCount)
                points.append(CGPoint(
                    x: start.x + t * (end.x - start.x),
                    y: start.y + t * (end.y - start.y)
                ))
            }
        }
        return points
    }

    // MARK: - Triangle Vertices

    /// Equilateral triangle centered in bounds, apex at top.
    static func triangleVertices(in bounds: CGRect) -> [CGPoint] {
        let size = min(bounds.width, bounds.height) * GeometryConstants.squareSizeFraction
        let cx = bounds.midX
        let cy = bounds.midY
        let h = size * sqrt(3) / 2.0
        return [
            CGPoint(x: cx, y: cy - h / 2.0),               // top apex
            CGPoint(x: cx + size / 2.0, y: cy + h / 2.0),  // bottom-right
            CGPoint(x: cx - size / 2.0, y: cy + h / 2.0),  // bottom-left
        ]
    }

    // MARK: - Rectangle Vertices

    /// Vertical rectangle (portrait aspect ratio) centered in bounds.
    static func rectangleVertices(in bounds: CGRect) -> [CGPoint] {
        let side = min(bounds.width, bounds.height) * GeometryConstants.squareSizeFraction
        let width = side * 0.6
        let height = side
        let cx = bounds.midX
        let cy = bounds.midY
        return [
            CGPoint(x: cx - width / 2, y: cy - height / 2),  // top-left
            CGPoint(x: cx + width / 2, y: cy - height / 2),  // top-right
            CGPoint(x: cx + width / 2, y: cy + height / 2),  // bottom-right
            CGPoint(x: cx - width / 2, y: cy + height / 2),  // bottom-left
        ]
    }

    // MARK: - Star Vertices

    /// 5-pointed star with 10 vertices (alternating outer and inner).
    static func starVertices(in bounds: CGRect) -> [CGPoint] {
        let size = min(bounds.width, bounds.height) * GeometryConstants.squareSizeFraction
        let outerRadius = size / 2.0
        let innerRadius = outerRadius * 0.38  // golden ratio inner radius
        let cx = bounds.midX
        let cy = bounds.midY
        let startAngle = -CGFloat.pi / 2.0  // start at top

        var vertices: [CGPoint] = []
        for i in 0..<10 {
            let angle = startAngle + CGFloat(i) * .pi / 5.0
            let radius = i.isMultiple(of: 2) ? outerRadius : innerRadius
            vertices.append(CGPoint(
                x: cx + radius * cos(angle),
                y: cy + radius * sin(angle)
            ))
        }
        return vertices
    }

    // MARK: - Helpers

    /// Computes a centered square rect sized by GeometryConstants.squareSizeFraction.
    static func centeredSquareRect(in bounds: CGRect) -> CGRect {
        let side = min(bounds.width, bounds.height) * GeometryConstants.squareSizeFraction
        let originX = bounds.midX - side / 2.0
        let originY = bounds.midY - side / 2.0
        return CGRect(x: originX, y: originY, width: side, height: side)
    }
    
    /// Computes a centered circle bounding rect sized by GeometryConstants.circleSizeFraction.
    static func centeredCircleRect(in bounds: CGRect) -> CGRect {
        let diameter = min(bounds.width, bounds.height) * GeometryConstants.circleSizeFraction
        let originX = bounds.midX - diameter / 2.0
        let originY = bounds.midY - diameter / 2.0
        return CGRect(x: originX, y: originY, width: diameter, height: diameter)
    }
}
