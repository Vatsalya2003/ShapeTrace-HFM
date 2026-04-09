//
//  DirectTouchContainer.swift
//  Shape Tracer HFM
//
//  Created by Vatsalya's Mac on 4/8/26.
//

import SwiftUI

// MARK: - Direct Touch Container
// Using UIViewRepresentable: VoiceOver intercepts single-finger drag gestures
// for its own navigation. No SwiftUI modifier reliably prevents this for
// continuous DragGesture. The UIKit accessibility trait `.allowsDirectInteraction`
// is the Apple-recommended solution — it tells VoiceOver "pass all touches
// through to this view without interpretation." UIViewRepresentable is a
// SwiftUI protocol — this IS SwiftUI, bridging a UIKit accessibility feature
// that has no pure SwiftUI equivalent.

struct DirectTouchContainer<Content: View>: UIViewRepresentable {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    func makeUIView(context: Context) -> DirectTouchUIView {
        let view = DirectTouchUIView()

        // Using .allowsDirectInteraction: this is the UIKit trait that tells
        // VoiceOver "do not intercept touches on this view." All finger
        // gestures pass through directly to SwiftUI's gesture system.
        // This is the same trait used by Apple's own drawing/music apps.
        view.accessibilityTraits = .allowsDirectInteraction

        let hostingController = context.coordinator.hostingController
        hostingController.view.backgroundColor = .clear
        view.addSubview(hostingController.view)
        hostingController.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            hostingController.view.topAnchor.constraint(equalTo: view.topAnchor),
            hostingController.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            hostingController.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hostingController.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])

        return view
    }

    func updateUIView(_ uiView: DirectTouchUIView, context: Context) {
        context.coordinator.hostingController.rootView = content
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(content: content)
    }

    class Coordinator {
        let hostingController: UIHostingController<Content>

        init(content: Content) {
            self.hostingController = UIHostingController(rootView: content)
        }
    }
}

// Using a custom UIView subclass: we need to set accessibilityTraits on the
// container itself, not on a child. A plain UIView works — the only purpose
// is to carry the .allowsDirectInteraction trait.
class DirectTouchUIView: UIView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .black
        isAccessibilityElement = true
        accessibilityTraits = .allowsDirectInteraction
        accessibilityLabel = "Tracing canvas"
        accessibilityHint = "Touch and drag to trace the shape"
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
