import SwiftUI

/// Language, appearance and the rest: a sheet on both platforms, and the
/// Settings window on the Mac.
public struct SettingsView: View {
    @ObservedObject private var localization = LocalizationManager.shared
    @ObservedObject private var themeManager = ThemeManager.shared
    @ObservedObject private var debugMode = DebugModeStore.shared
    @ObservedObject private var collection = CollectionStore.shared
    private let onClose: (() -> Void)?

    /// Without `onClose` there's no close button: a window has its own.
    public init(onClose: (() -> Void)? = nil) {
        self.onClose = onClose
    }

    // AppKit segmented controls can invoke their binding setter during a
    // SwiftUI update. Publish observable changes on the next MainActor turn.
    private var language: Binding<AppLanguage> {
        Binding(get: { localization.language }, set: { language in
            Task { @MainActor in
                if localization.language != language { localization.language = language }
            }
        })
    }

    private var theme: Binding<AppTheme> {
        Binding(get: { themeManager.theme }, set: { theme in
            Task { @MainActor in
                if themeManager.theme != theme { themeManager.theme = theme }
            }
        })
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(localization.string(.settingsTitle)).font(.title2.weight(.semibold))
                Spacer()
                if let onClose {
                    IconButton(icon: "xmark", label: localization.string(.commonClose), action: onClose)
                        .keyboardShortcut(.cancelAction)
                }
            }
            .padding([.horizontal, .top], 20)

            Form {
                Section(localization.string(.languageLabel)) {
                    Picker(localization.string(.languageLabel), selection: language) {
                        ForEach(AppLanguage.allCases, id: \.self) { Text($0.displayName).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }
                Section(localization.string(.themeLabel)) {
                    Picker(localization.string(.themeLabel), selection: theme) {
                        Text(localization.string(.themeSystem)).tag(AppTheme.system)
                        Text(localization.string(.themeLight)).tag(AppTheme.light)
                        Text(localization.string(.themeDark)).tag(AppTheme.dark)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }
                Section {
                    Toggle(isOn: $debugMode.isEnabled) {
                        explained(.debugTitle, .debugHint)
                    }
                    HStack {
                        explained(.collectionTitle, .collectionResetHint)
                        Spacer()
                        Button(localization.string(.collectionReset)) { collection.reset() }
                            .disabled(collection.found.isEmpty)
                    }
                }
                Section {
                    Text(localization.string(.settingsPrivacy)).foregroundStyle(Palette.foregroundMuted)
                    Text(localization.string(.splashDevelopedBy)).foregroundStyle(Palette.foregroundMuted)
                    Link(localization.string(.settingsPolicy), destination: URL(string: "https://github.com/VidiPT89/iFaceAIID/blob/main/PRIVACY.md")!)
                    Link("ividi.dev", destination: URL(string: "https://ividi.dev/")!)
                    Link("GitHub", destination: URL(string: "https://github.com/VidiPT89/")!)
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
        }
        .tint(Palette.accentText)
        .foregroundStyle(Palette.foreground)
        .background(Palette.background)
        #if os(macOS)
        .frame(width: 440, height: 560)
        #endif
    }

    private func explained(_ title: LocalizedKey, _ hint: LocalizedKey) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(localization.string(title))
            Text(localization.string(hint)).font(.footnote).foregroundStyle(Palette.foregroundMuted)
        }
    }
}
