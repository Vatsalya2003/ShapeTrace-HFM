//
//  GeometryEngineTests.swift
//  Shape Tracer HFMTests
//
//  Created by Vatsalya's Mac on 4/8/26.
//

import Testing
import CoreGraphics
@testable import Shape_Tracer_HFM

// Tests for shape tracing validation logic — deviation, progress, vertex detection

struct GeometryEngineTests {

    // setup: create a square shape using the same geometry as the real app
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

    // point on the path should have ~0 deviation
    @Test func deviationOnPath() {
        let rect = squareRect
        let deviation = GeometryEngine.deviation(
            from: CGPoint(x: rect.midX, y: rect.minY),
            toPathSamples: squareSamples
        )
        #expect(abs(deviation) < 1.0)
    }

    // point 20pt away from path should have ~20pt deviation
    @Test func deviationOffPath() {
        let rect = squareRect
        let deviation = GeometryEngine.deviation(
            from: CGPoint(x: rect.midX, y: rect.minY - 20),
            toPathSamples: squareSamples
        )
        #expect(abs(abs(deviation) - 20.0) < 2.0)
    }

    // deviation should be signed — positive on one side, negative on the other
    @Test func deviationIsSigned() {
        let rect = squareRect
        let outside = GeometryEngine.deviation(
            from: CGPoint(x: rect.midX, y: rect.minY - 20),
            toPathSamples: squareSamples
        )
        let inside = GeometryEngine.deviation(
            from: CGPoint(x: rect.midX, y: rect.minY + 20),
            toPathSamples: squareSamples
        )
        #expect(outside * inside < 0) // opposite signs
    }

    // progress at the start of the path should be near 0
    @Test func progressAtStart() {
        let rect = squareRect
        let progress = GeometryEngine.pathProgress(
            from: CGPoint(x: rect.minX, y: rect.minY),
            pathSamples: squareSamples
        )
        #expect(progress < 0.05)
    }

    // finger near a vertex should return that vertex index
    @Test func vertexDetection() {
        let vertices = squareShape.vertices
        let topLeft = vertices[0]
        let index = GeometryEngine.nearestVertex(
            to: CGPoint(x: topLeft.x + 10, y: topLeft.y + 10),
            vertices: vertices,
            radius: HapticConstants.vertexHitRadiusPoints
        )
        #expect(index == 0)
    }

    // finger far from any vertex should return nil
    @Test func vertexMiss() {
        let vertices = squareShape.vertices
        let index = GeometryEngine.nearestVertex(
            to: CGPoint(x: 100, y: 50),
            vertices: vertices,
            radius: HapticConstants.vertexHitRadiusPoints
        )
        #expect(index == nil)
    }

    // circle has no vertices so should always return nil
    @Test func circleHasNoVertices() {
        let index = GeometryEngine.nearestVertex(
            to: CGPoint(x: 100, y: 100),
            vertices: [],
            radius: HapticConstants.vertexHitRadiusPoints
        )
        #expect(index == nil)
    }

    // velocity = distance / time
    @Test func velocityCalculation() {
        let v = GeometryEngine.velocity(
            from: CGPoint(x: 0, y: 0),
            to: CGPoint(x: 30, y: 40),
            deltaTime: 0.5
        )
        // distance = 50, time = 0.5, so velocity = 100
        #expect(abs(v - 100.0) < 0.1)
    }
}
