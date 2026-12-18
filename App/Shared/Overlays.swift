import SwiftUI
import FritzTVKit

// MARK: Bausteine

/// Listenzeilen ohne Druck-Darstellung: Auf dem Apple TV zeigten beim Klick (der über
/// `AppModel.handle` läuft) alle Zeilen kurz den gedrückten, weißen Zustand.
struct ListRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
    }
}

extension View {
    /// Fokus wie im System (Apple-Richtlinien): das gewählte Element hebt sich leicht an –
    /// etwas größer, kurz animiert. Auf dem Mac ohne Vergrößerung: In breiten
    /// Fenstern wanderten Nummer und Plaketten der gewählten Zeile sonst aus der Flucht.
    func focusLift(_ focused: Bool, scale: CGFloat = 1.03) -> some View {
        #if os(macOS)
        let scale: CGFloat = 1
        #endif
        return self
            .scaleEffect(focused ? scale : 1)
            .zIndex(focused ? 1 : 0)
            .animation(.easeOut(duration: 0.15), value: focused)
    }
}

struct Badge: View {
    let text: String

    var body: some View {
        Text(text)
            .font(UI.font(22, .bold))
            .foregroundStyle(UI.text)
            .padding(.horizontal, UI.s(14))
            .padding(.vertical, UI.s(4))
            .overlay(RoundedRectangle(cornerRadius: UI.s(8)).stroke(UI.text, lineWidth: UI.s(2)))
    }
}

/// Grund aller Tafeln über dem Bild: flaches Schwarz mit 73 % Deckkraft, kleine Eckenrundung,
/// ohne Unschärfe, Rand und Schatten. `selected` legt die helle Auswahlfläche darüber.
struct PanelBackground: View {
    var cornerRadius: CGFloat = UI.panelRadius
    var selected = false

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(UI.panelFill)
            .overlay {
                if selected {
                    RoundedRectangle(cornerRadius: cornerRadius).fill(UI.selectedFill)
                }
            }
    }
}

/// Fortschrittsbalken: hellgrau auf blaugrauer Spur.
struct ProgressLine: View {
    let value: Double
    var height: CGFloat = UI.s(8)

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(UI.track)
                Capsule().fill(UI.progress)
                    .frame(width: max(geo.size.width * min(max(value, 0), 1), height))
            }
        }
        .frame(height: height)
    }
}

/// Runder Symbolknopf; die Auswahl ist eine helle Fläche.
struct RoundButton: View {
    let icon: String
    let selected: Bool
    var size: CGFloat = UI.s(84)

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: size * 0.40, weight: .semibold))
            .foregroundStyle(UI.text)
            .frame(width: size, height: size)
            .background(selected ? UI.selectedFill : UI.buttonFill, in: Circle())
            .scaleEffect(selected ? 1.1 : 1)
            .animation(.easeOut(duration: 0.15), value: selected)
    }
}

/// Uhrzeit oben rechts, solange die Infoleiste zu sehen ist.
struct ClockChip: View {
    var body: some View {
        TimelineView(.periodic(from: .now, by: 15)) { context in
            Text(UI.timeFormatter.string(from: context.date))
                .font(UI.font(48, .medium).monospacedDigit())
                .foregroundStyle(UI.text)
                .padding(.horizontal, UI.s(18))
                .padding(.vertical, UI.s(6))
                .background(Color.black.opacity(0.67), in: RoundedRectangle(cornerRadius: UI.s(10)))
        }
    }
}

private struct BottomPanel<Content: View>: View {
    @Environment(\.windowSize) private var windowSize
    @ViewBuilder let content: Content

    private var isCompact: Bool {
        #if os(macOS)
        return windowSize.height < 450
        #else
        return false
        #endif
    }

    private var outerPadding: CGFloat {
        #if os(macOS)
        return isCompact ? 10 : 16
        #else
        return 0
        #endif
    }

    var body: some View {
        VStack {
            Spacer()
            content
                .padding(.horizontal, isCompact ? 14 : UI.s(28))
                .padding(.vertical, isCompact ? 10 : UI.s(22))
                .frame(maxWidth: .infinity, alignment: .leading)
                .background { PanelBackground() }
                .padding(.horizontal, outerPadding)
                .padding(.bottom, outerPadding)
        }
        // Apple TV: Die Tafel schließt mit dem sicheren Bereich ab (80 pt seitlich, 60 pt unten),
        // damit ein Fernseher mit Überscan nichts abschneidet.
    }
}

/// Tafel am oberen Rand (Sendungsinfo).
private struct TopPanel<Content: View>: View {
    var onTapOutside: (() -> Void)? = nil
    /// Kleines Mac-Fenster: knappere Ränder.
    var compact = false
    @ViewBuilder let content: Content

    private var outerPadding: CGFloat {
        #if os(macOS)
        return compact ? 10 : 16
        #else
        return 0
        #endif
    }

    var body: some View {
        VStack {
            content
                .padding(.horizontal, compact ? 14 : UI.s(36))
                .padding(.vertical, compact ? 10 : UI.s(28))
                .frame(maxWidth: .infinity, alignment: .leading)
                .background { PanelBackground() }
                .padding(.horizontal, outerPadding)
                .padding(.top, outerPadding)
            Spacer()
                #if os(macOS)
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
                .onTapGesture { onTapOutside?() }
                #endif
        }
    }
}

struct StatusCard: View {
    let title: String
    let message: String?
    let hint: String?
    let busy: Bool

    var body: some View {
        VStack(spacing: UI.s(20)) {
            if busy { ProgressView() }
            Text(title).font(UI.font(40, .bold))
            if let message {
                Text(message).font(UI.font(28)).foregroundStyle(UI.secondary).multilineTextAlignment(.center)
            }
            if let hint {
                Text(hint).font(UI.font(24)).foregroundStyle(UI.secondary).multilineTextAlignment(.center)
            }
        }
        .foregroundStyle(UI.text)
        .padding(UI.s(56))
        .frame(maxWidth: UI.s(1000))
        .background { PanelBackground() }
    }
}

// MARK: Infoleiste nach dem Umschalten

/// Kopfzeile von Infoleiste und Timeshift-Leiste: Sendernummer, Logo, laufende und nächste
/// Sendung; rechts eine frei belegte Angabe (Sendezeit bzw. Abstand zum Live-Bild).
private struct BannerHeader: View {
    @ObservedObject var model: AppModel
    @ObservedObject var player: PlayerController
    let trailing: String
    var compact = false

    var body: some View {
        let entry = model.currentEntry
        let name = entry?.group.displayName ?? ""
        HStack(alignment: .center, spacing: compact ? 12 : UI.s(28)) {
            Text("\(entry?.number ?? 0)")
                .font(UI.font(compact ? 30 : 44, .semibold).monospacedDigit())
            ChannelLogoView(channelName: name, height: compact ? 36 : UI.s(96), maxWidth: compact ? 80 : UI.s(200))
            VStack(alignment: .leading, spacing: compact ? 2 : UI.s(4)) {
                Text(player.displayedProgram?.title ?? player.nowPlaying ?? "Keine Programminformation")
                    .font(UI.font(compact ? 26 : 40, .semibold))
                    .lineLimit(1)
                Group {
                    if let next = player.displayedNextProgram {
                        Text("\(UI.timeFormatter.string(from: next.startDate)) \(next.title)")
                    } else {
                        Text(" ")
                    }
                }
                .font(UI.font(compact ? 20 : 30))
                .foregroundStyle(UI.secondary)
                .lineLimit(1)
            }
            Spacer(minLength: compact ? 8 : UI.s(24))
            VStack(alignment: .trailing, spacing: compact ? 2 : UI.s(4)) {
                Text(trailing)
                    .font(UI.font(compact ? 22 : 34, .medium).monospacedDigit())
                    .lineLimit(1)
                Text(name)
                    .font(UI.font(compact ? 18 : 24))
                    .foregroundStyle(UI.secondary)
                    .lineLimit(1)
            }
        }
    }
}

struct InfoBanner: View {
    @ObservedObject var model: AppModel
    @ObservedObject var player: PlayerController
    /// Uhr oben rechts; aus, solange dort die Sendungsinfo steht.
    var showClock = true
    @Environment(\.windowSize) private var windowSize

    private var isCompact: Bool {
        #if os(macOS)
        return windowSize.width < 760
        #else
        return false
        #endif
    }

    var body: some View {
        if model.currentEntry != nil {
            let current = player.displayedProgram
            BottomPanel {
                VStack(alignment: .leading, spacing: isCompact ? 8 : UI.s(14)) {
                    BannerHeader(model: model, player: player,
                                 trailing: current.map { "\(Self.formatTime($0.startDate)) – \(Self.formatTime($0.endDate))" } ?? "",
                                 compact: isCompact)
                    if let current {
                        TimelineView(.periodic(from: .now, by: 10)) { context in
                            let date = context.date.addingTimeInterval(-player.currentBehind)
                            HStack(spacing: isCompact ? 8 : UI.s(18)) {
                                Text(Self.formatSpan(date.timeIntervalSince(current.startDate)))
                                ProgressLine(value: current.progress(at: date), height: isCompact ? 4 : UI.s(8))
                                Text("-" + Self.formatSpan(current.endDate.timeIntervalSince(date)))
                            }
                            .font(UI.font(isCompact ? 18 : 26).monospacedDigit())
                        }
                    }
                    let details = Self.streamDetails(player)
                    if !details.isEmpty {
                        Text(details)
                            .font(UI.font(isCompact ? 16 : 23))
                            .foregroundStyle(UI.secondary)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }
                .foregroundStyle(UI.text)
                #if os(macOS)
                .contentShape(Rectangle())
                .onTapGesture { model.openInfoPanel() }
                .help("Klicken für ausführliche Sendungsinfo")
                #endif
            }
            .overlay(alignment: .topTrailing) {
                if showClock && !isCompact { ClockChip() }
            }
        }
    }

    /// Empfangsdaten in einer Zeile: Auflösung, Datenrate, Tonspur.
    static func streamDetails(_ player: PlayerController) -> String {
        var parts: [String] = []
        if !player.stats.resolutionLabel.isEmpty { parts.append(player.stats.resolutionLabel) }
        if !player.stats.bitrateLabel.isEmpty { parts.append(player.stats.bitrateLabel) }
        let audio = player.audioTrackName
        if !audio.isEmpty { parts.append("Ton: \(audio)") }
        return parts.joined(separator: " · ")
    }

    static func formatTime(_ date: Date) -> String {
        UI.timeFormatter.string(from: date)
    }

    /// Dauer als „hh:mm“ (gespielte Zeit und Restzeit einer Sendung).
    static func formatSpan(_ seconds: TimeInterval) -> String {
        let minutes = max(Int(seconds / 60), 0)
        return String(format: "%02d:%02d", minutes / 60, minutes % 60)
    }
}

// MARK: Timeshift

struct TimeshiftBar: View {
    @ObservedObject var model: AppModel
    @ObservedObject var player: PlayerController
    /// Uhr oben rechts; aus, solange dort die Sendungsinfo steht.
    var showClock = true

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            let behind = player.currentBehind
            BottomPanel {
                VStack(alignment: .leading, spacing: UI.s(14)) {
                    BannerHeader(model: model, player: player,
                                 trailing: player.pausedSince != nil ? "Angehalten · -\(Self.format(behind))"
                                                                    : "-\(Self.format(behind))")
                    let maxSeconds = Double(max(model.settings.timeshiftMinutes, 1) * 60)
                    HStack(spacing: UI.s(18)) {
                        Text("-\(model.settings.timeshiftMinutes) min")
                        GeometryReader { geo in
                            let share = min(max(behind / maxSeconds, 0), 1)
                            ZStack(alignment: .leading) {
                                Capsule().fill(UI.track)
                                Capsule().fill(UI.progress)
                                    .frame(width: max(geo.size.width * (1 - share), UI.s(8)))
                            }
                            #if os(macOS)
                            .contentShape(Rectangle())
                            .onTapGesture { location in
                                let ratio = min(max(location.x / max(geo.size.width, 1), 0), 1)
                                player.seekToBehind(seconds: (1.0 - ratio) * maxSeconds)
                                model.showBanner()
                            }
                            .help("Klicken zum Springen im Puffer")
                            #endif
                        }
                        .frame(height: UI.s(8))
                        Text("Live")
                    }
                    .font(UI.font(26).monospacedDigit())

                    Text("\(UI.playPause): weiter/anhalten · \(UI.leftRight): spulen (10 s, 30 s, 1 m, 3 m, 5 m) · rechts bis zum Ende: Live")
                        .font(UI.font(23))
                        .foregroundStyle(UI.secondary)
                        .lineLimit(1)
                }
                .foregroundStyle(UI.text)
            }
            .overlay(alignment: .topTrailing) {
                if showClock { ClockChip() }
            }
        }
    }

    static func format(_ seconds: TimeInterval) -> String {
        let total = Int(seconds.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

// MARK: Sendungsinfo (Klick in die Mitte)

struct InfoPanel: View {
    @ObservedObject var model: AppModel
    @ObservedObject var player: PlayerController
    let selection: Int
    @Environment(\.windowSize) private var windowSize

    /// Kleines Mac-Fenster: Die volle Tafel füllte bei 640 × 360 fast das ganze Bild, Schalter und
    /// Zeilen wurden abgeschnitten oder umbrochen. Kompakt: Symbolschalter, eine Zeile je Angabe.
    private var isCompact: Bool {
        #if os(macOS)
        return windowSize.width < 900 || windowSize.height < 500
        #else
        return false
        #endif
    }

    var body: some View {
        if isCompact {
            compactBody
        } else {
            fullBody
        }
    }

    private var channelLine: String {
        "\(model.currentEntry?.number ?? 0) \(model.currentEntry?.group.displayName ?? "")"
    }

    private var compactBody: some View {
        TopPanel(onTapOutside: { model.overlay = .none }, compact: true) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    buttonRow(model.availableInfoPills, startIndex: 0, size: 28, spacing: 8)
                    if model.availableInfoPills.indices.contains(selection) {
                        Text(title(for: model.availableInfoPills[selection]))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(UI.secondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 8)
                    closeButton(size: 28)
                }

                HStack(spacing: 8) {
                    ChannelLogoView(channelName: model.currentEntry?.group.displayName ?? "", height: 16, maxWidth: 50)
                    Text("\(player.isTimeshifted ? "Zeitversetzt" : "Jetzt") · \(channelLine)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(UI.secondary)
                        .lineLimit(1)
                }

                if let current = player.displayedProgram {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("\(Self.formatTime(current.startDate)) – \(Self.formatTime(current.endDate))")
                            .font(.system(size: 13, weight: .bold))
                        Text(current.title)
                            .font(.system(size: 17, weight: .bold))
                            .lineLimit(1)
                    }
                    programProgress(current, height: 3)
                    if let subtitle = current.subtitle ?? current.description {
                        Text(subtitle)
                            .font(.system(size: 12))
                            .foregroundStyle(UI.secondary)
                            .lineLimit(1)
                    }
                } else {
                    Text(player.nowPlaying ?? "Keine Programminformation")
                        .font(.system(size: 17, weight: .bold))
                        .lineLimit(1)
                }

                if let next = player.displayedNextProgram {
                    (Text("Danach \(Self.formatTime(next.startDate))  ").foregroundStyle(UI.secondary)
                        + Text(next.title).foregroundStyle(UI.text))
                        .font(.system(size: 12, weight: .semibold))
                        .lineLimit(1)
                }

                statsRow(full: false)
                    .font(.system(size: 11, weight: .medium))
            }
            .foregroundStyle(UI.text)
        }
    }

    private func programProgress(_ program: EPGProgram, height: CGFloat) -> some View {
        TimelineView(.periodic(from: .now, by: 10)) { context in
            ProgressLine(value: program.progress(at: context.date.addingTimeInterval(-player.currentBehind)),
                         height: height)
        }
    }

    /// Eine Reihe runder Knöpfe; `startIndex` ist der fortlaufende Index des ersten Knopfs.
    /// In einer Dreierreihe ist der mittlere Knopf größer.
    private func buttonRow(_ pills: [AppModel.InfoPill], startIndex: Int, size: CGFloat, spacing: CGFloat,
                           emphasizeCenter: Bool = false) -> some View {
        HStack(spacing: spacing) {
            ForEach(0..<pills.count, id: \.self) { column in
                let index = startIndex + column
                RoundButton(icon: icon(for: pills[column]), selected: selection == index,
                            size: emphasizeCenter && pills.count == 3 && column == 1 ? size * 1.22 : size)
                    #if os(macOS)
                    .contentShape(Circle())
                    .onHover { hovering in
                        if hovering { model.overlay = .info(selection: index) }
                    }
                    .onTapGesture { model.executeInfoPill(at: index) }
                    .help(title(for: pills[column]))
                    #endif
            }
        }
    }

    @ViewBuilder private func closeButton(size: CGFloat) -> some View {
        #if os(macOS)
        Button(action: { model.overlay = .none }) {
            Image(systemName: "xmark")
                .font(.system(size: size * 0.4, weight: .bold))
                .foregroundStyle(UI.text)
                .frame(width: size, height: size)
                .background(UI.buttonFill, in: Circle())
        }
        .buttonStyle(.plain)
        .focusable(false)
        .help("Schließen")
        #endif
    }

    private func icon(for pill: AppModel.InfoPill) -> String {
        switch pill {
        case .audio: return "speaker.wave.2"
        case .subtitle: return "captions.bubble"
        case .settings: return "gearshape"
        case .rewind: return "gobackward"
        case .playPause: return player.pausedSince != nil ? "play.fill" : "pause.fill"
        case .forward: return "goforward"
        case .restartHLS: return "backward.end"
        case .searchMediathek: return "magnifyingglass"
        case .epgOverview: return "calendar.day.timeline.left"
        }
    }

    private func title(for pill: AppModel.InfoPill) -> String {
        switch pill {
        case .audio: return "Ton: \(player.audioTrackName)"
        case .subtitle: return "Untertitel: \(player.subtitleName)"
        case .settings: return "Einstellungen"
        case .rewind: return "Zurückspulen"
        case .playPause: return player.pausedSince != nil ? "Weiter" : "Anhalten"
        case .forward: return "Vorspulen"
        case .restartHLS: return "Von Anfang an"
        case .searchMediathek: return "In Mediathek suchen"
        case .epgOverview: return "Programmübersicht"
        }
    }

    /// Knopfreihen in der Mitte der Tafel; darunter die Beschriftung des gewählten Knopfs.
    private var buttonGrid: some View {
        let rows = model.infoPillRows
        let grid = GridNavigation(rowLengths: rows.map(\.count))
        let pills = rows.flatMap { $0 }
        return VStack(spacing: UI.s(16)) {
            ForEach(0..<rows.count, id: \.self) { row in
                buttonRow(rows[row], startIndex: grid.startIndex(ofRow: row), size: UI.s(84),
                          spacing: UI.s(18), emphasizeCenter: true)
            }
            Text(pills.indices.contains(selection) ? title(for: pills[selection]) : " ")
                .font(UI.font(24, .medium))
                .foregroundStyle(UI.secondary)
                .lineLimit(1)
                .frame(width: UI.s(360))
        }
    }

    private var nowColumn: some View {
        VStack(alignment: .leading, spacing: UI.s(10)) {
            HStack(spacing: UI.s(12)) {
                ChannelLogoView(channelName: model.currentEntry?.group.displayName ?? "", height: UI.s(28), maxWidth: UI.s(90))
                Text(player.isTimeshifted ? "Zeitversetzt · \(channelLine)" : "Jetzt · \(channelLine)")
                    .font(UI.font(24, .semibold))
                    .foregroundStyle(UI.secondary)
                    .lineLimit(1)
            }
            if let current = player.displayedProgram {
                Text("\(Self.formatTime(current.startDate)) – \(Self.formatTime(current.endDate))")
                    .font(UI.font(26, .medium).monospacedDigit())
                Text(current.title)
                    .font(UI.font(36, .bold))
                    .lineLimit(2)
                programProgress(current, height: UI.s(6))
                if let subtitle = current.subtitle {
                    Text(subtitle)
                        .font(UI.font(24, .medium))
                        .lineLimit(1)
                }
                if let desc = current.description {
                    Text(desc)
                        .font(UI.font(23))
                        .foregroundStyle(UI.secondary)
                        .lineLimit(4)
                }
            } else {
                Text(player.nowPlaying ?? "Keine Programminformation")
                    .font(UI.font(36, .bold))
                    .lineLimit(2)
                Text("Ausführliche Programmdaten werden aus dem laufenden Stream geladen.")
                    .font(UI.font(23))
                    .foregroundStyle(UI.secondary)
            }
        }
    }

    @ViewBuilder private var nextColumn: some View {
        if let next = player.displayedNextProgram {
            VStack(alignment: .leading, spacing: UI.s(10)) {
                Text("Danach")
                    .font(UI.font(24, .semibold))
                    .foregroundStyle(UI.secondary)
                Text("\(Self.formatTime(next.startDate)) – \(Self.formatTime(next.endDate))")
                    .font(UI.font(26, .medium).monospacedDigit())
                Text(next.title)
                    .font(UI.font(36, .bold))
                    .lineLimit(2)
                if let sub = next.subtitle ?? next.description {
                    Text(sub)
                        .font(UI.font(23))
                        .foregroundStyle(UI.secondary)
                        .lineLimit(5)
                }
            }
        } else {
            Color.clear.frame(height: 1)
        }
    }

    /// Empfangsdaten (VLC-Statistiken, in der vollen Tafel zusätzlich Tunerwerte).
    private func statsRow(full: Bool) -> some View {
        HStack(spacing: full ? UI.s(20) : 12) {
            if !player.stats.resolutionLabel.isEmpty {
                Label(player.stats.resolutionLabel, systemImage: "tv")
            }
            if !player.stats.bitrateLabel.isEmpty {
                Label(player.stats.bitrateLabel, systemImage: "speedometer")
            }
            Label(player.stats.lossLabel,
                  systemImage: player.stats.lostPictures > 0 ? "exclamationmark.triangle" : "checkmark.shield")
                .foregroundStyle(player.stats.lostPictures > 0 ? Color.orange : UI.secondary)
            if full, let signal = player.stats.signalLabel {
                Label(signal, systemImage: "antenna.radiowaves.left.and.right")
            }
            if full, let tuner = player.stats.tunerLabel {
                Label(tuner, systemImage: "cpu")
            }
        }
        .foregroundStyle(UI.secondary)
        .lineLimit(1)
    }

    /// Volle Tafel: links die laufende, rechts die nächste Sendung, dazwischen die Knopfreihen.
    private var fullBody: some View {
        TopPanel(onTapOutside: { model.overlay = .none }) {
            VStack(alignment: .leading, spacing: UI.s(20)) {
                HStack(alignment: .top, spacing: UI.s(36)) {
                    nowColumn
                        .frame(maxWidth: .infinity, alignment: .topLeading)
                    buttonGrid
                    nextColumn
                        .frame(maxWidth: .infinity, alignment: .topLeading)
                }
                HStack(spacing: UI.s(20)) {
                    statsRow(full: true)
                        .font(UI.font(23, .medium))
                    Spacer(minLength: UI.s(16))
                    Text("\(UI.leftRight), \(UI.upDown): auswählen · \(UI.select): ausführen · \(UI.back): schließen")
                        .font(UI.font(23))
                        .foregroundStyle(UI.secondary)
                        .lineLimit(1)
                    closeButton(size: UI.s(56))
                }
            }
            .foregroundStyle(UI.text)
        }
    }

    static func formatTime(_ date: Date) -> String {
        UI.timeFormatter.string(from: date)
    }
}

// MARK: Senderliste (Zurück-Taste)

struct ChannelListOverlay: View {
    @ObservedObject var model: AppModel
    @ObservedObject var player: PlayerController
    let selectedID: String
    @Environment(\.windowSize) private var windowSize

    @State private var scrollOffset: CGFloat = 0
    @State private var viewportHeight: CGFloat = 0
    @State private var hoveredEntry: LineupEntry?

    private var isCompact: Bool {
        #if os(macOS)
        return windowSize.width < 760
        #else
        return false
        #endif
    }

    private let specialRowHeight: CGFloat = UI.s(58)
    private let channelRowHeight: CGFloat = UI.s(74)
    private let settingsRowHeight: CGFloat = UI.s(68)
    private let itemSpacing: CGFloat = UI.s(6)
    /// Trennzeile mit Abschnittsname über „Zuletzt gesehen“ und „Alle Sender“.
    private let sectionHeaderHeight: CGFloat = UI.s(52)

    private func itemMidY(for targetID: String) -> CGFloat {
        var y: CGFloat = UI.s(8) // oberes padding

        if targetID == "epgOverview" {
            return y + specialRowHeight / 2
        }
        y += specialRowHeight + itemSpacing

        if !model.recentEntries.isEmpty {
            y += sectionHeaderHeight + itemSpacing
            for entry in model.recentEntries {
                let id = "recent-\(entry.number)"
                if id == targetID {
                    return y + channelRowHeight / 2
                }
                y += channelRowHeight + itemSpacing
            }
            y += sectionHeaderHeight + itemSpacing
        }

        for entry in model.lineup?.entries ?? [] {
            let id = "channel-\(entry.number)"
            if id == targetID {
                return y + channelRowHeight / 2
            }
            y += channelRowHeight + itemSpacing
        }

        if targetID == "settings" {
            return y + settingsRowHeight / 2
        }

        return y
    }

    private var totalEstimatedContentHeight: CGFloat {
        var h: CGFloat = UI.s(16)
        h += specialRowHeight + itemSpacing
        if !model.recentEntries.isEmpty {
            h += CGFloat(model.recentEntries.count) * (channelRowHeight + itemSpacing)
            h += 2 * (sectionHeaderHeight + itemSpacing)
        }
        let channelCount = CGFloat(model.lineup?.entries.count ?? 0)
        h += channelCount * (channelRowHeight + itemSpacing)
        h += settingsRowHeight
        return h
    }

    private var selectedChannelEntry: LineupEntry? {
        if let hoveredEntry {
            return hoveredEntry
        }
        if selectedID.hasPrefix("recent-"), let num = Int(selectedID.dropFirst("recent-".count)) {
            return model.recentEntries.first { $0.number == num } ?? model.lineup?.entry(number: num)
        }
        if selectedID.hasPrefix("channel-"), let num = Int(selectedID.dropFirst("channel-".count)) {
            return model.lineup?.entry(number: num)
        }
        return model.currentEntry
    }

    var body: some View {
        VStack(alignment: .leading, spacing: UI.s(12)) {
          sectionChips
          HStack(alignment: .top, spacing: isCompact ? 0 : UI.s(24)) {
            VStack(alignment: .leading, spacing: UI.s(12)) {
                GeometryReader { listGeo in
                    ZStack(alignment: .topLeading) {
                        VStack(alignment: .leading, spacing: itemSpacing) {
                            specialRow("Programmübersicht", icon: "calendar.day.timeline.left", selected: selectedID == "epgOverview") {
                                model.openEPGOverview()
                            }
                            .frame(height: specialRowHeight)
                            .id("epgOverview")

                            if !model.recentEntries.isEmpty {
                                sectionHeader("Zuletzt gesehen", icon: "clock.arrow.circlepath")
                                ForEach(model.recentEntries) { entry in
                                    row(entry, isRecentSection: true, selected: selectedID == "recent-\(entry.number)")
                                        .frame(height: channelRowHeight)
                                        .id("recent-\(entry.number)")
                                }
                                sectionHeader("Alle Sender", icon: "list.bullet")
                            }

                            ForEach(model.lineup?.entries ?? []) { entry in
                                row(entry, isRecentSection: false, selected: selectedID == "channel-\(entry.number)")
                                    .frame(height: channelRowHeight)
                                    .id("channel-\(entry.number)")
                            }

                            settingsRow(selected: selectedID == "settings")
                                .frame(height: settingsRowHeight)
                                .id("settings")
                        }
                        // Platz für die leicht vergrößerte Auswahl (sonst rechts abgeschnitten).
                        .padding(.horizontal, UI.s(20))
                        .padding(.vertical, UI.s(8))
                        .offset(y: scrollOffset)
                    }
                    .frame(width: listGeo.size.width, height: listGeo.size.height, alignment: .topLeading)
                    .clipped()
                    .background { PanelBackground() }
                    .onAppear {
                        viewportHeight = listGeo.size.height
                        updateScroll(animated: false, viewportHeight: listGeo.size.height)
                    }
                    .onChange(of: listGeo.size.height) { _, newHeight in
                        viewportHeight = newHeight
                        updateScroll(animated: false, viewportHeight: newHeight)
                    }
                }
                .onChange(of: selectedID) { _, _ in
                    updateScroll(animated: true, viewportHeight: viewportHeight)
                }

            }
            .frame(width: isCompact ? nil : UI.s(760))
            .frame(maxHeight: .infinity)
            .foregroundStyle(UI.text)

            if !isCompact {
                // Rechte Seite: EPG-Detailansicht für den fokussierten Sender
                VStack(alignment: .leading, spacing: UI.s(12)) {
                    if let entry = selectedChannelEntry {
                        epgDetailPane(for: entry)
                            .padding(UI.s(32))
                            .frame(maxWidth: .infinity, alignment: .topLeading)
                            .background { PanelBackground() }
                    }
                    Spacer(minLength: 0)
                    chip("\(UI.select): umschalten · \(UI.back): schließen", active: false)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
          }
        }
        .padding(.horizontal, isCompact ? 10 : UI.edgeH)
        .padding(.top, isCompact ? compactTopPadding : UI.edgeV)
        .padding(.bottom, isCompact ? 10 : UI.edgeV)
        .background {
            // Kein Abdunkeln des Bilds; ein Klick neben die Tafeln schließt (Mac).
            Color.black.opacity(0.001)
                .contentShape(Rectangle())
                .onTapGesture { model.overlay = .none }
        }
        .ignoresSafeArea()
        #if os(macOS)
        .onMacScrollWheel { _, dy in
            let minOffset = min(0, viewportHeight - totalEstimatedContentHeight)
            scrollOffset = max(minOffset, min(0, scrollOffset + dy))
        }
        #endif
    }

    /// Pille über der Liste; die Pille des Abschnitts mit der Auswahl ist hell.
    private func chip(_ text: String, active: Bool) -> some View {
        Text(text)
            .font(UI.font(23, .medium))
            .foregroundStyle(UI.text)
            .lineLimit(1)
            .padding(.horizontal, UI.s(20))
            .padding(.vertical, UI.s(6))
            .background { PanelBackground(cornerRadius: UI.s(40), selected: active) }
    }

    /// Abschnittskopf in der Liste: Symbol, Name und eine Linie bis zum rechten Rand.
    private func sectionHeader(_ title: String, icon: String) -> some View {
        HStack(spacing: UI.s(12)) {
            Image(systemName: icon)
            Text(title.uppercased())
                .tracking(UI.s(2))
            Rectangle()
                .fill(Color.white.opacity(0.25))
                .frame(height: max(UI.s(2), 1))
        }
        .font(UI.font(22, .semibold))
        .foregroundStyle(UI.text.opacity(0.65))
        .padding(.horizontal, UI.s(8))
        .frame(height: sectionHeaderHeight, alignment: .bottom)
        .padding(.bottom, 0)
    }

    private var sectionChips: some View {
        HStack(spacing: UI.s(10)) {
            chip("Übersicht", active: selectedID == "epgOverview")
            if !model.recentEntries.isEmpty {
                chip("Zuletzt gesehen", active: selectedID.hasPrefix("recent-"))
            }
            chip("Alle Sender", active: selectedID.hasPrefix("channel-"))
            chip("Einstellungen", active: selectedID == "settings")
        }
    }

    private func updateScroll(animated: Bool, viewportHeight: CGFloat) {
        guard viewportHeight > 0 else { return }
        let targetY = itemMidY(for: selectedID)
        let ideal = viewportHeight / 2 - targetY
        let maxOffset: CGFloat = 0
        let minOffset = min(0, viewportHeight - totalEstimatedContentHeight)
        let targetOffset = max(minOffset, min(maxOffset, ideal))

        if animated {
            withAnimation(.interactiveSpring(response: 0.12, dampingFraction: 0.90)) {
                scrollOffset = targetOffset
            }
        } else {
            scrollOffset = targetOffset
        }
    }

    private func epgDetailPane(for entry: LineupEntry) -> some View {
        let isCurrent = entry.number == model.currentNumber
        let current = (isCurrent ? player.currentProgram : nil)
            ?? player.epgStore.currentProgram(forChannelNames: entry.group.epgNames)
        let next = player.epgStore.nextProgram(forChannelNames: entry.group.epgNames)

        return VStack(alignment: .leading, spacing: UI.s(24)) {
            // Sender-Kopfzeile
            HStack(spacing: UI.s(18)) {
                ChannelLogoView(channelName: entry.group.displayName, height: UI.s(48), maxWidth: UI.s(120))
                VStack(alignment: .leading, spacing: UI.s(4)) {
                    Text("\(entry.number) · \(entry.group.displayName)")
                        .font(UI.font(36, .heavy))
                        .foregroundStyle(UI.text)
                    HStack(spacing: UI.s(10)) {
                        if entry.group.hd != nil {
                            Badge(text: "HD")
                        } else {
                            Badge(text: "SD")
                        }
                        if isCurrent {
                            Badge(text: "Läuft")
                        }
                    }
                }
                Spacer()
            }

            Divider().background(Color.white.opacity(0.18))

            // JETZT
            VStack(alignment: .leading, spacing: UI.s(12)) {
                HStack {
                    Text("Jetzt")
                        .font(UI.font(23, .bold))
                        .foregroundStyle(UI.text)
                    if let current {
                        Text("· \(Self.formatTime(current.startDate)) – \(Self.formatTime(current.endDate))")
                            .font(UI.font(22, .medium))
                            .foregroundStyle(UI.secondary)
                    }
                }

                if let current {
                    Text(current.title)
                        .font(UI.font(34, .bold))
                        .foregroundStyle(UI.text)
                        .lineLimit(2)

                    TimelineView(.periodic(from: .now, by: 10)) { context in
                        ProgressLine(value: current.progress(at: context.date), height: UI.s(6))
                    }

                    if let subtitle = current.subtitle, !subtitle.isEmpty, subtitle != "(null)" {
                        Text(subtitle)
                            .font(UI.font(22, .semibold))
                            .foregroundStyle(UI.text.opacity(0.9))
                            .lineLimit(2)
                    }

                    if let desc = current.description, !desc.isEmpty, desc != "(null)" {
                        Text(desc)
                            .font(UI.font(20))
                            .foregroundStyle(UI.secondary)
                            .lineLimit(4)
                    }
                } else {
                    Text("Keine Programmdaten")
                        .font(UI.font(26, .semibold))
                        .foregroundStyle(UI.secondary)
                    Text("Ausführliche Programmdaten werden automatisch im Hintergrund aus dem Stream geladen.")
                        .font(UI.font(20))
                        .foregroundStyle(UI.secondary.opacity(0.8))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // DANACH
            if let next {
                VStack(alignment: .leading, spacing: UI.s(8)) {
                    Text("Danach · \(Self.formatTime(next.startDate))")
                        .font(UI.font(23, .bold))
                        .foregroundStyle(UI.secondary)
                    Text(next.title)
                        .font(UI.font(26, .bold))
                        .foregroundStyle(UI.text)
                        .lineLimit(2)
                    let sub = (next.subtitle ?? next.description)?.trimmingCharacters(in: .whitespacesAndNewlines)
                    if let sub, !sub.isEmpty, sub != "(null)" {
                        Text(sub)
                            .font(UI.font(20))
                            .foregroundStyle(UI.secondary)
                            .lineLimit(2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            #if os(macOS)
            HStack(spacing: UI.s(16)) {
                Button(action: {
                    model.overlay = .none
                    model.tune(to: entry.number)
                }) {
                    Label(isCurrent ? "Weiter schauen" : "Umschalten", systemImage: "play.fill")
                        .font(UI.font(22, .semibold))
                        .foregroundStyle(UI.text)
                        .padding(.horizontal, UI.s(24))
                        .padding(.vertical, UI.s(12))
                        .background(UI.selectedFill, in: Capsule())
                }
                .buttonStyle(.plain)
                .focusable(false)

                if let hls = PublicHLSChannels.hlsURL(for: entry.group.key) {
                    Button(action: {
                        model.overlay = .none
                        model.startHLSReplay(url: hls, startDate: current?.startDate)
                    }) {
                        Label("Von Anfang an", systemImage: "clock.arrow.circlepath")
                            .font(UI.font(22, .semibold))
                            .foregroundStyle(UI.text)
                            .padding(.horizontal, UI.s(24))
                            .padding(.vertical, UI.s(12))
                            .background(UI.buttonFill, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .focusable(false)
                }

                if let title = current?.title, !title.isEmpty {
                    Button(action: {
                        model.overlay = .none
                        model.searchMediathek(title: title, channel: entry.group.displayName)
                    }) {
                        Label("In Mediathek suchen", systemImage: "magnifyingglass")
                            .font(UI.font(22, .semibold))
                            .foregroundStyle(UI.text)
                            .padding(.horizontal, UI.s(24))
                            .padding(.vertical, UI.s(12))
                            .background(UI.buttonFill, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .focusable(false)
                }
            }
            #endif

        }
    }

    static func formatTime(_ date: Date) -> String {
        UI.timeFormatter.string(from: date)
    }

    private func specialRow(_ title: String, icon: String? = nil, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: UI.s(16)) {
                if let icon {
                    Image(systemName: icon)
                        .font(UI.font(26, .semibold))
                        .foregroundStyle(UI.text)
                }
                Text(title)
                    .font(UI.font(28, .semibold))
                    .foregroundStyle(UI.text)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(UI.font(20, .semibold))
                    .foregroundStyle(UI.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, UI.s(20))
            .padding(.vertical, UI.s(11))
            .background(selected ? UI.selectedFill : Color.clear, in: RoundedRectangle(cornerRadius: UI.s(10)))
            .focusLift(selected)
        }
        .buttonStyle(ListRowButtonStyle())
        // Die Fernbedienung steuert die Liste über AppModel.handle; auf dem Apple TV dürfen die
        // Knöpfe den Fokus nicht übernehmen (sonst wirken Klick und Pfeile auf eine andere Zeile).
        .focusable(false)
    }

    private func settingsRow(selected: Bool) -> some View {
        let ink = UI.text
        let quiet: Color = selected ? UI.text : UI.secondary

        return Button(action: {
            model.overlay = .none
            model.showSettings = true
        }) {
            HStack(spacing: UI.s(16)) {
                Image(systemName: "gearshape.fill")
                    .font(UI.font(26, .semibold))
                    .foregroundStyle(UI.text)
                    .frame(width: UI.s(48), alignment: .center)
                VStack(alignment: .leading, spacing: UI.s(2)) {
                    Text("Einstellungen")
                        .font(UI.font(28, .semibold))
                        .foregroundStyle(ink)
                        .lineLimit(1)
                    Text("Sender sortieren, FRITZ!Box, Bild & Ton")
                        .font(UI.font(20))
                        .foregroundStyle(quiet)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(UI.font(20, .semibold))
                    .foregroundStyle(quiet)
            }
            .padding(.horizontal, UI.s(20))
            .padding(.vertical, UI.s(12))
            .background(selected ? UI.selectedFill : Color.clear, in: RoundedRectangle(cornerRadius: UI.s(10)))
            .contentShape(Rectangle())
            .focusLift(selected)
        }
        .buttonStyle(ListRowButtonStyle())
        // Die Fernbedienung steuert die Liste über AppModel.handle; auf dem Apple TV dürfen die
        // Knöpfe den Fokus nicht übernehmen (sonst wirken Klick und Pfeile auf eine andere Zeile).
        .focusable(false)
    }

    /// Oberer Abstand im schmalen Fenster: Auf dem Mac liegen die Fensterknöpfe (keine
    /// Titelleiste) über dem Inhalt.
    private var compactTopPadding: CGFloat {
        #if os(macOS)
        return 36
        #else
        return 16
        #endif
    }

    private func row(_ entry: LineupEntry, isRecentSection: Bool, selected: Bool) -> some View {
        let isCurrent = entry.number == model.currentNumber
        let ink = UI.text
        let quiet: Color = selected ? UI.text : UI.secondary

        let current = (isCurrent ? player.currentProgram : nil)
            ?? player.epgStore.currentProgram(forChannelNames: entry.group.epgNames)
        let isDead = entry.group.areAllVariantsDead(deadIDs: model.settings.deadChannelIDs)

        return Button(action: {
            model.overlay = .none
            model.tune(to: entry.number)
        }) {
            HStack(spacing: UI.s(16)) {
                Text("\(entry.number)")
                    .font(UI.font(28, .bold))
                    .foregroundStyle(quiet)
                    .frame(width: UI.s(52), alignment: .leading)
                ChannelLogoView(channelName: entry.group.displayName, height: UI.s(44), maxWidth: UI.s(96))
                    .frame(width: UI.s(96), alignment: .leading)
                let name = entry.group.displayName + (entry.isNew ? " · neu" : "")
                VStack(alignment: .leading, spacing: UI.s(3)) {
                    Text(current?.title ?? name)
                        .font(UI.font(26, .semibold))
                        .foregroundStyle(ink)
                        .lineLimit(1)
                    Group {
                        if let current {
                            Text("\(name) · \(Self.formatTime(current.startDate)) – \(Self.formatTime(current.endDate))")
                        } else {
                            Text(entry.group.hd != nil && entry.group.sd != nil ? "HD + SD" : (entry.group.hd != nil ? "HD" : "SD"))
                        }
                    }
                    .font(UI.font(23))
                    .foregroundStyle(quiet)
                    .lineLimit(1)
                }
                Spacer(minLength: 0)
                if isCurrent {
                    Badge(text: "Läuft")
                } else if isDead {
                    Badge(text: "Kein Signal")
                }
            }
            .padding(.horizontal, UI.s(20))
            .padding(.vertical, UI.s(9))
            .background(selected ? UI.selectedFill : (isCurrent ? UI.buttonFill : Color.clear),
                        in: RoundedRectangle(cornerRadius: UI.s(10)))
            .contentShape(Rectangle())
            .focusLift(selected)
        }
        .buttonStyle(ListRowButtonStyle())
        // Die Fernbedienung steuert die Liste über AppModel.handle; auf dem Apple TV dürfen die
        // Knöpfe den Fokus nicht übernehmen (sonst wirken Klick und Pfeile auf eine andere Zeile).
        .focusable(false)
        #if os(macOS)
        .onHover { hovering in
            if hovering {
                hoveredEntry = entry
            } else if hoveredEntry?.number == entry.number {
                hoveredEntry = nil
            }
        }
        #endif
    }
}

// MARK: Direktwahl

struct DirectEntryOverlay: View {
    @ObservedObject var model: AppModel
    let digits: String
    let key: Int

    var body: some View {
        ZStack {
            Color.black.opacity(0.001)
                .ignoresSafeArea()
                #if os(macOS)
                .onTapGesture { model.overlay = .none }
                #endif
            VStack(spacing: UI.s(18)) {
                // Die Zahl steht frei über dem Bild; ein Schatten hält sie auf hellem Bild lesbar.
                Text(digits.isEmpty ? "–" : digits)
                    .font(UI.font(140, .semibold).monospacedDigit())
                    .shadow(color: .black.opacity(0.8), radius: UI.s(6), y: UI.s(2))
                Text(previewText)
                    .font(UI.font(28, .medium))
                    .lineLimit(1)
                    .padding(.horizontal, UI.s(20))
                    .padding(.vertical, UI.s(6))
                    .background { PanelBackground(cornerRadius: UI.s(40)) }
                    .opacity(digits.isEmpty ? 0 : 1)
                VStack(spacing: UI.s(14)) {
                    LazyVGrid(columns: Array(repeating: GridItem(.fixed(UI.s(150)), spacing: UI.s(14)), count: 3),
                              spacing: UI.s(14)) {
                        ForEach(0..<AppModel.keypad.count, id: \.self) { index in
                            let label = AppModel.keypad[index]
                            Text(label)
                                .font(UI.font(label.count > 2 ? 26 : 40, .semibold))
                                .frame(width: UI.s(150), height: UI.s(84))
                                .background(index == key ? UI.selectedFill : UI.buttonFill, in: Capsule())
                                .focusLift(index == key, scale: 1.08)
                                #if os(macOS)
                                .contentShape(Capsule())
                                .onTapGesture { model.tapDirectKey(index) }
                                #endif
                        }
                    }
                    #if os(macOS)
                    Text("Ziffern tippen oder anklicken · Return: OK · Esc: abbrechen").font(UI.font(24)).foregroundStyle(UI.secondary)
                    #endif
                }
                .padding(UI.s(28))
                .background { PanelBackground() }
            }
            .foregroundStyle(UI.text)
        }
    }

    private var previewText: String {
        guard !digits.isEmpty else { return " " }
        guard let entry = model.directPreview(digits) else { return "Kein Sender auf diesem Platz" }
        return entry.group.displayName
    }
}
