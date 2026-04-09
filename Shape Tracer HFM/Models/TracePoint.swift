//
//  TracePoint.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import Foundation

struct TracePoint: Codable, Sendable {
    // WHY CGPoint and not separate x/y: CGPoint is already Codable in
    // Foundation, and GeometryEngine operates on CGPoints. Converting
    // back and forth would add noise and risk coordinate mismatches.
    let position: CGPoint
    
    // WHY systemUptime (monotonic) not Date: wall clock can jump from
    // NTP sync or timezone change mid-trial. Monotonic time guarantees
    // accurate deltas between samples — critical for velocity calculation.
    let timestamp: TimeInterval
    
    // WHY signed: positive = right of path direction, negative = left.
    // Unsigned deviation loses drift directionality — a researcher can't
    // detect systematic rightward bias on vertical edges without sign.
    let deviationFromPath: CGFloat
    
    // WHY 0 to 1: normalized progress lets us compare across different
    // shape sizes. 0.25 on a square = one full edge completed, regardless
    // of whether the square was 200pt or 400pt wide.
    let pathProgress: Double
    
    // WHY points/second: raw velocity enables Fitts' Law analysis.
    // Derived from delta(position) / delta(time) between consecutive samples.
    let velocity: CGFloat
}
