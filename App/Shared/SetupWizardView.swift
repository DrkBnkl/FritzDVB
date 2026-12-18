import SwiftUI
import FritzTVKit

/// Einrichtungsassistent: Willkommen, FRITZ!Box suchen, Grundeinstellungen, Bedienung, Abschluss.
/// Erscheint beim ersten Start und lässt sich in den Einstellungen erneut starten.
struct SetupWizardView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var settings: AppSettings

    @State private var wizard = SetupWizard()
    @State private var search: SearchState = .idle
    @FocusState private var focus: FocusTarget?

    private enum FocusTarget: Hashable {
        case back, next
    }

    private enum SearchState: Equatable {
        case idle
        case searching
        case found(host: String, channels: Int)
        case unreachable
        case noChannels
    }

    var body: some View {
        VStack(spacing: UI.s(36)) {
            stepStrip
            ScrollView {
                page
                    .frame(maxWidth: UI.s(1200))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, UI.s(12))
            }
            buttons
        }
        .padding(.horizontal, UI.s(80))
        .padding(.vertical, UI.s(48))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
        .preferredColorScheme(.dark)
        #if os(macOS)
        .frame(minWidth: 640, minHeight: 520)
        .interactiveDismissDisabled()
        #endif
        .onAppear { focus = .next }
        .onChange(of: wizard.step) { _, step in
            focus = .next
            if step == .connection, search == .idle { runSearch() }
        }
    }

    // MARK: Rahmen

    private var stepStrip: some View {
        HStack(spacing: UI.s(14)) {
            ForEach(SetupWizard.Step.allCases, id: \.self) { step in
                Capsule()
                    .fill(step.rawValue <= wizard.step.rawValue ? UI.progress : UI.track)
                    .frame(width: UI.s(step == wizard.step ? 96 : 48), height: max(UI.s(8), 4))
            }
        }
        .animation(.easeOut(duration: 0.2), value: wizard.step)
    }

    private var buttons: some View {
        HStack(spacing: UI.s(32)) {
            if !wizard.isFirst {
                Button("Zurück") { wizard.goBack() }
                    .focused($focus, equals: .back)
                    #if os(macOS)
                    .keyboardShortcut(.cancelAction)
                    #endif
            }
            Button(wizard.isLast ? "Fertig" : "Weiter") {
                if wizard.isLast {
                    model.finishSetupWizard()
                } else {
                    wizard.advance()
                }
            }
            .focused($focus, equals: .next)
            #if os(macOS)
            .keyboardShortcut(.defaultAction)
            #endif
        }
        .font(UI.font(30, .semibold))
    }

    @ViewBuilder private var page: some View {
        switch wizard.step {
        case .welcome: welcomePage
        case .connection: connectionPage
        case .options: optionsPage
        case .controls: controlsPage
        case .done: donePage
        }
    }

    private func header(icon: String, title: String, text: String) -> some View {
        VStack(spacing: UI.s(20)) {
            Image(systemName: icon)
                .font(.system(size: UI.s(110), weight: .light))
                .foregroundStyle(UI.text)
            Text(title)
                .font(UI.font(52, .bold))
                .foregroundStyle(UI.text)
            Text(text)
                .font(UI.font(28))
                .foregroundStyle(UI.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: UI.s(18)) { content() }
            .padding(UI.s(28))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: UI.panelRadius))
    }

    // MARK: Seiten

    private var welcomePage: some View {
        header(icon: "tv",
               title: "Willkommen bei FritzTV",
               text: "FritzTV zeigt das Fernsehprogramm des DVB-C-Tuners der FRITZ!Box Cable. "
                   + "Der Assistent sucht die FRITZ!Box im Netzwerk, fragt die wichtigsten Einstellungen ab "
                   + "und erklärt die Bedienung.")
    }

    private var connectionPage: some View {
        VStack(spacing: UI.s(32)) {
            header(icon: "wifi.router",
                   title: "FRITZ!Box suchen",
                   text: "Die FRITZ!Box muss eingeschaltet und im selben Netzwerk erreichbar sein. "
                       + "Ohne eigene Adresse sucht die App unter „fritz.box“ und der Standard-Adresse.")
            card {
                searchStatus
                TextField("Adresse für manuelle Einrichtung (leer = automatisch)", text: $settings.host)
                    .font(UI.font(26))
                    #if os(macOS)
                    .textFieldStyle(.roundedBorder)
                    #endif
                Button("Erneut suchen") { runSearch() }
                    .font(UI.font(26, .semibold))
                    .disabled(search == .searching)
            }
        }
    }

    @ViewBuilder private var searchStatus: some View {
        switch search {
        case .idle, .searching:
            HStack(spacing: UI.s(16)) {
                ProgressView()
                Text("Suche läuft …")
            }
            .font(UI.font(28))
            .foregroundStyle(UI.text)
        case .found(let host, let channels):
            statusLine(icon: "checkmark.circle.fill", color: .green,
                       title: "FRITZ!Box gefunden: \(host)", detail: "\(channels) Sender in der Senderliste")
        case .unreachable:
            statusLine(icon: "exclamationmark.triangle.fill", color: .orange,
                       title: "Keine FRITZ!Box gefunden",
                       detail: "Netzwerkverbindung prüfen oder die Adresse der FRITZ!Box eintragen. "
                           + "Der Assistent lässt sich auch ohne Verbindung fortsetzen.")
        case .noChannels:
            statusLine(icon: "exclamationmark.triangle.fill", color: .orange,
                       title: "FRITZ!Box gefunden, aber ohne Sender",
                       detail: "In der Oberfläche der FRITZ!Box unter „DVB-C“ das Live-TV einschalten "
                           + "und den Sendersuchlauf starten.")
        }
    }

    private func statusLine(icon: String, color: Color, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: UI.s(16)) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .font(UI.font(34))
            VStack(alignment: .leading, spacing: UI.s(6)) {
                Text(title)
                    .font(UI.font(30, .semibold))
                    .foregroundStyle(UI.text)
                Text(detail)
                    .font(UI.font(24))
                    .foregroundStyle(UI.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var optionsPage: some View {
        VStack(spacing: UI.s(32)) {
            header(icon: "slider.horizontal.3",
                   title: "Grundeinstellungen",
                   text: "Alle Werte lassen sich später in den Einstellungen ändern.")
            card {
                Toggle("HD-Sender bevorzugen", isOn: $settings.preferHD)
                    .font(UI.font(28, .semibold))
                Text("Gibt es einen Sender in HD und SD, läuft die HD-Fassung.")
                    .font(UI.font(24))
                    .foregroundStyle(UI.secondary)
            }
            card {
                Toggle("Timeshift", isOn: $settings.timeshift)
                    .font(UI.font(28, .semibold))
                Text("Anhalten und Zurückspulen im laufenden Programm. Die App puffert dafür das Bild des laufenden Senders.")
                    .font(UI.font(24))
                    .foregroundStyle(UI.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var controlRows: [(String, String)] {
        #if os(tvOS)
        [("Links / Rechts", "Voriger / nächster Sender"),
         ("Hoch", "Senderliste"),
         ("Runter", "Programmübersicht"),
         ("Klick", "Sendungsinfo mit Tonspur, Untertiteln und Spulen"),
         ("Play/Pause", "Anhalten und fortsetzen (Timeshift)"),
         ("Zurück", "Senderliste")]
        #else
        [("← / →", "Voriger / nächster Sender"),
         ("↑", "Senderliste"),
         ("↓", "Programmübersicht"),
         ("Return", "Sendungsinfo mit Tonspur, Untertiteln und Spulen"),
         ("Leertaste", "Anhalten und fortsetzen (Timeshift)"),
         ("Esc", "Senderliste")]
        #endif
    }

    private var controlsPage: some View {
        VStack(spacing: UI.s(32)) {
            header(icon: "appletvremote.gen4",
                   title: "Bedienung",
                   text: "Im laufenden Bild sind die Tasten so belegt:")
            card {
                ForEach(controlRows, id: \.0) { row in
                    HStack(alignment: .firstTextBaseline, spacing: UI.s(24)) {
                        Text(row.0)
                            .font(UI.font(28, .semibold))
                            .foregroundStyle(UI.text)
                            .frame(width: UI.s(280), alignment: .leading)
                        Text(row.1)
                            .font(UI.font(28))
                            .foregroundStyle(UI.secondary)
                    }
                }
            }
        }
    }

    private var donePage: some View {
        header(icon: "checkmark.circle",
               title: "Einrichtung abgeschlossen",
               text: "Die Programmdaten werden im Hintergrund geladen und stehen nach kurzer Zeit bereit. "
                   + "Der Assistent lässt sich in den Einstellungen erneut starten.")
    }

    // MARK: Suche

    private func runSearch() {
        search = .searching
        let host = settings.host
        Task {
            do {
                let result = try await FritzBoxClient(customHost: host).loadCatalog()
                search = .found(host: result.host, channels: result.catalog.groups.count)
            } catch FritzBoxClient.ClientError.noChannels {
                search = .noChannels
            } catch {
                search = .unreachable
            }
        }
    }
}
