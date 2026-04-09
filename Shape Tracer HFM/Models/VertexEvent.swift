//
//  VertexEvent.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import Foundation

struct VertexEvent: Codable, Sendable {
    // WHY index not position: the vertex position is already in
    // ShapeDescriptor.vertices[index]. Storing the index creates a
    // foreign-key relationship — researcher can join vertex events
    // back to the shape definition without coordinate ambiguity.
    let vertexIndex: Int
    
    // WHY monotonic: same reasoning as TracePoint.timestamp.
    // Vertex timing enables "time between landmarks" analysis —
    // do users slow down approaching corners or overshoot them?
    let timestamp: TimeInterval
    
    // WHY store finger position separately: the vertex's true position
    // is in ShapeDescriptor, but the finger was HERE when we triggered.
    // The delta between these two = deviationAtHit.
    let fingerPosition: CGPoint
    
    // WHY record actual deviation at trigger time: vertexHitRadiusPoints
    // is a tunable threshold (currently 22pt). Recording the real deviation
    // lets researchers post-hoc tighten or loosen the threshold and
    // re-analyze without re-running the study.
    let deviationAtHit: CGFloat
}
