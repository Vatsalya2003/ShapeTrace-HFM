//
//  TraceViewModelTests.swift
//  Shape Tracer HFMTests
//
//  Created by Vatsalya's Mac on 4/8/26.
//

import Testing
import Foundation
import CoreGraphics
@testable import Shape_Tracer_HFM

// Tests for feedback triggering — uses mock services to verify
// the ViewModel calls haptic/audio at the right moments

@MainActor
struct TraceViewModelTests {

    // creates a ViewModel with mock services for testing
    private func makeViewModel() -> (TraceViewModel, MockHapticService, MockAudioService, MockLoggingService) {
        let haptic = MockHapticService()
        let audio = MockAudioService()
        let logging = MockLoggingService()
        let vm = TraceViewModel(
            hapticService: haptic,
            audioService: audio,
            loggingService: logging
        )
        return (vm, haptic, audio, logging)
    }

    private let testViewSize = CGSize(width: 400, height: 800)

    // app should start in idle state
    @Test func initialStateIsIdle() {
        let (vm, _, _, _) = makeViewModel()
        #expect(vm.state == .idle)
    }

    // selecting a shape should transition to awaitingTrial
    @Test func selectShapeWorks() {
        let (vm, _, _, _) = makeViewModel()
        vm.selectShape(.square, in: testViewSize)
        if case .awaitingTrial(let shape) = vm.state {
            #expect(shape.type == .square)
        } else {
            #expect(Bool(false), "Expected awaitingTrial state")
        }
    }

    // moving finger should trigger haptic updates
    @Test func fingerMoveTriggesHaptic() {
        let (vm, haptic, _, _) = makeViewModel()
        vm.selectShape(.square, in: testViewSize)
        vm.fingerDown(at: CGPoint(x: 100, y: 100))
        vm.fingerMoved(to: CGPoint(x: 100, y: 100), in: testViewSize)

        #expect(!haptic.updateContinuousHistory.isEmpty)
    }

    // moving finger should update audio frequency
    @Test func fingerMoveTriggesAudio() {
        let (vm, _, audio, _) = makeViewModel()
        vm.selectShape(.square, in: testViewSize)
        vm.fingerDown(at: CGPoint(x: 100, y: 100))
        vm.fingerMoved(to: CGPoint(x: 100, y: 100), in: testViewSize)

        #expect(!audio.frequencyHistory.isEmpty)
    }

    // top of screen should produce higher pitch than bottom
    @Test func audioFrequencyMapsToYPosition() {
        let (vm, _, audio, _) = makeViewModel()
        vm.selectShape(.square, in: testViewSize)
        vm.fingerDown(at: CGPoint(x: 100, y: 100))

        vm.fingerMoved(to: CGPoint(x: 100, y: 50), in: testViewSize)
        let highFreq = audio.frequencyHistory.last!

        vm.fingerMoved(to: CGPoint(x: 100, y: 750), in: testViewSize)
        let lowFreq = audio.frequencyHistory.last!

        #expect(highFreq > lowFreq)
    }

    // moving to a vertex should trigger vertex haptic feedback
    @Test func vertexTriggersHaptic() {
        let (vm, haptic, _, _) = makeViewModel()
        vm.selectShape(.square, in: testViewSize)

        if case .awaitingTrial(let shape) = vm.state {
            let vertex = shape.vertices[0]
            vm.fingerDown(at: vertex)
            vm.fingerMoved(to: vertex, in: testViewSize)
            #expect(haptic.triggerVertexCalls.contains(0))
        }
    }

    // same vertex should only trigger once, not every frame
    @Test func vertexOnlyTriggersOnce() {
        let (vm, haptic, _, _) = makeViewModel()
        vm.selectShape(.square, in: testViewSize)

        if case .awaitingTrial(let shape) = vm.state {
            let vertex = shape.vertices[0]
            vm.fingerDown(at: vertex)
            for _ in 0..<5 {
                vm.fingerMoved(to: vertex, in: testViewSize)
            }
            let count = haptic.triggerVertexCalls.filter { $0 == 0 }.count
            #expect(count == 1)
        }
    }

    // circle has no vertices so vertex feedback should never fire
    @Test func circleNeverTriggersVertex() {
        let (vm, haptic, _, _) = makeViewModel()
        vm.selectShape(.circle, in: testViewSize)

        if case .awaitingTrial = vm.state {
            vm.fingerDown(at: CGPoint(x: 200, y: 200))
            for i in 0..<10 {
                let angle = Double(i) / 10.0 * 2.0 * .pi
                let point = CGPoint(x: 200 + 100 * cos(angle), y: 400 + 100 * sin(angle))
                vm.fingerMoved(to: point, in: testViewSize)
            }
            #expect(haptic.triggerVertexCalls.isEmpty)
        }
    }
}
