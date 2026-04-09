//
//  GeometryEngine.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/7/26.
//

import Foundation

// MARK: - Geometry Engine
// WHY pure static functions with no state: this code runs ~60 times per second.
// No allocations, no instance overhead, no thread-safety concerns.
// Every function is deterministic: same inputs → same outputs → trivially testable.

enum GeometryEngine {
    
    // MARK: - Deviation from Path
    
    /// Returns the signed perpendicular distance from `point` to the nearest
    /// position on the shape's sampled path.
    /// Positive = right of path direction, Negative = left.
    static func deviation(from point: CGPoint, toPathSamples samples: [CGPoint]) -> CGFloat {
        guard samples.count >= 2 else { return .greatestFiniteMagnitude }
        
        var minDistance = CGFloat.greatestFiniteMagnitude
        var nearestSegmentIndex = 0
        var nearestT: CGFloat = 0
        
        // WHY iterate segments not points: checking distance to individual sample
        // points misses positions between samples. Segment projection gives
        // continuous sub-sample accuracy — critical when pathSampleDensity is low.
        for i in 0..<samples.count {
            let a = samples[i]
            let b = samples[(i + 1) % samples.count]
            
            let (distance, t) = distanceToSegment(point: point, segmentStart: a, segmentEnd: b)
            
            if distance < minDistance {
                minDistance = distance
                nearestSegmentIndex = i
                nearestT = t
            }
        }
        
        // Apply sign using cross product of path direction
        let a = samples[nearestSegmentIndex]
        let b = samples[(nearestSegmentIndex + 1) % samples.count]
        let cross = (b.x - a.x) * (point.y - a.y) - (b.y - a.y) * (point.x - a.x)
        
        return cross >= 0 ? minDistance : -minDistance
    }
    
    // MARK: - Path Progress
    
    /// Returns normalized progress [0, 1] along the shape's perimeter.
    /// 0.0 = start of path, 1.0 = full loop completed.
    static func pathProgress(from point: CGPoint, pathSamples samples: [CGPoint]) -> Double {
        guard samples.count >= 2 else { return 0 }
        
        var minDistance = CGFloat.greatestFiniteMagnitude
        var nearestIndex = 0
        var nearestT: CGFloat = 0
        
        for i in 0..<samples.count {
            let a = samples[i]
            let b = samples[(i + 1) % samples.count]
            let (distance, t) = distanceToSegment(point: point, segmentStart: a, segmentEnd: b)
            
            if distance < minDistance {
                minDistance = distance
                nearestIndex = i
                nearestT = t
            }
        }
        
        // WHY (index + t) / count: index gives the whole-segment progress,
        // t adds the fractional position within that segment. Dividing by
        // total count normalizes to [0, 1).
        let rawProgress = (Double(nearestIndex) + Double(nearestT)) / Double(samples.count)
        return min(rawProgress, 1.0)
    }
    
    // MARK: - Vertex Proximity
    
    /// Returns the index of the nearest vertex if within `radius`, otherwise nil.
    /// For circles (no vertices), always returns nil.
    static func nearestVertex(to point: CGPoint, vertices: [CGPoint], radius: CGFloat) -> Int? {
        // WHY early return: circles have empty vertices array.
        // No iteration, no wasted cycles, no false positives.
        guard !vertices.isEmpty else { return nil }
        
        var closestIndex: Int?
        var closestDistance = CGFloat.greatestFiniteMagnitude
        
        for (index, vertex) in vertices.enumerated() {
            let distance = hypot(point.x - vertex.x, point.y - vertex.y)
            if distance < radius && distance < closestDistance {
                closestDistance = distance
                closestIndex = index
            }
        }
        
        return closestIndex
    }
    
    // MARK: - Velocity
    
    /// Computes instantaneous velocity in points/second between two consecutive samples.
    static func velocity(from previous: CGPoint, to current: CGPoint, deltaTime: TimeInterval) -> CGFloat {
        // WHY guard > 0: first sample has no previous point, deltaTime is 0.
        // Dividing by zero produces infinity — corrupt data.
        guard deltaTime > 0 else { return 0 }
        let distance = hypot(current.x - previous.x, current.y - previous.y)
        return distance / deltaTime
    }
    
    // MARK: - Segment Distance (Core Algorithm)
    
    /// Returns (distance, parameterT) from `point` to the nearest position on segment A→B.
    /// parameterT in [0, 1]: 0 = at A, 1 = at B.
    static func distanceToSegment(
        point: CGPoint,
        segmentStart a: CGPoint,
        segmentEnd b: CGPoint
    ) -> (distance: CGFloat, t: CGFloat) {
        let dx = b.x - a.x
        let dy = b.y - a.y
        let lengthSquared = dx * dx + dy * dy
        
        // WHY check lengthSquared == 0: degenerate segment (A == B).
        // Without this guard, we divide by zero. Return distance to A.
        guard lengthSquared > 0 else {
            return (hypot(point.x - a.x, point.y - a.y), 0)
        }
        
        // WHY clamp: unclamped t can be < 0 (projection before A) or > 1
        // (projection past B). Clamping restricts the result to the segment,
        // not the infinite line through A and B.
        let t = max(0, min(1, ((point.x - a.x) * dx + (point.y - a.y) * dy) / lengthSquared))
        
        let nearestX = a.x + t * dx
        let nearestY = a.y + t * dy
        let distance = hypot(point.x - nearestX, point.y - nearestY)
        
        return (distance, t)
    }
}
