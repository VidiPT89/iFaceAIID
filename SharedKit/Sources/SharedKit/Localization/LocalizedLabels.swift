/// Maps each detection enum to its localized display string in one place.
extension DetectedGesture {
    public var localizedKey: LocalizedKey {
        switch self {
        case .thumbsUp: return .gestureThumbsUp
        case .openPalm: return .gestureOpenPalm
        case .closedFist: return .gestureClosedFist
        case .peaceSign: return .gesturePeaceSign
        case .pointing: return .gesturePointing
        case .thumbsDown: return .gestureThumbsDown
        case .threeFingers: return .gestureThreeFingers
        case .shaka: return .gestureShaka
        case .iLoveYou: return .gestureILoveYou
        case .letterD: return .gestureLetterD
        case .letterF: return .gestureLetterF
        case .letterI: return .gestureLetterI
        case .letterL: return .gestureLetterL
        case .letterO: return .gestureLetterO
        case .rockOn: return .gestureRockOn
        case .letterB: return .gestureLetterB
        case .letterU: return .gestureLetterU
        case .fingersCrossed: return .gestureFingersCrossed
        case .none: return .gestureNone
        }
    }

    /// How to make the shape, in a sentence; nil for `none`.
    public var howToKey: LocalizedKey? {
        switch self {
        case .thumbsUp: return .howThumbsUp
        case .thumbsDown: return .howThumbsDown
        case .openPalm: return .howOpenPalm
        case .closedFist: return .howClosedFist
        case .peaceSign: return .howPeaceSign
        case .pointing: return .howPointing
        case .threeFingers: return .howThreeFingers
        case .shaka: return .howShaka
        case .iLoveYou: return .howILoveYou
        case .rockOn: return .howRockOn
        case .fingersCrossed: return .howFingersCrossed
        case .letterB: return .howLetterB
        case .letterD: return .howLetterD
        case .letterF: return .howLetterF
        case .letterI: return .howLetterI
        case .letterL: return .howLetterL
        case .letterO: return .howLetterO
        case .letterU: return .howLetterU
        case .none: return nil
        }
    }
}

extension Handedness {
    public var localizedKey: LocalizedKey? {
        switch self {
        case .left: return .handLeft
        case .right: return .handRight
        case .unknown: return nil
        }
    }
}

extension ShownGesture {
    /// The gesture's name in the app's language, or the one its owner gave it.
    @MainActor
    func name(using localization: LocalizationManager) -> String {
        switch self {
        case .builtIn(let shape): return localization.string(shape.localizedKey)
        case .custom(let name): return name
        }
    }
}

extension FacialExpression {
    public var localizedKey: LocalizedKey {
        switch self {
        case .smile: return .expressionSmile
        case .sad: return .expressionSad
        case .surprised: return .expressionSurprised
        case .angry: return .expressionAngry
        case .blink: return .expressionBlink
        case .laugh: return .expressionLaugh
        case .kiss: return .expressionKiss
        case .mouthOpen: return .expressionMouthOpen
        case .browsRaised: return .expressionBrowsRaised
        case .wink: return .expressionWink
        case .none: return .expressionNone
        }
    }
}

extension HeadMovement {
    public var localizedKey: LocalizedKey {
        switch self {
        case .nodYes: return .headNodYes
        case .shakeNo: return .headShakeNo
        case .tilt: return .headTilt
        case .turnLeft: return .headTurnLeft
        case .turnRight: return .headTurnRight
        case .lookUp: return .headLookUp
        case .lookDown: return .headLookDown
        case .none: return .headNone
        }
    }
}
