import Foundation
import Combine

public enum AppLanguage: String, CaseIterable, Sendable {
    case portuguese = "pt"
    case english = "en"

    public var displayName: String {
        switch self {
        case .portuguese: return "Português"
        case .english: return "English"
        }
    }
}

public enum LocalizedKey: String, Sendable {
    case appTagline
    case splashDevelopedBy
    case cameraCancel
    case cameraStarting
    case cameraUnavailable
    case cameraOpenSettings
    case faceIdRegistrationFailed
    case cameraStart
    case cameraStop
    case cameraDenied
    case cameraError
    case gestureNone
    case gestureThumbsUp
    case gestureOpenPalm
    case gestureClosedFist
    case gesturePeaceSign
    case gesturePointing
    case gestureThumbsDown
    case gestureThreeFingers
    case gestureShaka
    case gestureILoveYou
    case howThumbsUp
    case howThumbsDown
    case howOpenPalm
    case howClosedFist
    case howPeaceSign
    case howPointing
    case howThreeFingers
    case howShaka
    case howILoveYou
    case howRockOn
    case howFingersCrossed
    case howLetterB
    case howLetterD
    case howLetterF
    case howLetterI
    case howLetterL
    case howLetterO
    case howLetterU
    case gestureLetterD
    case gestureLetterF
    case gestureLetterI
    case gestureLetterL
    case gestureLetterO
    case gestureRockOn
    case gestureLetterB
    case gestureLetterU
    case gestureFingersCrossed
    case modeLabel
    case modeHands
    case modeFace
    case modePeople
    case handsTitle
    case handsIntro
    case handsHint
    case faceTitle
    case faceIntro
    case faceHint
    case faceMissing
    case peopleTitle
    case peopleIntro
    case peopleHello
    case peopleAdd
    case peopleAddHint
    case peopleNeedsCamera
    case peopleKnown
    case peopleNone
    case peopleSamples
    case cameraProblem
    case cameraRetry
    case stageExpand
    case stageShrink
    case challengeTitle
    case challengeIntro
    case challengeStart
    case challengeBest
    case challengeScore
    case challengeTime
    case challengeSkip
    case challengeEnd
    case challengeOver
    case challengeRecord
    case challengeAgain
    case collectionTitle
    case collectionGestures
    case collectionASL
    case collectionExpressions
    case collectionMovements
    case collectionFound
    case collectionNew
    case collectionReset
    case collectionResetHint
    case customTitle
    case customNamePlaceholder
    case customNeedsCamera
    case settingsTitle
    case settingsPrivacy
    case settingsPolicy
    case commonClose
    case debugTitle
    case debugHint
    case handLeft
    case handRight
    case expressionNone
    case expressionSmile
    case expressionSad
    case expressionSurprised
    case expressionAngry
    case expressionBlink
    case expressionLaugh
    case expressionKiss
    case expressionMouthOpen
    case expressionBrowsRaised
    case expressionWink
    case headNone
    case headNodYes
    case headShakeNo
    case headTilt
    case headTurnLeft
    case headTurnRight
    case headLookUp
    case headLookDown
    case faceIdNamePlaceholder
    case faceIdRegister
    case faceIdNoFaceDetected
    case faceIdSampleSaved
    case faceIdUnknown
    case faceIdRemove
    case faceIdLowQuality
    case languageLabel
    case themeLabel
    case themeLight
    case themeDark
    case themeSystem
    case faceIdPrivacyNote
    case faceIdChecking
    case cameraDisconnected
    case customRecord
    case customGetReady
    case customRecording
    case customSaved
    case customNoHand
    case customSaveFailed
    case customHint
}

#if os(iOS)
private let cameraDeniedPT = "Permissão de câmara recusada. Ativa-a em Definições → iFaceAIID → Câmara."
private let cameraDeniedEN = "Camera permission was denied. Enable it in Settings → iFaceAIID → Camera."
#else
private let cameraDeniedPT = "Permissão de câmara recusada. Ativa-a em Definições do Sistema → Privacidade e Segurança → Câmara."
private let cameraDeniedEN = "Camera permission was denied. Enable it in System Settings → Privacy & Security → Camera."
#endif

private let strings: [AppLanguage: [LocalizedKey: String]] = [
    .portuguese: [
        .appTagline: "Reconhecimento de gestos e expressões em tempo real",
        .splashDevelopedBy: "Criado por David Arsénio Martins",
        .cameraCancel: "Cancelar",
        .cameraStarting: "A preparar a câmara…",
        .cameraUnavailable: "Não foi encontrada nenhuma câmara. Liga uma câmara e tenta novamente.",
        .cameraOpenSettings: "Abrir definições de câmara",
        .faceIdRegistrationFailed: "Não foi possível guardar este rosto. Tenta novamente com boa iluminação.",
        .cameraStart: "Iniciar câmara",
        .cameraStop: "Parar câmara",
        .cameraDenied: cameraDeniedPT,
        .cameraError: "Não foi possível aceder à câmara.",
        .gestureNone: "Nenhum gesto detetado",
        .gestureThumbsUp: "Fixe",
        .gestureOpenPalm: "Mão aberta",
        .gestureClosedFist: "Punho fechado",
        .gesturePeaceSign: "Sinal de paz",
        .gesturePointing: "A apontar",
        .gestureThumbsDown: "Não gostei",
        .gestureThreeFingers: "Três dedos",
        .gestureShaka: "Shaka",
        .gestureILoveYou: "Amo-te",
        .gestureLetterD: "Letra D",
        .gestureLetterF: "OK",
        .gestureLetterI: "Letra I",
        .gestureLetterL: "Letra L",
        .gestureLetterO: "Letra O",
        .gestureRockOn: "Rock on",
        .gestureLetterB: "Letra B",
        .gestureLetterU: "Letra U",
        .gestureFingersCrossed: "Dedos cruzados",
        .howThumbsUp: "Fecha a mão e levanta o polegar.",
        .howThumbsDown: "Fecha a mão e aponta o polegar para baixo.",
        .howOpenPalm: "Abre a mão, com todos os dedos esticados e o polegar de fora.",
        .howClosedFist: "Fecha a mão, com o polegar por cima dos dedos.",
        .howPeaceSign: "Estica o indicador e o médio, bem afastados.",
        .howPointing: "Estica só o indicador, para cima.",
        .howThreeFingers: "Estica o indicador, o médio e o anelar.",
        .howShaka: "Estica o polegar e o mindinho e dobra os outros.",
        .howILoveYou: "Estica o polegar, o indicador e o mindinho.",
        .howRockOn: "Estica o indicador e o mindinho, com o polegar dobrado.",
        .howFingersCrossed: "Cruza o médio por cima do indicador.",
        .howLetterB: "Estica os quatro dedos e dobra o polegar sobre a palma.",
        .howLetterD: "Indicador para cima; a ponta do polegar toca na do médio.",
        .howLetterF: "Junta as pontas do polegar e do indicador e estica os outros.",
        .howLetterI: "Estica só o mindinho, com o polegar dobrado.",
        .howLetterL: "Indicador para cima e polegar bem esticado para o lado.",
        .howLetterO: "Junta as pontas do polegar e do indicador num círculo e dobra os outros.",
        .howLetterU: "Estica o indicador e o médio, bem juntos.",
        .modeLabel: "Modo",
        .modeHands: "Mãos",
        .modeFace: "Rosto",
        .modePeople: "Pessoas",
        .handsTitle: "Mostra uma mão",
        .handsIntro: "A app reconhece 18 gestos, e os que tu inventares. O vídeo nunca sai do teu dispositivo.",
        .handsHint: "Mostra uma mão à câmara",
        .faceTitle: "Faz uma careta",
        .faceIntro: "Sorri, pisca o olho ou acena que sim. O vídeo nunca sai do teu dispositivo.",
        .faceHint: "Agora muda de expressão",
        .faceMissing: "Põe a cara à frente da câmara",
        .peopleTitle: "Quem está aí?",
        .peopleIntro: "Regista a tua cara uma vez e a app passa a saber quem és.",
        .peopleHello: "Olá",
        .peopleAdd: "Registar uma pessoa",
        .peopleAddHint: "Olha de frente para a câmara. Regista várias vezes, de ângulos diferentes, para a app acertar mais.",
        .peopleNeedsCamera: "Inicia a câmara para registares alguém.",
        .peopleKnown: "Pessoas registadas",
        .peopleNone: "Ainda não há ninguém registado.",
        .peopleSamples: "Amostras",
        .cameraProblem: "Sem câmara",
        .cameraRetry: "Tentar outra vez",
        .stageExpand: "Aumentar a câmara",
        .stageShrink: "Mostrar o painel",
        .challengeTitle: "Desafio de 60 segundos",
        .challengeIntro: "A app pede um gesto, tu fazes. Quantos consegues?",
        .challengeStart: "Jogar",
        .challengeBest: "Recorde",
        .challengeScore: "Gestos feitos",
        .challengeTime: "Segundos",
        .challengeSkip: "Passar à frente",
        .challengeEnd: "Terminar",
        .challengeOver: "Acabou o tempo",
        .challengeRecord: "Novo recorde!",
        .challengeAgain: "Jogar outra vez",
        .collectionTitle: "Coleção",
        .collectionGestures: "Gestos para descobrir",
        .collectionASL: "Língua gestual americana (ASL)",
        .collectionExpressions: "Expressões para descobrir",
        .collectionMovements: "Movimentos da cabeça",
        .collectionFound: "descoberto",
        .collectionNew: "Novo",
        .collectionReset: "Recomeçar",
        .collectionResetHint: "Volta a descobrir tudo do início.",
        .customTitle: "Os teus gestos",
        .customNamePlaceholder: "Nome do teu gesto",
        .customNeedsCamera: "Inicia a câmara para gravares um gesto teu.",
        .settingsTitle: "Definições",
        .settingsPolicy: "Política de privacidade",
        .settingsPrivacy: "O vídeo é analisado no teu dispositivo e nunca é enviado.",
        .commonClose: "Fechar",
        .debugTitle: "Números de diagnóstico",
        .debugHint: "Mostra o que a app está a medir.",
        .handLeft: "Mão esquerda",
        .handRight: "Mão direita",
        .expressionNone: "Nenhuma expressão detetada",
        .expressionSmile: "Sorriso",
        .expressionSad: "Tristeza",
        .expressionSurprised: "Surpresa",
        .expressionAngry: "Zanga",
        .expressionBlink: "Olhos fechados",
        .expressionLaugh: "Riso",
        .expressionKiss: "Beijinho",
        .expressionMouthOpen: "Boca aberta",
        .expressionBrowsRaised: "Sobrancelhas levantadas",
        .expressionWink: "Piscar o olho",
        .headNone: "Sem movimento detetado",
        .headNodYes: "Sim com a cabeça",
        .headShakeNo: "Não com a cabeça",
        .headTilt: "Cabeça inclinada",
        .headTurnLeft: "Para a esquerda",
        .headTurnRight: "Para a direita",
        .headLookUp: "Para cima",
        .headLookDown: "Para baixo",
        .faceIdNamePlaceholder: "Nome da pessoa",
        .faceIdRegister: "Registar",
        .faceIdNoFaceDetected: "Não vejo nenhum rosto. Aproxima-te da câmara.",
        .faceIdSampleSaved: "Amostra guardada",
        .faceIdUnknown: "Rosto não reconhecido",
        .faceIdRemove: "Remover",
        .faceIdLowQuality: "Imagem pouco nítida. Olha de frente para a câmara, aproxima-te e tenta outra vez.",
        .languageLabel: "Idioma",
        .themeLabel: "Aspeto",
        .themeLight: "Claro",
        .themeDark: "Escuro",
        .themeSystem: "Sistema",
        .faceIdPrivacyNote: "Regista só quem concordar. O reconhecimento é aproximado. Os rostos ficam guardados só neste dispositivo e nunca são enviados. Remove uma pessoa e os dados dela são apagados.",
        .faceIdChecking: "A analisar…",
        .cameraDisconnected: "A câmara foi desligada. Volta a ligá-la e tenta outra vez.",
        .customRecord: "Gravar",
        .customGetReady: "Põe a mão em posição",
        .customRecording: "Mantém o gesto",
        .customSaved: "Gesto guardado. Experimenta fazê-lo!",
        .customNoHand: "Não consegui ver a mão. Mostra só uma e tenta outra vez.",
        .customSaveFailed: "Não foi possível guardar o gesto. Tenta novamente.",
        .customHint: "Mostra uma mão e mantém o gesto depois da contagem.",
    ],
    .english: [
        .appTagline: "Real-time gesture and expression recognition",
        .splashDevelopedBy: "Developed by David Arsénio Martins",
        .cameraCancel: "Cancel",
        .cameraStarting: "Getting the camera ready…",
        .cameraUnavailable: "No camera found. Connect a camera and try again.",
        .cameraOpenSettings: "Open camera settings",
        .faceIdRegistrationFailed: "Could not save this face. Try again with good lighting.",
        .cameraStart: "Start camera",
        .cameraStop: "Stop camera",
        .cameraDenied: cameraDeniedEN,
        .cameraError: "Could not access the camera.",
        .gestureNone: "No gesture detected",
        .gestureThumbsUp: "Thumbs up",
        .gestureOpenPalm: "Open palm",
        .gestureClosedFist: "Closed fist",
        .gesturePeaceSign: "Peace sign",
        .gesturePointing: "Pointing",
        .gestureThumbsDown: "Thumbs down",
        .gestureThreeFingers: "Three fingers",
        .gestureShaka: "Shaka",
        .gestureILoveYou: "I love you",
        .gestureLetterD: "Letter D",
        .gestureLetterF: "OK",
        .gestureLetterI: "Letter I",
        .gestureLetterL: "Letter L",
        .gestureLetterO: "Letter O",
        .gestureRockOn: "Rock on",
        .gestureLetterB: "Letter B",
        .gestureLetterU: "Letter U",
        .gestureFingersCrossed: "Fingers crossed",
        .howThumbsUp: "Close your hand and stick your thumb up.",
        .howThumbsDown: "Close your hand and point your thumb down.",
        .howOpenPalm: "Open your hand with every finger straight and the thumb out.",
        .howClosedFist: "Close your hand with the thumb over the fingers.",
        .howPeaceSign: "Straighten your index and middle fingers, well apart.",
        .howPointing: "Straighten only your index finger, pointing up.",
        .howThreeFingers: "Straighten your index, middle and ring fingers.",
        .howShaka: "Stick out your thumb and pinky and fold the rest.",
        .howILoveYou: "Stick out your thumb, index finger and pinky.",
        .howRockOn: "Straighten your index finger and pinky, thumb folded.",
        .howFingersCrossed: "Cross your middle finger over your index finger.",
        .howLetterB: "Straighten all four fingers and fold the thumb across your palm.",
        .howLetterD: "Index finger up; the thumb tip touches the middle fingertip.",
        .howLetterF: "Touch thumb and index fingertips together and straighten the rest.",
        .howLetterI: "Straighten only your pinky, thumb folded.",
        .howLetterL: "Index finger up and thumb straight out to the side.",
        .howLetterO: "Make a circle with thumb and index fingertips and fold the rest.",
        .howLetterU: "Straighten your index and middle fingers, held together.",
        .modeLabel: "Mode",
        .modeHands: "Hands",
        .modeFace: "Face",
        .modePeople: "People",
        .handsTitle: "Show your hand",
        .handsIntro: "The app knows 18 gestures, plus any you make up. Video never leaves your device.",
        .handsHint: "Show the camera your hand",
        .faceTitle: "Make a face",
        .faceIntro: "Smile, wink or nod. Video never leaves your device.",
        .faceHint: "Now change your expression",
        .faceMissing: "Put your face in front of the camera",
        .peopleTitle: "Who’s there?",
        .peopleIntro: "Register your face once and the app will know who you are.",
        .peopleHello: "Hello",
        .peopleAdd: "Register someone",
        .peopleAddHint: "Look straight at the camera. Register several times, from different angles, for better accuracy.",
        .peopleNeedsCamera: "Start the camera to register someone.",
        .peopleKnown: "Registered people",
        .peopleNone: "Nobody is registered yet.",
        .peopleSamples: "Samples",
        .cameraProblem: "No camera",
        .cameraRetry: "Try again",
        .stageExpand: "Enlarge camera",
        .stageShrink: "Show panel",
        .challengeTitle: "60-second challenge",
        .challengeIntro: "The app asks for a gesture, you make it. How many can you do?",
        .challengeStart: "Play",
        .challengeBest: "Best",
        .challengeScore: "Gestures made",
        .challengeTime: "Seconds",
        .challengeSkip: "Skip",
        .challengeEnd: "End",
        .challengeOver: "Time’s up",
        .challengeRecord: "New best!",
        .challengeAgain: "Play again",
        .collectionTitle: "Collection",
        .collectionGestures: "Gestures to find",
        .collectionASL: "American Sign Language (ASL)",
        .collectionExpressions: "Expressions to find",
        .collectionMovements: "Head movements",
        .collectionFound: "found",
        .collectionNew: "New",
        .collectionReset: "Reset",
        .collectionResetHint: "Find everything again from scratch.",
        .customTitle: "Your gestures",
        .customNamePlaceholder: "Name of your gesture",
        .customNeedsCamera: "Start the camera to record your own gesture.",
        .settingsTitle: "Settings",
        .settingsPolicy: "Privacy policy",
        .settingsPrivacy: "Video is analysed on your device and never sent.",
        .commonClose: "Close",
        .debugTitle: "Diagnostic numbers",
        .debugHint: "Shows what the app is measuring.",
        .handLeft: "Left hand",
        .handRight: "Right hand",
        .expressionNone: "No expression detected",
        .expressionSmile: "Smile",
        .expressionSad: "Sad",
        .expressionSurprised: "Surprised",
        .expressionAngry: "Angry",
        .expressionBlink: "Eyes closed",
        .expressionLaugh: "Laugh",
        .expressionKiss: "Kiss",
        .expressionMouthOpen: "Mouth open",
        .expressionBrowsRaised: "Eyebrows raised",
        .expressionWink: "Wink",
        .headNone: "No movement detected",
        .headNodYes: "Nodding yes",
        .headShakeNo: "Shaking no",
        .headTilt: "Head tilted",
        .headTurnLeft: "To the left",
        .headTurnRight: "To the right",
        .headLookUp: "Up",
        .headLookDown: "Down",
        .faceIdNamePlaceholder: "Person’s name",
        .faceIdRegister: "Register",
        .faceIdNoFaceDetected: "No face in view. Move closer to the camera.",
        .faceIdSampleSaved: "Sample saved",
        .faceIdUnknown: "Face not recognized",
        .faceIdRemove: "Remove",
        .faceIdLowQuality: "Image not clear enough. Face the camera, move closer and try again.",
        .languageLabel: "Language",
        .themeLabel: "Appearance",
        .themeLight: "Light",
        .themeDark: "Dark",
        .themeSystem: "System",
        .faceIdPrivacyNote: "Only register people who agree. Recognition is approximate. Faces are stored only on this device and are never sent. Removing a person deletes their data.",
        .faceIdChecking: "Checking…",
        .cameraDisconnected: "The camera was disconnected. Reconnect it and try again.",
        .customRecord: "Record",
        .customGetReady: "Get your hand in position",
        .customRecording: "Hold the gesture",
        .customSaved: "Gesture saved. Try it out!",
        .customNoHand: "Couldn't see your hand. Show just one and try again.",
        .customSaveFailed: "Could not save the gesture. Please try again.",
        .customHint: "Show one hand and hold the gesture after the countdown.",
    ],
]

@MainActor
public final class LocalizationManager: ObservableObject {
    public static let shared = LocalizationManager()

    private static let storageKey = "faceaiid.language"

    @Published public var language: AppLanguage {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: Self.storageKey) }
    }

    private init() {
        if let stored = UserDefaults.standard.string(forKey: Self.storageKey),
           let language = AppLanguage(rawValue: stored) {
            self.language = language
        } else {
            let preferred = Locale.preferredLanguages.first ?? "en"
            self.language = preferred.hasPrefix("pt") ? .portuguese : .english
        }
    }

    public func string(_ key: LocalizedKey) -> String {
        strings[language]?[key] ?? key.rawValue
    }
}
