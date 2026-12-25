import Foundation
import Combine

public enum AppLanguage: String, CaseIterable, Sendable {
    case portuguese = "pt"
    case english = "en"

    public var displayCode: String {
        switch self {
        case .portuguese: return "PT"
        case .english: return "EN"
        }
    }
}

public enum LocalizedKey: String, Sendable {
    case appTitle
    case appTagline
    case splashDevelopedBy
    case heroSubtitleUnified
    case cameraCancel
    case cameraStarting
    case cameraReady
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
    case practiceStart
    case practiceStop
    case practiceScore
    case practiceSkip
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
    case handLeft
    case handRight
    case footerPrivacy
    case footerDevelopedBy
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
    case debugShow
    case debugHide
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
private let cameraDeniedPT = "Permissão de câmara recusada. Ativa-a em Definições → Face AI ID → Câmara."
private let cameraDeniedEN = "Camera permission was denied. Enable it in Settings → Face AI ID → Camera."
#else
private let cameraDeniedPT = "Permissão de câmara recusada. Ativa-a em Definições do Sistema → Privacidade e Segurança → Câmara."
private let cameraDeniedEN = "Camera permission was denied. Enable it in System Settings → Privacy & Security → Camera."
#endif

private let strings: [AppLanguage: [LocalizedKey: String]] = [
    .portuguese: [
        .appTitle: "Face AI ID",
        .appTagline: "Reconhecimento de gestos em tempo real",
        .splashDevelopedBy: "Criado por David Arsénio Martins",
        .heroSubtitleUnified: "Aponta a câmara à tua mão e à tua cara. Deteta gestos, expressões, movimento de cabeça e reconhece quem és, tudo ao mesmo tempo, processado localmente no dispositivo.",
        .cameraCancel: "Cancelar arranque",
        .cameraStarting: "A iniciar a câmara…",
        .cameraReady: "Pronto para começar. Carrega em Iniciar câmara.",
        .cameraUnavailable: "Não foi encontrada nenhuma câmara. Liga uma câmara e tenta novamente.",
        .cameraOpenSettings: "Abrir definições de câmara",
        .faceIdRegistrationFailed: "Não foi possível guardar este rosto. Tenta novamente com boa iluminação.",
        .cameraStart: "Iniciar câmara",
        .cameraStop: "Parar câmara",
        .cameraDenied: cameraDeniedPT,
        .cameraError: "Não foi possível aceder à câmara.",
        .gestureNone: "Nenhum gesto detetado",
        .gestureThumbsUp: "Fixe 👍",
        .gestureOpenPalm: "Mão aberta ✋",
        .gestureClosedFist: "Punho fechado ✊",
        .gesturePeaceSign: "Sinal de paz ✌️",
        .gesturePointing: "A apontar ☝️",
        .gestureThumbsDown: "Não gostei 👎",
        .gestureThreeFingers: "Três dedos (W)",
        .gestureShaka: "Shaka / Letra Y (ASL) 🤙",
        .gestureILoveYou: "Amo-te (ASL) 🤟",
        .gestureLetterD: "Letra D (ASL)",
        .gestureLetterF: "OK / Letra F (ASL) 👌",
        .gestureLetterI: "Letra I (ASL)",
        .gestureLetterL: "Letra L (ASL)",
        .gestureLetterO: "Letra O (ASL)",
        .gestureRockOn: "Rock on 🤘",
        .gestureLetterB: "Letra B / Quatro (ASL)",
        .gestureLetterU: "Letra U (ASL)",
        .gestureFingersCrossed: "Dedos cruzados 🤞",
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
        .practiceStart: "Praticar gestos",
        .practiceStop: "Terminar treino",
        .practiceScore: "Pontos",
        .practiceSkip: "Outro gesto",
        .handLeft: "Mão esquerda",
        .handRight: "Mão direita",
        .footerPrivacy: "Privacidade em primeiro lugar: o vídeo nunca sai do dispositivo.",
        .footerDevelopedBy: "Desenvolvido por",
        .expressionNone: "Nenhuma expressão detetada",
        .expressionSmile: "A sorrir 😊",
        .expressionSad: "Triste 😢",
        .expressionSurprised: "Surpreso(a) 😲",
        .expressionAngry: "Zangado(a) 😠",
        .expressionBlink: "Olhos fechados 😌",
        .expressionLaugh: "A rir 😄",
        .expressionKiss: "Beijinho 😘",
        .expressionMouthOpen: "Boca aberta 😮",
        .expressionBrowsRaised: "Sobrancelhas levantadas 🤨",
        .expressionWink: "A piscar o olho 😉",
        .headNone: "Sem movimento detetado",
        .headNodYes: "A acenar que sim 👍",
        .headShakeNo: "A acenar que não 👎",
        .headTilt: "Cabeça inclinada",
        .headTurnLeft: "A olhar para a esquerda ⬅️",
        .headTurnRight: "A olhar para a direita ➡️",
        .headLookUp: "A olhar para cima ⬆️",
        .headLookDown: "A olhar para baixo ⬇️",
        .faceIdNamePlaceholder: "Nome da pessoa ou do gesto",
        .faceIdRegister: "Registar rosto",
        .faceIdNoFaceDetected: "Nenhum rosto detetado.",
        .faceIdSampleSaved: "Amostra guardada",
        .faceIdUnknown: "Rosto não reconhecido",
        .faceIdRemove: "Remover",
        .faceIdLowQuality: "Imagem pouco nítida. Olha de frente para a câmara, aproxima-te e tenta outra vez.",
        .languageLabel: "Idioma",
        .themeLabel: "Aspeto",
        .themeLight: "Claro",
        .themeDark: "Escuro",
        .themeSystem: "Sistema",
        .debugShow: "Mostrar números de diagnóstico",
        .debugHide: "Esconder números de diagnóstico",
        .faceIdPrivacyNote: "Identificação aproximada, guardada só neste dispositivo e nunca enviada para nenhum servidor.",
        .faceIdChecking: "A analisar…",
        .cameraDisconnected: "A câmara foi desligada. Liga-a e carrega em Iniciar câmara.",
        .customRecord: "Gravar gesto",
        .customGetReady: "Põe a mão em posição…",
        .customRecording: "A gravar, mantém o gesto…",
        .customSaved: "Gesto guardado. Experimenta fazê-lo!",
        .customNoHand: "Não consegui ver a mão. Mostra só uma e tenta outra vez.",
        .customSaveFailed: "Não foi possível guardar o gesto. Tenta novamente.",
        .customHint: "Escreve um nome para registar o teu rosto ou gravar um gesto inventado por ti.",
    ],
    .english: [
        .appTitle: "Face AI ID",
        .appTagline: "Real-time gesture recognition",
        .splashDevelopedBy: "Developed by David Arsénio Martins",
        .heroSubtitleUnified: "Point the camera at your hand and your face. Detects gestures, expressions, head movement and recognizes who you are, all at once, processed locally on-device.",
        .cameraCancel: "Cancel startup",
        .cameraStarting: "Starting camera…",
        .cameraReady: "Ready when you are. Press Start camera.",
        .cameraUnavailable: "No camera found. Connect a camera and try again.",
        .cameraOpenSettings: "Open camera settings",
        .faceIdRegistrationFailed: "Could not save this face. Try again with good lighting.",
        .cameraStart: "Start camera",
        .cameraStop: "Stop camera",
        .cameraDenied: cameraDeniedEN,
        .cameraError: "Could not access the camera.",
        .gestureNone: "No gesture detected",
        .gestureThumbsUp: "Thumbs up 👍",
        .gestureOpenPalm: "Open palm ✋",
        .gestureClosedFist: "Closed fist ✊",
        .gesturePeaceSign: "Peace sign ✌️",
        .gesturePointing: "Pointing ☝️",
        .gestureThumbsDown: "Thumbs down 👎",
        .gestureThreeFingers: "Three fingers (W)",
        .gestureShaka: "Shaka / Letter Y (ASL) 🤙",
        .gestureILoveYou: "I love you (ASL) 🤟",
        .gestureLetterD: "Letter D (ASL)",
        .gestureLetterF: "OK / Letter F (ASL) 👌",
        .gestureLetterI: "Letter I (ASL)",
        .gestureLetterL: "Letter L (ASL)",
        .gestureLetterO: "Letter O (ASL)",
        .gestureRockOn: "Rock on 🤘",
        .gestureLetterB: "Letter B / Four (ASL)",
        .gestureLetterU: "Letter U (ASL)",
        .gestureFingersCrossed: "Fingers crossed 🤞",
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
        .practiceStart: "Practise gestures",
        .practiceStop: "End practice",
        .practiceScore: "Score",
        .practiceSkip: "Another one",
        .handLeft: "Left hand",
        .handRight: "Right hand",
        .footerPrivacy: "Privacy first: video never leaves the device.",
        .footerDevelopedBy: "Developed by",
        .expressionNone: "No expression detected",
        .expressionSmile: "Smiling 😊",
        .expressionSad: "Sad 😢",
        .expressionSurprised: "Surprised 😲",
        .expressionAngry: "Angry 😠",
        .expressionBlink: "Eyes closed 😌",
        .expressionLaugh: "Laughing 😄",
        .expressionKiss: "Kiss 😘",
        .expressionMouthOpen: "Mouth open 😮",
        .expressionBrowsRaised: "Eyebrows raised 🤨",
        .expressionWink: "Winking 😉",
        .headNone: "No movement detected",
        .headNodYes: "Nodding yes 👍",
        .headShakeNo: "Shaking no 👎",
        .headTilt: "Head tilted",
        .headTurnLeft: "Looking left ⬅️",
        .headTurnRight: "Looking right ➡️",
        .headLookUp: "Looking up ⬆️",
        .headLookDown: "Looking down ⬇️",
        .faceIdNamePlaceholder: "Name of the person or gesture",
        .faceIdRegister: "Register face",
        .faceIdNoFaceDetected: "No face detected.",
        .faceIdSampleSaved: "Sample saved",
        .faceIdUnknown: "Face not recognized",
        .faceIdRemove: "Remove",
        .faceIdLowQuality: "Image not clear enough. Face the camera, move closer and try again.",
        .languageLabel: "Language",
        .themeLabel: "Appearance",
        .themeLight: "Light",
        .themeDark: "Dark",
        .themeSystem: "System",
        .debugShow: "Show diagnostic numbers",
        .debugHide: "Hide diagnostic numbers",
        .faceIdPrivacyNote: "Approximate identification, stored only on this device and never sent to any server.",
        .faceIdChecking: "Checking…",
        .cameraDisconnected: "The camera was disconnected. Reconnect it and press Start camera.",
        .customRecord: "Record gesture",
        .customGetReady: "Get your hand in position…",
        .customRecording: "Recording, hold the gesture…",
        .customSaved: "Gesture saved. Try it out!",
        .customNoHand: "Couldn't see your hand. Show just one and try again.",
        .customSaveFailed: "Could not save the gesture. Please try again.",
        .customHint: "Type a name to register your face or to record a gesture of your own.",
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
