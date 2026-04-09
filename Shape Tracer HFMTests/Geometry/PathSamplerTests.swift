//
//  PathSamplerTests.swift
//  Shape Tracer HFMTests
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import Testing
import CoreGraphics
@testable import Shape_Tracer_HFM

struct PathSamplerTests {
    
    // MARK: - Square Sampling Tests
    
    @Test("Square sample count matches expected density")
    func squareSampleCount() {
        let shape = ShapeDescriptor(
            type: .square,
            boundingRect: CGRect(x: 0, y: 0, width: 200, height: 200),
            vertices: []
        )
        let samples = PathSampler.samplePoints(for: shape)
        
        // Side = 200 * 0.65 = 130pt, perimeter = 520pt
        // At density 2.0: 520 * 2 = 1040 samples expected
        let expectedSide = 200.0 * GeometryConstants.squareSizeFraction
        let expectedPerimeter = expectedSide * 4
        let expectedCount = Int(expectedPerimeter * GeometryConstants.pathSampleDensity)
        
        #expect(samples.count == expectedCount,
                "Expected \(expectedCount) samples, got \(samples.count)")
    }
    
    @Test("Square samples are not empty")
    func squareSamplesNotEmpty() {
        let shape = ShapeDescriptor(
            type: .square,
            boundingRect: CGRect(x: 0, y: 0, width: 100, height: 100),
            vertices: []
        )
        let samples = PathSampler.samplePoints(for: shape)
        #expect(!samples.isEmpty)
    }
    
    @Test("Square samples lie on the square edges")
    func squareSamplesOnPath() {
        let bounds = CGRect(x: 0, y: 0, width: 200, height: 200)
        let shape = ShapeDescriptor(type: .square, boundingRect: bounds, vertices: [])
        let samples = PathSampler.samplePoints(for: shape)
        let rect = PathSampler.centeredSquareRect(in: bounds)
        
        for sample in samples {
            let onTop = abs(sample.y - rect.minY) < 1.0
            let onBottom = abs(sample.y - rect.maxY) < 1.0
            let onLeft = abs(sample.x - rect.minX) < 1.0
            let onRight = abs(sample.x - rect.maxX) < 1.0
            
            #expect(onTop || onBottom || onLeft || onRight,
                    "Sample \(sample) is not on any edge of \(rect)")
        }
    }
    
    @Test("No duplicate adjacent samples in square")
    func squareNoDuplicates() {
        let shape = ShapeDescriptor(
            type: .square,
            boundingRect: CGRect(x: 0, y: 0, width: 200, height: 200),
            vertices: []
        )
        let samples = PathSampler.samplePoints(for: shape)
        
        for i in 0..<samples.count - 1 {
            let dist = hypot(samples[i].x - samples[i + 1].x,
                           samples[i].y - samples[i + 1].y)
            #expect(dist > 0.01,
                    "Duplicate adjacent samples at index \(i): \(samples[i])")
        }
    }
    
    // MARK: - Circle Sampling Tests
    
    @Test("Circle sample count matches expected density")
    func circleSampleCount() {
        let shape = ShapeDescriptor(
            type: .circle,
            boundingRect: CGRect(x: 0, y: 0, width: 200, height: 200),
            vertices: []
        )
        let samples = PathSampler.samplePoints(for: shape)
        
        let diameter = 200.0 * GeometryConstants.circleSizeFraction
        let circumference = Double.pi * diameter
        let expectedCount = Int(circumference * GeometryConstants.pathSampleDensity)
        
        #expect(abs(samples.count - expectedCount) <= 1,
                "Expected ~\(expectedCount) samples, got \(samples.count)")
    }
    
    @Test("Circle samples lie on the circumference")
    func circleSamplesOnPath() {
        let bounds = CGRect(x: 0, y: 0, width: 200, height: 200)
        let shape = ShapeDescriptor(type: .circle, boundingRect: bounds, vertices: [])
        let samples = PathSampler.samplePoints(for: shape)
        let rect = PathSampler.centeredCircleRect(in: bounds)
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let expectedRadius = rect.width / 2.0
        
        for sample in samples {
            let dist = hypot(sample.x - center.x, sample.y - center.y)
            #expect(abs(dist - expectedRadius) < 0.5,
                    "Sample \(sample) distance from center: \(dist), expected \(expectedRadius)")
        }
    }
    
    // MARK: - Centered Rect Tests
    
    @Test("Centered square rect is actually centered")
    func centeredSquare() {
        let bounds = CGRect(x: 0, y: 0, width: 300, height: 400)
        let rect = PathSampler.centeredSquareRect(in: bounds)
        
        // Should be centered on (150, 200)
        #expect(abs(rect.midX - 150) < 0.001)
        #expect(abs(rect.midY - 200) < 0.001)
        
        // Side = min(300, 400) * 0.65 = 195
        let expectedSide = 300.0 * GeometryConstants.squareSizeFraction
        #expect(abs(rect.width - expectedSide) < 0.001)
        #expect(abs(rect.height - expectedSide) < 0.001)
    }
    
    @Test("Centered circle rect is actually centered")
    func centeredCircle() {
        let bounds = CGRect(x: 0, y: 0, width: 300, height: 400)
        let rect = PathSampler.centeredCircleRect(in: bounds)
        
        #expect(abs(rect.midX - 150) < 0.001)
        #expect(abs(rect.midY - 200) < 0.001)
    }
}
