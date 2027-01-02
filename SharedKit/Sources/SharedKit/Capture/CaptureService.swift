@preconcurrency import AVFoundation
@preconcurrency import Vision
import Combine
#if os(iOS)
import UIKit
#endif

/// Runs hand and face detection off one shared camera session — both are
/// independent Vision requests over the same frame, so a single session
/// shows every result at once.
///
/// Shared by the iOS and macOS apps: the two used to keep separate copies,
/// and the iOS copy silently missed every lifecycle fix made on macOS (it
/// re-added the camera input on each start, so stopping and starting again
/// failed). Only camera selection and frame orientation differ per platform.
@MainActor
public final class CaptureService: NSObject, ObservableObject {
    @Published public internal(set) var hands: [DetectedHand] = []
    @Published public internal(set) var expression: FacialExpression = .none
    @Published public private(set) var expressionScores: ExpressionScores?
    @Published public internal(set) var faceDetected = false
    @Published public private(set) var currentFaceLandmarks: VNFaceLandmarks2D?
    @Published public private(set) var currentFaceBoundingBox: CGRect = .zero
    @Published public private(set) var videoSize: CGSize = .zero
    @Published public internal(set) var headMovement: HeadMovement = .none
    @Published public internal(set) var status: CaptureStatus = .idle
    @Published public internal(set) var identity: IdentityState = .checking
    /// Progress of a gesture being recorded; nil when none is.
    @Published public internal(set) var recordingStep: RecordingStep?
    @Published public internal(set) var registrationFeedback: String?
    @Published public private(set) var isStarting = false
    @Published public private(set) var failureMessage: LocalizedKey = .cameraError

    /// The challenge in progress, or the outcome of the one that just ended.
    @Published public internal(set) var challenge: ChallengeRound?
    @Published public internal(set) var challengeResult: ChallengeResult?
    /// What's on screen that was made for the first time ever, by raw value.
    @Published public internal(set) var firsts: [String] = []
    private var collector = Collector()
    /// A challenge was asked for with the camera off: it begins with the picture.
    private var challengePending = false

    public enum RecordingStep: Equatable, Sendable {
        case countdown(Int)
        case capturing
    }

    private let authorizationStatus: () -> AVAuthorizationStatus
    private let requestAccess: (@escaping @Sendable (Bool) -> Void) -> Void
    /// A fresh token per start/stop, so late permission callbacks and queued
    /// frames from an earlier run can't overwrite the current state.
    private var generation = UUID()

    // Everything below is only touched on `queue`, a dedicated serial
    // queue — never concurrently, just not provably so to the compiler
    // across the MainActor boundary.
    nonisolated(unsafe) private var activeGeneration: UUID?
    nonisolated(unsafe) private var isConfigured = false
    nonisolated(unsafe) public let session = AVCaptureSession()
    nonisolated(unsafe) private let output = AVCaptureVideoDataOutput()
    nonisolated(unsafe) private let handRequest = VNDetectHumanHandPoseRequest()
    /// Run alongside the landmarks request so the face observation carries
    /// continuous yaw *and pitch*: the landmarks request on its own reports
    /// no pitch at all (so nodding could never be detected) and a yaw stuck
    /// at 0 on MediaPipe's test portraits.
    nonisolated(unsafe) private let faceRectanglesRequest: VNDetectFaceRectanglesRequest = {
        let request = VNDetectFaceRectanglesRequest()
        request.revision = VNDetectFaceRectanglesRequestRevision3
        return request
    }()
    nonisolated(unsafe) private let faceRequest = VNDetectFaceLandmarksRequest()
    private var identityTracker = IdentityTracker()
    private var observers: Set<AnyCancellable> = []
    /// Whether the latest face is seen clearly enough to register: frontal,
    /// upright and not too far away.
    nonisolated(unsafe) private var latestFaceIsRegistrable = false
    nonisolated(unsafe) private var handStabilizers = HandStabilizers()
    /// Copy of the store's gestures for `queue`, refreshed on every change.
    nonisolated(unsafe) private var customGestures: [CustomGesture] = []
    nonisolated(unsafe) private var recording: GestureRecording?
    nonisolated(unsafe) private var isInChallenge = false
    nonisolated(unsafe) private let tracker = HeadMovementTracker()
    nonisolated(unsafe) private let expressionTracker = ExpressionBaselineTracker()
    nonisolated(unsafe) private var latestPixelBuffer: CVPixelBuffer?
    nonisolated(unsafe) private var latestFaceBoundingBox: CGRect?
    /// Feature-print extraction is comparatively expensive; recomputing it
    /// every frame at ~30fps buys no real accuracy for identification, so it
    /// only runs every Nth frame.
    nonisolated(unsafe) private var frameCounter = 0
    nonisolated private static let identityFrameInterval = 10
    private let queue = DispatchQueue(label: "faceaiid.capture.queue")
    /// On an iPad the camera connection itself turns and mirrors the frames,
    /// following the screen, so they arrive just as the preview shows them.
    /// Until the first turn is known they'd be sideways, and are skipped.
    private nonisolated let turnsFrames: Bool
    nonisolated(unsafe) private var framesAreTurned = false

    public override convenience init() {
        self.init(
            authorizationStatus: { AVCaptureDevice.authorizationStatus(for: .video) },
            requestAccess: { AVCaptureDevice.requestAccess(for: .video, completionHandler: $0) }
        )
    }

    init(
        authorizationStatus: @escaping () -> AVAuthorizationStatus,
        requestAccess: @escaping (@escaping @Sendable (Bool) -> Void) -> Void
    ) {
        self.authorizationStatus = authorizationStatus
        self.requestAccess = requestAccess
        #if os(iOS)
        turnsFrames = UIDevice.current.userInterfaceIdiom == .pad
        #else
        turnsFrames = false
        #endif
        super.init()
        handRequest.maximumHandCount = 2
        CustomGestureStore.shared.$gestures
            .sink { [weak self] gestures in
                guard let self else { return }
                self.queue.async { self.customGestures = gestures }
            }
            .store(in: &observers)
        observeCameraLoss()
    }

    /// The camera can go away while running: unplugged from a Mac, or the
    /// system's camera service failing. Without this the last picture stayed
    /// up as if nothing had happened. (An iPhone call or switching apps only
    /// pauses the session; the system resumes it on its own.)
    private func observeCameraLoss() {
        let center = NotificationCenter.default
        center.publisher(for: AVCaptureSession.runtimeErrorNotification, object: session)
            .map { _ in LocalizedKey.cameraError }
            .merge(with: center.publisher(for: AVCaptureDevice.wasDisconnectedNotification)
                .compactMap { [session] note in
                    let lost = note.object as? AVCaptureDevice
                    let inUse = session.inputs.compactMap { ($0 as? AVCaptureDeviceInput)?.device.uniqueID }
                    return lost.map { inUse.contains($0.uniqueID) } == true ? LocalizedKey.cameraDisconnected : nil
                })
            .receive(on: DispatchQueue.main)
            .sink { [weak self] message in
                MainActor.assumeIsolated {
                    guard let self, self.status == .running || self.isStarting else { return }
                    self.stop()
                    // Start from scratch next time, with whatever camera is there.
                    self.queue.async { self.isConfigured = false }
                    self.failureMessage = message
                    self.status = .failed
                }
            }
            .store(in: &observers)
    }

    /// Also starts the camera when it's off.
    public func startChallenge() {
        challengeResult = nil
        guard status == .running else {
            start()
            challengePending = isStarting
            return
        }
        challenge = ChallengeRound()
        queue.async { [self] in isInChallenge = true }
    }

    public func skipChallengeTarget() { challenge?.skip() }

    public func endChallenge() {
        challenge = nil
        challengeResult = nil
        queue.async { [self] in isInChallenge = false }
    }

    public func clearFeedback() { registrationFeedback = nil }

    /// Moves the challenge and the collection on by one frame.
    private func advance(gestures: [ShownGesture], others: [String], at now: TimeInterval) {
        challenge?.push(gestures, at: now)
        if let challenge, challenge.isOver {
            endChallenge()
            challengeResult = CollectionStore.shared.finish(score: challenge.score)
        }
        let made = gestures.compactMap { gesture -> String? in
            guard case .builtIn(let shape) = gesture, shape != .none else { return nil }
            return shape.rawValue
        }
        collector.push(made + others.filter { $0 != "none" }, at: now, into: .shared)
        if firsts != collector.firsts { firsts = collector.firsts }
    }

    public func recordGesture(name: String) {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, status == .running, recordingStep == nil else { return }
        registrationFeedback = nil
        recordingStep = .countdown(3)
        let token = generation
        queue.async { [self] in
            guard activeGeneration == token else { return }
            recording = GestureRecording(name: name)
        }
    }

    /// Advances a recording in progress with this frame's hand, if there is just one.
    nonisolated private func advanceRecording(_ shape: HandShape?, at now: TimeInterval, token: UUID) {
        guard var current = recording else { return }
        let step = current.push(shape, at: now)
        switch step {
        case .countdown, .capturing: recording = current
        case .finished, .noHand: recording = nil
        }
        let name = current.name
        Task { @MainActor in
            guard self.generation == token else { return }
            switch step {
            case .countdown(let seconds):
                if self.recordingStep != .countdown(seconds) { self.recordingStep = .countdown(seconds) }
            case .capturing:
                if self.recordingStep != .capturing { self.recordingStep = .capturing }
            case .finished(let samples):
                self.recordingStep = nil
                let saved = CustomGestureStore.shared.add(name: name, samples: samples)
                self.registrationFeedback = LocalizationManager.shared.string(saved ? .customSaved : .customSaveFailed)
            case .noHand:
                self.recordingStep = nil
                self.registrationFeedback = LocalizationManager.shared.string(.customNoHand)
            }
        }
    }

    public func start() {
        guard !isStarting, status != .running else { return }
        generation = UUID()
        let token = generation
        challengePending = false
        isStarting = true
        status = .idle
        registrationFeedback = nil
        switch authorizationStatus() {
        case .authorized:
            configureSession(token: token)
        case .notDetermined:
            requestAccess { [weak self] granted in
                Task { @MainActor in
                    guard let self, self.generation == token else { return }
                    if granted {
                        self.configureSession(token: token)
                    } else {
                        self.isStarting = false
                        self.status = .denied
                    }
                }
            }
        default:
            isStarting = false
            status = .denied
        }
    }

    public func stop() {
        generation = UUID()
        isStarting = false
        status = .idle
        hands = []
        expression = .none
        expressionScores = nil
        headMovement = .none
        identity = .checking
        recordingStep = nil
        challenge = nil
        challengeResult = nil
        challengePending = false
        collector = Collector()
        firsts = []
        faceDetected = false
        currentFaceLandmarks = nil
        currentFaceBoundingBox = .zero
        registrationFeedback = nil
        identityTracker.reset()
        queue.async { [self] in
            latestFaceIsRegistrable = false
            activeGeneration = nil
            if session.isRunning { session.stopRunning() }
            tracker.reset()
            expressionTracker.reset()
            handStabilizers.reset()
            recording = nil
            isInChallenge = false
            latestPixelBuffer = nil
            latestFaceBoundingBox = nil
            frameCounter = 0
        }
    }

    public func registerCurrentFace(name: String) {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, status == .running else { return }
        guard faceDetected else {
            registrationFeedback = LocalizationManager.shared.string(.faceIdNoFaceDetected)
            return
        }
        let token = generation
        queue.async { [weak self] in
            guard let self, self.activeGeneration == token else { return }
            // Read the frame on the same queue that writes it, never on MainActor.
            guard let buffer = self.latestPixelBuffer, let box = self.latestFaceBoundingBox else {
                Task { @MainActor in
                    guard self.generation == token else { return }
                    self.registrationFeedback = LocalizationManager.shared.string(.faceIdNoFaceDetected)
                }
                return
            }
            guard self.latestFaceIsRegistrable else {
                Task { @MainActor in
                    guard self.generation == token else { return }
                    self.registrationFeedback = LocalizationManager.shared.string(.faceIdLowQuality)
                }
                return
            }
            let observation = try? FaceIdentification.featurePrint(
                from: buffer, faceBoundingBox: box, orientation: frameOrientation
            )
            Task { @MainActor in
                guard self.generation == token else { return }
                guard let observation else {
                    self.registrationFeedback = LocalizationManager.shared.string(.faceIdRegistrationFailed)
                    return
                }
                guard FaceIdentityStore.shared.register(name: name, observation: observation) else {
                    self.registrationFeedback = LocalizationManager.shared.string(.faceIdRegistrationFailed)
                    return
                }
                let count = FaceIdentityStore.shared.sampleCount(for: name)
                self.registrationFeedback = "\(LocalizationManager.shared.string(.faceIdSampleSaved)) (\(count)/\(FaceIdentityStore.maxSamples))"
            }
        }
    }

    private func configureSession(token: UUID) {
        queue.async { [weak self] in
            guard let self else { return }
            if !self.isConfigured {
                self.session.beginConfiguration()
                self.session.inputs.forEach(self.session.removeInput)
                self.session.outputs.forEach(self.session.removeOutput)
                self.session.sessionPreset = .high
                self.framesAreTurned = false
                #if os(iOS)
                // Without this an iPad cuts the camera when another app shares the screen.
                if self.session.isMultitaskingCameraAccessSupported {
                    self.session.isMultitaskingCameraAccessEnabled = true
                }
                #endif
                guard let device = Self.captureDevice() else {
                    self.session.commitConfiguration()
                    self.reportFailure(.cameraUnavailable, token: token, reason: "no video capture device")
                    return
                }
                do {
                    let input = try AVCaptureDeviceInput(device: device)
                    guard self.session.canAddInput(input) else {
                        self.session.commitConfiguration()
                        self.reportFailure(.cameraError, token: token, reason: "cannot add input for \(device.localizedName)")
                        return
                    }
                    self.session.addInput(input)
                    guard self.session.canAddOutput(self.output) else {
                        self.session.removeInput(input)
                        self.session.commitConfiguration()
                        self.reportFailure(.cameraError, token: token, reason: "cannot add video output")
                        return
                    }
                    self.output.alwaysDiscardsLateVideoFrames = true
                    self.output.setSampleBufferDelegate(self, queue: self.queue)
                    self.session.addOutput(self.output)
                    self.session.commitConfiguration()
                    self.isConfigured = true
                } catch {
                    self.session.commitConfiguration()
                    self.reportFailure(.cameraError, token: token, reason: "\(error)")
                    return
                }
            }
            self.activeGeneration = token
            if !self.session.isRunning { self.session.startRunning() }
            let running = self.session.isRunning
            if !running { print("[FaceAIID] capture session did not start running") }
            Task { @MainActor in
                guard self.generation == token else { return }
                self.isStarting = false
                self.status = running ? .running : .failed
                self.failureMessage = .cameraError
                if running, self.challengePending { self.startChallenge() }
                self.challengePending = false
            }
        }
    }

    nonisolated private func reportFailure(_ message: LocalizedKey, token: UUID, reason: String) {
        print("[FaceAIID] could not open the camera: \(reason)")
        Task { @MainActor in
            guard self.generation == token else { return }
            self.failureMessage = message
            self.isStarting = false
            self.status = .failed
        }
    }

    // MARK: - Platform differences

    #if os(iOS)
    /// Keeps what Vision sees aligned with the preview as an iPad is turned.
    func turnFrames(to rotation: FrameRotation) {
        guard turnsFrames else { return }
        queue.async { [self] in
            guard let connection = output.connection(with: .video) else { return }
            rotation.apply(to: connection)
            if connection.isVideoMirroringSupported {
                connection.automaticallyAdjustsVideoMirroring = false
                connection.isVideoMirrored = true
            }
            framesAreTurned = true
        }
    }
    #endif

    nonisolated private static func captureDevice() -> AVCaptureDevice? {
        #if os(iOS)
        AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front)
        #else
        AVCaptureDevice.default(for: .video)
        #endif
    }

    /// Front camera buffers on a portrait-locked iPhone arrive in the
    /// sensor's native landscape orientation; `.leftMirrored` makes Vision
    /// see an upright, mirrored frame (a 90°-rotated face badly hurts
    /// detection). A Mac camera delivers frames upright and un-mirrored.
    /// Vision's yaw is positive when the nose moves toward the image's
    /// right (measured on MediaPipe's portrait and its mirror image). In
    /// the Mac's un-mirrored frame that's the person turning to their own
    /// left; the iPhone's frame is mirrored, so the sign flips there.
    nonisolated private static let yawTowardOwnLeft: Double = {
        #if os(iOS)
        -1
        #else
        1
        #endif
    }()

    nonisolated private var frameOrientation: CGImagePropertyOrientation {
        #if os(iOS)
        turnsFrames ? .up : .leftMirrored
        #else
        .up
        #endif
    }

    /// Vision reports landmarks relative to the image *after* applying the
    /// orientation above — rotated 90° on iOS — so the size used to map them
    /// back onto the preview must be swapped relative to the raw buffer there,
    /// except on an iPad, whose frames arrive already turned.
    nonisolated private func orientedSize(of pixelBuffer: CVPixelBuffer) -> CGSize {
        let width = CVPixelBufferGetWidth(pixelBuffer)
        let height = CVPixelBufferGetHeight(pixelBuffer)
        #if os(iOS)
        return turnsFrames ? CGSize(width: width, height: height) : CGSize(width: height, height: width)
        #else
        return CGSize(width: width, height: height)
        #endif
    }
}

extension CaptureService: AVCaptureVideoDataOutputSampleBufferDelegate {
    nonisolated public func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        guard let token = activeGeneration, !turnsFrames || framesAreTurned,
              let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: frameOrientation, options: [:])
        let videoSize = orientedSize(of: pixelBuffer)
        let now = CMSampleBufferGetPresentationTimeStamp(sampleBuffer).seconds

        do {
            try handler.perform([handRequest, faceRectanglesRequest, faceRequest])

            let observations = handRequest.results ?? []
            let aspect = videoSize.height > 0 ? videoSize.width / videoSize.height : 1
            let seen = observations.map { observation -> (landmarks: HandLandmarks, handedness: Handedness, shape: HandShape?, gesture: ShownGesture) in
                let landmarks = VisionHandMapping.landmarks(from: observation)
                let corrected = landmarks.aspectCorrected(aspect)
                let handedness = VisionHandMapping.handedness(from: observation)
                let shape = HandShape(corrected, handedness: handedness)
                // A gesture the user took the trouble to record beats a built-in
                // one, except in a challenge, where it could make the target impossible.
                let custom = isInChallenge ? nil : shape.flatMap { CustomGesture.match($0, in: customGestures) }
                let gesture = custom.map(ShownGesture.custom) ?? .builtIn(HandGestureClassifier.classify(corrected))
                return (landmarks, handedness, shape, gesture)
            }
            let shown = handStabilizers.push(seen.map { ($0.handedness, $0.gesture) })
            let detectedHands = zip(seen, shown).enumerated().map { index, hand in
                DetectedHand(id: index, landmarks: hand.0.landmarks, gesture: hand.1, handedness: hand.0.handedness)
            }
            // With two hands in view there's no telling which one is meant.
            advanceRecording(seen.count == 1 ? seen[0].shape : nil, at: now, token: token)

            // The person closest to the camera, not whoever Vision lists first.
            let nearest = faceRequest.results?.max {
                $0.boundingBox.width * $0.boundingBox.height < $1.boundingBox.width * $1.boundingBox.height
            }
            guard let face = nearest, let landmarks2D = face.landmarks else {
                tracker.reset()
                expressionTracker.reset()
                latestPixelBuffer = nil
                latestFaceBoundingBox = nil
                latestFaceIsRegistrable = false
                Task { @MainActor in
                    self.identityTracker.reset()
                    guard self.generation == token, self.status == .running else { return }
                    self.hands = detectedHands
                    self.advance(gestures: shown, others: [], at: now)
                    self.videoSize = videoSize
                    self.expression = .none
                    self.expressionScores = nil
                    self.headMovement = .none
                    self.identity = .checking
                    self.faceDetected = false
                    self.currentFaceLandmarks = nil
                }
                return
            }

            let scores = FacialExpressionClassifier.scores(landmarks2D)
            let expression = scores.map { expressionTracker.classify($0) } ?? .none
            let yaw = (face.yaw?.doubleValue ?? 0) * Self.yawTowardOwnLeft
            let pitch = face.pitch?.doubleValue ?? 0
            let roll = face.roll?.doubleValue ?? 0
            let movement = tracker.push(pitch: pitch, yaw: yaw, roll: roll, at: now)

            latestPixelBuffer = pixelBuffer
            latestFaceBoundingBox = face.boundingBox
            // A turned or tilted face gives an unreliable feature print (a
            // 90°-rotated portrait scored 0.71-0.94 against the same person).
            let faceIsClear = abs(yaw) < 0.35 && abs(roll) < 0.3
            latestFaceIsRegistrable = faceIsClear && face.boundingBox.width >= 0.1

            frameCounter += 1
            let shouldCheckIdentity = faceIsClear && frameCounter % Self.identityFrameInterval == 0
            let identityObservation = shouldCheckIdentity
                ? try? FaceIdentification.featurePrint(
                    from: pixelBuffer, faceBoundingBox: face.boundingBox, orientation: frameOrientation
                )
                : nil

            Task { @MainActor in
                guard self.generation == token, self.status == .running else { return }
                self.hands = detectedHands
                self.advance(gestures: shown, others: [expression.rawValue, movement.rawValue], at: now)
                self.videoSize = videoSize
                self.expression = expression
                self.expressionScores = scores
                self.headMovement = movement
                self.faceDetected = true
                self.currentFaceLandmarks = landmarks2D
                self.currentFaceBoundingBox = face.boundingBox
                if shouldCheckIdentity {
                    let name = identityObservation.flatMap { FaceIdentityStore.shared.match($0) }?.name
                    self.identity = self.identityTracker.judged(name, at: now)
                } else {
                    self.identity = self.identityTracker.idle(faceIsClear: faceIsClear, at: now)
                }
            }
        } catch {
            latestPixelBuffer = nil
            latestFaceBoundingBox = nil
            // Best-effort per-frame detection; a single failed frame is not fatal.
            print("[FaceAIID] detection frame failed: \(error)")
        }
    }
}
