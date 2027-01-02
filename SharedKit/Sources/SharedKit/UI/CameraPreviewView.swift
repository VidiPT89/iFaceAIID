import SwiftUI
import AVFoundation

#if os(iOS)
import UIKit

struct CameraPreviewView: UIViewRepresentable {
    let session: AVCaptureSession
    /// Told how far the picture is turned, now and on every change. Only an
    /// iPad turns; the iPhone app stays in portrait.
    let onRotation: (FrameRotation) -> Void

    func makeUIView(context: Context) -> PreviewUIView {
        let view = PreviewUIView()
        view.videoPreviewLayer.session = session
        view.videoPreviewLayer.videoGravity = .resizeAspectFill
        view.onRotation = onRotation
        return view
    }

    func updateUIView(_ uiView: PreviewUIView, context: Context) {}
}

/// How far a connection has to turn the camera's picture to stand upright on
/// the screen as it is being held.
enum FrameRotation: Equatable, Sendable {
    case angle(CGFloat)
    /// iPadOS 16 has no rotation coordinator.
    case orientation(AVCaptureVideoOrientation)

    func apply(to connection: AVCaptureConnection) {
        switch self {
        case .angle(let angle):
            guard #available(iOS 17, *), connection.isVideoRotationAngleSupported(angle) else { return }
            connection.videoRotationAngle = angle
        case .orientation(let orientation):
            guard connection.isVideoOrientationSupported else { return }
            connection.videoOrientation = orientation
        }
    }

    init(orientation: UIInterfaceOrientation) {
        switch orientation {
        case .landscapeLeft: self = .orientation(.landscapeLeft)
        case .landscapeRight: self = .orientation(.landscapeRight)
        case .portraitUpsideDown: self = .orientation(.portraitUpsideDown)
        default: self = .orientation(.portrait)
        }
    }
}

final class PreviewUIView: UIView {
    override static var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
    var videoPreviewLayer: AVCaptureVideoPreviewLayer {
        layer as! AVCaptureVideoPreviewLayer
    }

    var onRotation: ((FrameRotation) -> Void)?
    private var rotation: FrameRotation?
    private var coordinator: NSObject?
    private var observation: NSKeyValueObservation?

    override func layoutSubviews() {
        super.layoutSubviews()
        guard UIDevice.current.userInterfaceIdiom == .pad, let window else { return }
        if #available(iOS 17, *) {
            followCoordinator()
        } else if let scene = window.windowScene {
            turn(to: FrameRotation(orientation: scene.interfaceOrientation))
        }
    }

    /// Where the camera sits differs between iPads (on the short or the long
    /// edge), and only the coordinator knows.
    @available(iOS 17, *)
    private func followCoordinator() {
        guard coordinator == nil,
              let input = videoPreviewLayer.session?.inputs.first as? AVCaptureDeviceInput else { return }
        let coordinator = AVCaptureDevice.RotationCoordinator(device: input.device, previewLayer: videoPreviewLayer)
        self.coordinator = coordinator
        observation = coordinator.observe(\.videoRotationAngleForHorizonLevelPreview, options: [.initial, .new]) {
            [weak self] _, change in
            guard let angle = change.newValue else { return }
            DispatchQueue.main.async { self?.turn(to: .angle(angle)) }
        }
    }

    private func turn(to new: FrameRotation) {
        guard new != rotation, let connection = videoPreviewLayer.connection else { return }
        rotation = new
        new.apply(to: connection)
        onRotation?(new)
    }
}
#else
import AppKit

struct CameraPreviewView: NSViewRepresentable {
    let session: AVCaptureSession

    func makeNSView(context: Context) -> PreviewNSView {
        let view = PreviewNSView()
        view.videoPreviewLayer.session = session
        view.videoPreviewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateNSView(_ nsView: PreviewNSView, context: Context) {}
}

final class PreviewNSView: NSView {
    let videoPreviewLayer = AVCaptureVideoPreviewLayer()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer = videoPreviewLayer
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        wantsLayer = true
        layer = videoPreviewLayer
    }
}
#endif
