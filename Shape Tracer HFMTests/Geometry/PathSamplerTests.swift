//
//  PathSamplerTests.swift
//  Shape Tracer HFMTests
//
//  Created by Vatsalya's Mac on 4/8/26.
//

import Testing
import CoreGraphics
@testable import Shape_Tracer_HFM

// Tests that PathSampler generates correct points along shape outlines

struct PathSamplerTests {

    // square should produce the right number of sample points
    @Test func squareSampleCount() {
        let shape = ShapeDescriptor(
            type: .square,
            boundingRect: CGRect(x: 0, y: 0, width: 200, height: 200),
            vertices: []
        )
        let samples = PathSampler.samplePoints(for: shape)

        let side = 200.0 * GeometryConstants.squareSizeFraction
        let expected = Int(side * 4 * GeometryConstants.pathSampleDensity)
        #expect(samples.count == expected)
    }

    // circle samples should all be on the circumference
    @Test func circleSamplesOnPath() {
        let bounds = CGRect(x: 0, y: 0, width: 200, height: 200)
        let shape = ShapeDescriptor(type: .circle, boundingRect: bounds, vertices: [])
        let samples = PathSampler.samplePoints(for: shape)
        let rect = PathSampler.centeredCircleRect(in: bounds)
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = rect.width / 2.0

        for sample in samples {
            let dist = hypot(sample.x - center.x, sample.y - center.y)
            #expect(abs(dist - radius) < 0.5)
        }
    }

    // centered rect should actually be centered
    @Test func centeredRectIsCentered() {
        let bounds = CGRect(x: 0, y: 0, width: 300, height: 400)
        let rect = PathSampler.centeredSquareRect(in: bounds)
        #expect(abs(rect.midX - 150) < 0.001)
        #expect(abs(rect.midY - 200) < 0.001)
    }
}
