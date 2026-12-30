import SwiftUI
import UIKit

protocol TouchSurfaceCallbacks: AnyObject {
    func touchSurfaceDidMove(point: CGPoint, delta: CGPoint)
    func touchSurfaceDidTap()
    func touchSurfaceDidTwoFingerSwipe(_ key: TVKey)
}

/// Сенсорная область тачпада: движение пальца, тап и свайп двумя пальцами.
struct TouchSurface: UIViewRepresentable {
    let onMove: (CGPoint, CGPoint) -> Void
    let onTap: () -> Void
    let onTwoFingerSwipe: (TVKey) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onMove: onMove, onTap: onTap, onTwoFingerSwipe: onTwoFingerSwipe)
    }

    func makeUIView(context: Context) -> TouchSurfaceView {
        let view = TouchSurfaceView()
        view.callbacks = context.coordinator
        return view
    }

    func updateUIView(_ uiView: TouchSurfaceView, context: Context) {
        uiView.callbacks = context.coordinator
    }

    final class Coordinator: TouchSurfaceCallbacks {
        private let onMove: (CGPoint, CGPoint) -> Void
        private let onTap: () -> Void
        private let onTwoFingerSwipe: (TVKey) -> Void

        init(
            onMove: @escaping (CGPoint, CGPoint) -> Void,
            onTap: @escaping () -> Void,
            onTwoFingerSwipe: @escaping (TVKey) -> Void
        ) {
            self.onMove = onMove
            self.onTap = onTap
            self.onTwoFingerSwipe = onTwoFingerSwipe
        }

        func touchSurfaceDidMove(point: CGPoint, delta: CGPoint) {
            onMove(point, delta)
        }

        func touchSurfaceDidTap() {
            onTap()
        }

        func touchSurfaceDidTwoFingerSwipe(_ key: TVKey) {
            onTwoFingerSwipe(key)
        }
    }
}

final class TouchSurfaceView: UIView {
    weak var callbacks: TouchSurfaceCallbacks?

    private var startLocation: CGPoint?
    private var lastLocation: CGPoint?
    private var startTime: Date?
    private var totalMovement: CGFloat = 0
    private var twoFingerStart: CGPoint?
    private var twoFingerSwipeSent = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isMultipleTouchEnabled = true
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        backgroundColor = .clear
        isMultipleTouchEnabled = true
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if touches.count >= 2 {
            twoFingerStart = center(of: touches)
            twoFingerSwipeSent = false
            startLocation = nil
            return
        }
        guard let touch = touches.first else { return }
        let point = touch.location(in: self)
        startLocation = point
        lastLocation = point
        startTime = Date()
        totalMovement = 0
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        if touches.count >= 2 {
            guard let start = twoFingerStart,
                  let center = center(of: touches),
                  !twoFingerSwipeSent else { return }
            let dx = center.x - start.x
            let dy = center.y - start.y
            if abs(dx) > 40 || abs(dy) > 40 {
                let key: TVKey = abs(dx) > abs(dy)
                    ? (dx > 0 ? .right : .left)
                    : (dy > 0 ? .down : .up)
                callbacks?.touchSurfaceDidTwoFingerSwipe(key)
                twoFingerSwipeSent = true
            }
            return
        }
        guard let touch = touches.first, let previous = lastLocation else { return }
        let current = touch.location(in: self)
        let delta = CGPoint(x: current.x - previous.x, y: current.y - previous.y)
        totalMovement += hypot(delta.x, delta.y)
        lastLocation = current
        callbacks?.touchSurfaceDidMove(point: current, delta: delta)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if touches.count >= 2 {
            twoFingerStart = nil
            return
        }
        guard let start = startLocation, let startTime = startTime else { return }
        let elapsed = Date().timeIntervalSince(startTime)
        if totalMovement < 10 && elapsed < 0.35 {
            callbacks?.touchSurfaceDidTap()
        }
        startLocation = nil
        lastLocation = nil
        self.startTime = nil
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        startLocation = nil
        lastLocation = nil
        startTime = nil
        twoFingerStart = nil
    }

    private func center(of touches: Set<UITouch>) -> CGPoint? {
        guard !touches.isEmpty else { return nil }
        var x: CGFloat = 0
        var y: CGFloat = 0
        for touch in touches {
            let point = touch.location(in: self)
            x += point.x
            y += point.y
        }
        return CGPoint(x: x / CGFloat(touches.count), y: y / CGFloat(touches.count))
    }
}
