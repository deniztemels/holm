import SwiftUI

/// One animated number that keeps its velocity when the target changes midway.
struct SpringChannel {
    private(set) var value: Double
    private(set) var velocity = 0.0
    private(set) var target: Double
    private var spring = Spring()

    init(_ value: Double, velocity: Double = 0) {
        self.value = value
        self.velocity = velocity
        target = value
    }

    var isSettled: Bool { abs(value - target) < 0.05 && abs(velocity) < 0.5 }
    /// Nothing left to do. Writing to a channel at rest would still make every view that reads it draw again.
    var isAtRest: Bool { value == target && velocity == 0 }

    mutating func move(to target: Double, spring: Spring) {
        self.target = target
        self.spring = spring
    }

    mutating func advance(by time: Double) {
        spring.update(value: &value, velocity: &velocity, target: target, deltaTime: time)
        if isSettled { finish() }
    }

    mutating func finish() {
        value = target
        velocity = 0
    }
}
