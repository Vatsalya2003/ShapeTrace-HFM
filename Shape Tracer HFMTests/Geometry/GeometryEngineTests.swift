//
//  GeometryEngineTests.swift
//  Shape Tracer HFMTests
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import Testing
import CoreGraphics
@testable import Shape_Tracer_HFM

struct GeometryEngineTests {
    
    // MARK: - Test Fixtures
    
    /// A square centered in a 200x200 space using the actual PathSampler geometry.
    /// WHY compute vertices from centeredSquareRect: the test must use the same
    /// geometry as the real app. Hardcoding (50,50) etc. would diverge from
    /// PathSampler's calculation, causing false test failures.
    private var bounds: CGRect { CGRect(x: 0, y: 0, width: 200, height: 200) }

    private var squareRect: CGRect {
        PathSampler.centeredSquareRect(in: bounds)
    }

    private var squareShape: ShapeDescriptor {
        let rect = squareRect
        return ShapeDescriptor(
            type: .square,
            boundingRect: bounds,
            vertices: [
                CGPoint(x: rect.minX, y: rect.minY),
                CGPoint(x: rect.maxX, y: rect.minY),
                CGPoint(x: rect.maxX, y: rect.maxY),
                CGPoint(x: rect.minX, y: rect.maxY)
            ]
        )
    }

    private var squareSamples: [CGPoint] {
        PathSampler.samplePoints(for: squareShape)
    }

    // MARK: - Deviation Tests

    @Test("Point exactly on top edge has zero deviation")
    func deviationOnEdge() {
        let rect = squareRect
        // Midpoint of top edge
        let deviation = GeometryEngine.deviation(
            from: CGPoint(x: rect.midX, y: rect.minY),
            toPathSamples: squareSamples
        )
        #expect(abs(deviation) < 1.0, "Expected near-zero deviation, got \(deviation)")
    }

    @Test("Point 20pt above top edge has ~20pt deviation")
    func deviationOffEdge() {
        let rect = squareRect
        // 20pt above the top edge
        let deviation = GeometryEngine.deviation(
            from: CGPoint(x: rect.midX, y: rect.minY - 20),
            toPathSamples: squareSamples
        )
        #expect(abs(abs(deviation) - 20.0) < 2.0,
                "Expected ~20pt deviation, got \(deviation)")
    }
    
    @Test("Point far from path returns large deviation")
    func deviationFarFromPath() {
        // Point at (0, 0) — corner of bounding rect, far from shape
        let deviation = GeometryEngine.deviation(
            from: CGPoint(x: 0, y: 0),
            toPathSamples: squareSamples
        )
        #expect(abs(deviation) > 30.0,
                "Expected large deviation, got \(deviation)")
    }
    
    @Test("Deviation is signed — left vs right of path")
    func deviationIsSigned() {
        let rect = squareRect
        // Point above top edge (outside square)
        let above = GeometryEngine.deviation(
            from: CGPoint(x: rect.midX, y: rect.minY - 20),
            toPathSamples: squareSamples
        )
        // Point below top edge (inside square)
        let below = GeometryEngine.deviation(
            from: CGPoint(x: rect.midX, y: rect.minY + 20),
            toPathSamples: squareSamples
        )
        // They should have opposite signs
        #expect(above * below < 0,
                "Expected opposite signs: above=\(above), below=\(below)")
    }
    
    @Test("Empty samples returns greatestFiniteMagnitude")
    func deviationEmptySamples() {
        let deviation = GeometryEngine.deviation(
            from: CGPoint(x: 100, y: 100),
            toPathSamples: []
        )
        #expect(deviation == .greatestFiniteMagnitude)
    }
    
    // MARK: - Path Progress Tests
    
    @Test("Progress at start of path is near 0")
    func progressAtStart() {
        let rect = squareRect
        let progress = GeometryEngine.pathProgress(
            from: CGPoint(x: rect.minX, y: rect.minY),
            pathSamples: squareSamples
        )
        #expect(progress < 0.05, "Expected near-zero progress, got \(progress)")
    }

    @Test("Progress at midpoint of top edge is near 0.125")
    func progressAtTopMidpoint() {
        let rect = squareRect
        let progress = GeometryEngine.pathProgress(
            from: CGPoint(x: rect.midX, y: rect.minY),
            pathSamples: squareSamples
        )
        #expect(abs(progress - 0.125) < 0.05,
                "Expected ~0.125 progress, got \(progress)")
    }

    @Test("Progress increases monotonically along top edge")
    func progressMonotonic() {
        let rect = squareRect
        var lastProgress = -1.0
        for x in stride(from: rect.minX + 5, through: rect.maxX - 5, by: 10.0) {
            let progress = GeometryEngine.pathProgress(
                from: CGPoint(x: x, y: rect.minY),
                pathSamples: squareSamples
            )
            #expect(progress > lastProgress,
                    "Progress should increase: \(progress) <= \(lastProgress) at x=\(x)")
            lastProgress = progress
        }
    }
    
    // MARK: - Vertex Proximity Tests
    
    @Test("Point at vertex returns correct index")
    func vertexExactHit() {
        let vertices = squareShape.vertices
        // Exactly at top-right corner (150, 50)
        let index = GeometryEngine.nearestVertex(
            to: CGPoint(x: 150, y: 50),
            vertices: vertices,
            radius: HapticConstants.vertexHitRadiusPoints
        )
        #expect(index == 1, "Expected vertex index 1 (top-right), got \(String(describing: index))")
    }
    
    @Test("Point within radius returns vertex index")
    func vertexNearHit() {
        let vertices = squareShape.vertices
        // 10pt away from top-left corner — within 22pt radius
        let topLeft = vertices[0]
        let index = GeometryEngine.nearestVertex(
            to: CGPoint(x: topLeft.x + 10, y: topLeft.y + 10),
            vertices: vertices,
            radius: HapticConstants.vertexHitRadiusPoints
        )
        #expect(index == 0, "Expected vertex index 0 (top-left), got \(String(describing: index))")
    }
    
    @Test("Point outside radius returns nil")
    func vertexMiss() {
        let vertices = squareShape.vertices
        // Center of top edge — far from any corner
        let index = GeometryEngine.nearestVertex(
            to: CGPoint(x: 100, y: 50),
            vertices: vertices,
            radius: HapticConstants.vertexHitRadiusPoints
        )
        #expect(index == nil, "Expected nil for mid-edge point, got \(String(describing: index))")
    }
    
    @Test("Circle has no vertices — always returns nil")
    func vertexCircle() {
        let index = GeometryEngine.nearestVertex(
            to: CGPoint(x: 100, y: 100),
            vertices: [],
            radius: HapticConstants.vertexHitRadiusPoints
        )
        #expect(index == nil)
    }
    
    // MARK: - Velocity Tests
    
    @Test("Velocity computed correctly from two points")
    func velocityBasic() {
        let v = GeometryEngine.velocity(
            from: CGPoint(x: 0, y: 0),
            to: CGPoint(x: 30, y: 40),
            deltaTime: 0.5
        )         // Distance = 50, time = 0.5s, velocity = 100 pt/s
        #expect(abs(v - 100.0) < 0.1, "Expected 100 pt/s, got \(v)")
    }
    
    @Test("Velocity with zero deltaTime returns 0")
    func velocityZeroDelta() {
        let v = GeometryEngine.velocity(
            from: CGPoint(x: 0, y: 0),
            to: CGPoint(x: 100, y: 100),
            deltaTime: 0
        )
        #expect(v == 0, "Expected 0 for zero deltaTime, got \(v)")
    }
    
    // MARK: - Segment Distance Tests
    
    @Test("Distance to midpoint of horizontal segment is 0")
    func segmentDistanceMidpoint() {
        let (distance, t) = GeometryEngine.distanceToSegment(
            point: CGPoint(x: 50, y: 0),
            segmentStart: CGPoint(x: 0, y: 0),
            segmentEnd: CGPoint(x: 100, y: 0)
        )
        #expect(distance < 0.001)
        #expect(abs(t - 0.5) < 0.001)
    }
    
    @Test("Distance to perpendicular point is correct")
    func segmentDistancePerpendicular() {
        let (distance, _) = GeometryEngine.distanceToSegment(
            point: CGPoint(x: 50, y: 25),
            segmentStart: CGPoint(x: 0, y: 0),
            segmentEnd: CGPoint(x: 100, y: 0)
        )
        #expect(abs(distance - 25.0) < 0.001)
    }
    
    @Test("Degenerate segment (zero length) returns distance to point")
    func segmentDistanceDegenerate() {
        let (distance, t) = GeometryEngine.distanceToSegment(
            point: CGPoint(x: 30, y: 40),
            segmentStart: CGPoint(x: 0, y: 0),
            segmentEnd: CGPoint(x: 0, y: 0)
        )
        #expect(abs(distance - 50.0) < 0.001, "Expected 50pt, got \(distance)")
        #expect(t == 0)
    }
}
