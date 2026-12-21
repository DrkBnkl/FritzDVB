#!/usr/bin/env swift
// Erzeugt die Beispielbilder der README (1600 × 900, Apple-TV-Oberfläche) aus Beispieldaten:
// Farbverlauf statt Fernsehbild, Schriftfelder statt Senderlogos. Die Ansichten sind den
// App-Views nachgebaut (`Overlays.swift`, `EPGOverviewView.swift`, `MediathekSearchResultsView.swift`)
// und werden bei Änderungen an der Oberfläche angepasst.
// Ausgabe nach `docs/screenshots/` mit SwiftUI und ImageRenderer.
// Aufruf aus dem Projektordner:  swift scripts/make-screenshots.swift

import AppKit
import SwiftUI

let width: CGFloat = 1600
let height: CGFloat = 900

let uiText = Color(red: 0.95, green: 0.96, blue: 0.97)
let uiSecondary = Color(red: 0.66, green: 0.69, blue: 0.74)
let uiAccent = Color(red: 0.50, green: 0.78, blue: 1.0)
let epgTile = Color(red: 0.08, green: 0.12, blue: 0.19).opacity(0.92)
let epgTilePast = Color(red: 0.05, green: 0.08, blue: 0.14).opacity(0.75)
let epgTileSelected = Color(red: 0.16, green: 0.28, blue: 0.46)
let nowRed = Color(red: 1.0, green: 0.38, blue: 0.35)
let liveGreen = Color(red: 0.30, green: 0.85, blue: 0.45)

/// Weichgezeichneter, urheberrechtsfreier Landschafts-Hintergrund (Alpen-Abendstimmung) als TV-Bild.
struct ScenicTVBackground: View {
    var darken: Double = 0.18
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.09, green: 0.18, blue: 0.36),
                    Color(red: 0.24, green: 0.42, blue: 0.56),
                    Color(red: 0.68, green: 0.50, blue: 0.44),
                    Color(red: 0.14, green: 0.26, blue: 0.34),
                    Color(red: 0.06, green: 0.12, blue: 0.18)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Circle()
                .fill(Color(red: 0.95, green: 0.68, blue: 0.38).opacity(0.35))
                .frame(width: 520, height: 520)
                .blur(radius: 90)
                .offset(x: 260, y: -120)
            Circle()
                .fill(Color(red: 0.20, green: 0.58, blue: 0.78).opacity(0.28))
                .frame(width: 640, height: 420)
                .blur(radius: 100)
                .offset(x: -280, y: 160)
            Color.black.opacity(darken)
        }
    }
}

struct BadgePill: View {
    let text: String
    var fg: Color = uiAccent
    var bg: Color = uiAccent.opacity(0.16)
    var size: CGFloat = 13

    var body: some View {
        Text(text)
            .font(.system(size: size, weight: .bold))
            .foregroundStyle(fg)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(bg, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
    }
}

struct ChannelEmblem: View {
    let short: String
    var width: CGFloat = 48
    var height: CGFloat = 34

    var body: some View {
        Text(short)
            .font(.system(size: short.count <= 3 ? 13 : 11, weight: .heavy, design: .rounded))
            .foregroundStyle(uiText)
            .frame(width: width, height: height)
            .background(Color.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
            )
    }
}

// MARK: - 1. EPG-Zeitstrahl
struct EPGScreenshotView: View {
    struct Prog {
        let start: Int // Minuten ab 19:00
        let end: Int
        let title: String
        let past: Bool
    }
    struct Row {
        let num: Int
        let name: String
        let short: String
        let selected: Bool
        let progs: [Prog]
    }

    let rows: [Row] = [
        Row(num: 1, name: "Das Erste HD", short: "ARD", selected: false, progs: [
            Prog(start: 0, end: 60, title: "Sportschau am Abend", past: true),
            Prog(start: 60, end: 75, title: "Tagesschau", past: true),
            Prog(start: 75, end: 165, title: "Das Gipfeltreffen – Naturdoku", past: false),
            Prog(start: 165, end: 200, title: "Tagesthemen", past: false),
            Prog(start: 200, end: 240, title: "maischberger", past: false)
        ]),
        Row(num: 2, name: "ZDF HD", short: "ZDF", selected: true, progs: [
            Prog(start: 0, end: 60, title: "heute · Wetter", past: true),
            Prog(start: 60, end: 75, title: "ZDF spezial", past: true),
            Prog(start: 75, end: 165, title: "Terra X: Wunder der Erde – Die Alpen", past: false),
            Prog(start: 165, end: 195, title: "heute journal", past: false),
            Prog(start: 195, end: 240, title: "auslandsjournal", past: false)
        ]),
        Row(num: 3, name: "3sat HD", short: "3sat", selected: false, progs: [
            Prog(start: 0, end: 60, title: "nano – Die Welt von morgen", past: true),
            Prog(start: 60, end: 75, title: "heute", past: true),
            Prog(start: 75, end: 135, title: "Kulturzeit Spezial: Architektur", past: false),
            Prog(start: 135, end: 195, title: "Dokumentarfilm: Wege durchs Eis", past: false),
            Prog(start: 195, end: 240, title: "3sat Wissen", past: false)
        ]),
        Row(num: 4, name: "ARTE HD", short: "ARTE", selected: false, progs: [
            Prog(start: 0, end: 45, title: "ARTE Re: Europas Züge", past: true),
            Prog(start: 45, end: 75, title: "ARTE Journal", past: true),
            Prog(start: 75, end: 170, title: "Geheimnisse der Tiefsee (1/2)", past: false),
            Prog(start: 170, end: 240, title: "Geheimnisse der Tiefsee (2/2)", past: false)
        ]),
        Row(num: 5, name: "NDR FS HH HD", short: "NDR", selected: false, progs: [
            Prog(start: 0, end: 30, title: "DAS! Rote Sofa", past: true),
            Prog(start: 30, end: 60, title: "Hamburg Journal", past: true),
            Prog(start: 60, end: 75, title: "Tagesschau", past: true),
            Prog(start: 75, end: 165, title: "die nordstory: Küstenwache", past: false),
            Prog(start: 165, end: 240, title: "NDR Info Aktuell", past: false)
        ]),
        Row(num: 6, name: "WDR Köln HD", short: "WDR", selected: false, progs: [
            Prog(start: 0, end: 30, title: "Aktuelle Stunde", past: true),
            Prog(start: 30, end: 60, title: "Lokalzeit aus Köln", past: true),
            Prog(start: 60, end: 75, title: "Tagesschau", past: true),
            Prog(start: 75, end: 165, title: "Abenteuer Erde: Unsere Wälder", past: false),
            Prog(start: 165, end: 240, title: "WDR aktuell", past: false)
        ]),
        Row(num: 7, name: "BR Fernsehen HD", short: "BR", selected: false, progs: [
            Prog(start: 0, end: 60, title: "Abendschau", past: true),
            Prog(start: 60, end: 75, title: "Tagesschau", past: true),
            Prog(start: 75, end: 165, title: "Quer – durch die Woche", past: false),
            Prog(start: 165, end: 240, title: "BR24 Rundschau", past: false)
        ]),
        Row(num: 8, name: "phoenix HD", short: "PHX", selected: false, progs: [
            Prog(start: 0, end: 75, title: "phoenix der tag", past: true),
            Prog(start: 75, end: 165, title: "phoenix runde: Energiewende", past: false),
            Prog(start: 165, end: 240, title: "heute journal", past: false)
        ]),
        Row(num: 9, name: "tagesschau24 HD", short: "TS24", selected: false, progs: [
            Prog(start: 0, end: 60, title: "Nachrichten im Überblick", past: true),
            Prog(start: 60, end: 75, title: "Tagesschau", past: true),
            Prog(start: 75, end: 150, title: "Wirtschaft & Wissen", past: false),
            Prog(start: 150, end: 240, title: "Tagesschau-Nachrichten", past: false)
        ])
    ]

    let ppm: CGFloat = 6.1
    let colW: CGFloat = 252
    let nowMins: Int = 102 // 20:42 Uhr

    var body: some View {
        VStack(spacing: 0) {
            // Kopfbereich mit Mini-Live-Vorschau links & Sendungsdetails rechts
            HStack(alignment: .top, spacing: 26) {
                ZStack(alignment: .topLeading) {
                    ScenicTVBackground(darken: 0.05)
                        .frame(width: 376, height: 212)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(uiAccent, lineWidth: 2)
                        )
                    HStack(spacing: 6) {
                        Circle().fill(liveGreen).frame(width: 8, height: 8)
                        Text("1 · Das Erste HD")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(uiText)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.black.opacity(0.72), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .padding(10)
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Programmübersicht")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(uiAccent)
                        Spacer()
                        Text("Freitag, 30. Oktober · 20:42 Uhr")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(uiSecondary)
                    }
                    HStack(spacing: 10) {
                        Text("2 · ZDF HD")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(uiSecondary)
                        BadgePill(text: "JETZT", fg: Color(red: 0.04, green: 0.08, blue: 0.14), bg: uiAccent, size: 12)
                        BadgePill(text: "20:15 – 21:45 · noch 63 Min.", fg: uiSecondary, bg: Color.white.opacity(0.09), size: 12)
                    }
                    Text("Terra X: Wunder der Erde – Die Alpen von oben")
                        .font(.system(size: 27, weight: .heavy))
                        .foregroundStyle(uiText)
                    Text("Dokumentationsreihe · Deutschland 2026 · Dolby Digital 5.1")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(uiAccent)
                    Text("Vom Mont Blanc bis zum Großglockner: Spektakuläre Luftaufnahmen zeigen das empfindliche Ökosystem der Alpen im Wandel der Jahreszeiten und begleiten Forscher im Hochgebirge.")
                        .font(.system(size: 15))
                        .foregroundStyle(uiSecondary)
                        .lineLimit(2)

                    Spacer(minLength: 4)
                    HStack(spacing: 18) {
                        hintItem("Hoch/Runter", "Sender")
                        hintItem("Links/Rechts", "Zeit (-6 Std. bis +24 Std.)")
                        hintItem("Klick", "Umschalten / Details")
                        hintItem("Play/Pause", "Von Anfang an & Mediathek")
                        hintItem("Zurück", "Live-TV")
                    }
                }
            }
            .padding(.horizontal, 26)
            .padding(.vertical, 18)
            .frame(height: 248)
            .background(Color(red: 0.03, green: 0.05, blue: 0.09))

            Rectangle().fill(Color.white.opacity(0.12)).frame(height: 1)

            // Zeitleiste (Ruler) + Sender-Zeilen
            ZStack(alignment: .topLeading) {
                Color(red: 0.03, green: 0.05, blue: 0.09)

                VStack(spacing: 0) {
                    // Ruler
                    HStack(spacing: 0) {
                        Text("Sender")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(uiSecondary)
                            .padding(.leading, 22)
                            .frame(width: colW, alignment: .leading)
                        ZStack(alignment: .leading) {
                            ForEach([0, 30, 60, 90, 120, 150, 180], id: \.self) { mins in
                                let label = String(format: "%02d:%02d", 19 + mins / 60, mins % 60)
                                Text(label)
                                    .font(.system(size: 14, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(uiSecondary)
                                    .offset(x: CGFloat(mins) * ppm + 6)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(height: 38)
                    .background(Color(red: 0.05, green: 0.08, blue: 0.13))

                    Rectangle().fill(Color.white.opacity(0.12)).frame(height: 1)

                    // Zeilen
                    VStack(spacing: 4) {
                        ForEach(rows, id: \.num) { row in
                            HStack(spacing: 0) {
                                // Linke Senderspalte
                                HStack(spacing: 10) {
                                    Text("\(row.num)")
                                        .font(.system(size: 15, weight: .bold, design: .monospaced))
                                        .foregroundStyle(row.selected ? uiAccent : uiSecondary)
                                        .frame(width: 24, alignment: .trailing)
                                    ChannelEmblem(short: row.short, width: 46, height: 32)
                                    Text(row.name)
                                        .font(.system(size: 15, weight: row.selected ? .bold : .medium))
                                        .foregroundStyle(uiText)
                                        .lineLimit(1)
                                    Spacer(minLength: 0)
                                }
                                .padding(.horizontal, 10)
                                .frame(width: colW, height: 62)
                                .background(row.selected ? Color(red: 0.11, green: 0.19, blue: 0.31) : Color(red: 0.05, green: 0.08, blue: 0.13))
                                .overlay(alignment: .leading) {
                                    if row.selected {
                                        Rectangle().fill(uiAccent).frame(width: 4)
                                    }
                                }

                                // Kacheln im Zeitstrahl
                                ZStack(alignment: .leading) {
                                    ForEach(Array(row.progs.enumerated()), id: \.offset) { _, p in
                                        let x0 = CGFloat(p.start) * ppm + 2
                                        let w = max(20, CGFloat(p.end - p.start) * ppm - 4)
                                        let isRunning = p.start <= nowMins && nowMins < p.end
                                        let isFocused = row.selected && isRunning
                                        let tStr = String(format: "%02d:%02d – %02d:%02d",
                                                          19 + p.start / 60, p.start % 60,
                                                          19 + p.end / 60, p.end % 60)

                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(p.title)
                                                .font(.system(size: 15, weight: isRunning ? .bold : .medium))
                                                .foregroundStyle(p.past ? uiSecondary.opacity(0.75) : uiText)
                                                .lineLimit(1)
                                            Text(tStr)
                                                .font(.system(size: 12, weight: .medium, design: .monospaced))
                                                .foregroundStyle(p.past ? uiSecondary.opacity(0.55) : uiSecondary)
                                            Spacer(minLength: 0)
                                            if isRunning {
                                                GeometryReader { geo in
                                                    let ratio = CGFloat(nowMins - p.start) / CGFloat(max(1, p.end - p.start))
                                                    ZStack(alignment: .leading) {
                                                        Capsule().fill(Color.white.opacity(0.16)).frame(height: 3)
                                                        Capsule().fill(uiAccent).frame(width: geo.size.width * ratio, height: 3)
                                                    }
                                                }
                                                .frame(height: 3)
                                            }
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 8)
                                        .frame(width: w, height: 60, alignment: .topLeading)
                                        .background(
                                            isFocused ? epgTileSelected : (p.past ? epgTilePast : epgTile),
                                            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                .strokeBorder(
                                                    isFocused ? uiAccent : (isRunning ? uiAccent.opacity(0.45) : Color.white.opacity(0.10)),
                                                    lineWidth: isFocused ? 2 : 1
                                                )
                                        )
                                        .offset(x: x0)
                                    }
                                }
                                .frame(maxWidth: .infinity, maxHeight: 62, alignment: .leading)
                                .clipped()
                            }
                        }
                    }
                    .padding(.top, 4)
                }

                // Rote „Jetzt“-Linie
                let nowX = colW + CGFloat(nowMins) * ppm
                Circle()
                    .fill(nowRed)
                    .frame(width: 10, height: 10)
                    .offset(x: nowX - 5, y: 14)
                Rectangle()
                    .fill(nowRed)
                    .frame(width: 2, height: height - 248 - 18)
                    .offset(x: nowX - 1, y: 18)
            }
        }
        .frame(width: width, height: height)
    }

    private func hintItem(_ key: String, _ label: String) -> some View {
        HStack(spacing: 6) {
            BadgePill(text: key, fg: uiText, bg: Color.white.opacity(0.12), size: 12)
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(uiSecondary)
        }
    }
}

// MARK: - Maße und Farben wie in der App (tvOS, 1920 × 1080), auf 1600 × 900 umgerechnet
let tvScale: CGFloat = width / 1920
func s(_ value: CGFloat) -> CGFloat { value * tvScale }
/// Wie `UI.font`: auf dem Apple TV nie kleiner als 23 pt.
func tvFont(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
    .system(size: max(size, 23) * tvScale, weight: weight)
}
/// Sicherer Bereich des Apple TV (`UI.edgeH`, `UI.edgeV`).
let edgeH: CGFloat = s(80)
let edgeV: CGFloat = s(60)

// Tafelstil (`UI.panelFill`, `UI.selectedFill`, `UI.buttonFill`, `UI.progress`, `UI.track`).
let panelFill = Color.black.opacity(0.73)
let selectedFill = Color.white.opacity(0.40)
let buttonFill = Color.white.opacity(0.10)
let progressFill = Color(white: 0.74)
let trackFill = Color(red: 0.29, green: 0.32, blue: 0.46)
let panelRadius: CGFloat = s(20)

/// Tafelgrund wie `PanelBackground`: flaches Schwarz, ohne Rand und Schatten.
struct PanelBackground: View {
    var cornerRadius: CGFloat = panelRadius
    var selected = false
    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(panelFill)
            .overlay {
                if selected { RoundedRectangle(cornerRadius: cornerRadius).fill(selectedFill) }
            }
    }
}

/// Plakette wie `Badge` in der App (Umriss).
struct OutlineBadge: View {
    let text: String
    var body: some View {
        Text(text)
            .font(tvFont(22, .bold))
            .foregroundStyle(uiText)
            .padding(.horizontal, s(14))
            .padding(.vertical, s(4))
            .overlay(RoundedRectangle(cornerRadius: s(8)).stroke(uiText, lineWidth: s(2)))
    }
}

/// Fortschrittsbalken wie `ProgressLine`.
struct ProgressLine: View {
    let value: CGFloat
    var height: CGFloat = s(8)
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(trackFill)
                Capsule().fill(progressFill).frame(width: max(geo.size.width * value, height))
            }
        }
        .frame(height: height)
    }
}

/// Runder Symbolknopf wie `RoundButton`.
struct RoundButton: View {
    let icon: String
    let selected: Bool
    var size: CGFloat = s(84)
    var body: some View {
        Image(systemName: icon)
            .font(.system(size: size * 0.40, weight: .semibold))
            .foregroundStyle(uiText)
            .frame(width: size, height: size)
            .background(selected ? selectedFill : buttonFill, in: Circle())
            .scaleEffect(selected ? 1.1 : 1)
    }
}

/// Senderlogo als neutrales Schriftfeld (keine Originallogos in den Beispielbildern).
struct LogoPlate: View {
    let short: String
    let height: CGFloat
    let width: CGFloat
    var body: some View {
        Text(short)
            .font(.system(size: height * (short.count <= 3 ? 0.46 : 0.38), weight: .heavy, design: .rounded))
            .foregroundStyle(uiText)
            .frame(width: width, height: height)
            .background(Color.white.opacity(0.09), in: RoundedRectangle(cornerRadius: height * 0.2, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: height * 0.2, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
            )
    }
}

// MARK: - 2. Senderliste mit Programmdetails (Hoch im Live-Bild)
struct ChannelListScreenshotView: View {
    struct Entry {
        let num: Int
        let name: String
        let short: String
        let time: String
        let prog: String
    }

    let entries: [Entry] = [
        Entry(num: 1, name: "Das Erste", short: "ARD", time: "20:15 – 21:45", prog: "Das Gipfeltreffen – Naturdoku"),
        Entry(num: 2, name: "ZDF", short: "ZDF", time: "20:15 – 21:45", prog: "Terra X: Wunder der Erde"),
        Entry(num: 3, name: "3sat", short: "3sat", time: "20:15 – 21:15", prog: "Kulturzeit Spezial: Architektur"),
        Entry(num: 4, name: "ARTE", short: "ARTE", time: "20:15 – 21:50", prog: "Geheimnisse der Tiefsee (1/2)"),
        Entry(num: 5, name: "NDR FS HH", short: "NDR", time: "20:15 – 21:45", prog: "die nordstory: Küstenwache"),
        Entry(num: 6, name: "WDR Köln", short: "WDR", time: "20:15 – 21:45", prog: "Abenteuer Erde: Unsere Wälder"),
        Entry(num: 7, name: "BR Fernsehen", short: "BR", time: "20:15 – 21:45", prog: "Quer – durch die Woche"),
        Entry(num: 8, name: "phoenix", short: "PHX", time: "20:15 – 21:45", prog: "phoenix runde: Energiewende"),
        Entry(num: 9, name: "tagesschau24", short: "TS24", time: "20:15 – 21:30", prog: "Wirtschaft & Wissen")
    ]
    /// Zuletzt gesehen (höchstens zwei, wie in der App).
    let recentNumbers = [4, 8]
    let selectedNumber = 1
    let runningNumber = 2

    var body: some View {
        ZStack {
            ScenicTVBackground(darken: 0.10)
            VStack(alignment: .leading, spacing: s(12)) {
                HStack(spacing: s(10)) {
                    chip("Übersicht", active: false)
                    chip("Zuletzt gesehen", active: false)
                    chip("Alle Sender", active: true)
                    chip("Einstellungen", active: false)
                }
                HStack(alignment: .top, spacing: s(24)) {
                    Color.clear.overlay(alignment: .top) {
                      VStack(alignment: .leading, spacing: s(6)) {
                        specialRow.frame(height: s(58))
                        sectionHeader("Zuletzt gesehen", icon: "clock.arrow.circlepath")
                        ForEach(entries.filter { recentNumbers.contains($0.num) }, id: \.num) { entry in
                            row(entry, recentSection: true)
                        }
                        sectionHeader("Alle Sender", icon: "list.bullet")
                        ForEach(entries, id: \.num) { entry in
                            row(entry, recentSection: false)
                        }
                      }
                      .padding(.horizontal, s(20))
                      .padding(.vertical, s(8))
                      .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(width: s(760))
                    .frame(maxHeight: .infinity)
                    .clipped()
                    .background { PanelBackground() }

                    VStack(alignment: .leading, spacing: s(12)) {
                        detailPane
                            .padding(s(32))
                            .frame(maxWidth: .infinity, alignment: .topLeading)
                            .background { PanelBackground() }
                        Spacer(minLength: 0)
                        chip("Klick: umschalten · Zurück: schließen", active: false)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
            }
            .padding(.horizontal, edgeH)
            .padding(.vertical, edgeV)
        }
        .frame(width: width, height: height)
        .clipped()
    }

    private func chip(_ text: String, active: Bool) -> some View {
        Text(text)
            .font(tvFont(23, .medium))
            .foregroundStyle(uiText)
            .lineLimit(1)
            .padding(.horizontal, s(20))
            .padding(.vertical, s(6))
            .background { PanelBackground(cornerRadius: s(40), selected: active) }
    }

    private var specialRow: some View {
        HStack(spacing: s(16)) {
            Image(systemName: "calendar.day.timeline.left")
                .font(tvFont(26, .semibold))
            Text("Programmübersicht")
                .font(tvFont(28, .semibold))
            Spacer()
            Image(systemName: "chevron.right")
                .font(tvFont(20, .semibold))
                .foregroundStyle(uiSecondary)
        }
        .foregroundStyle(uiText)
        .padding(.horizontal, s(20))
        .padding(.vertical, s(11))
    }

    private func sectionHeader(_ title: String, icon: String) -> some View {
        HStack(spacing: s(12)) {
            Image(systemName: icon)
            Text(title.uppercased())
                .tracking(s(2))
            Rectangle()
                .fill(Color.white.opacity(0.25))
                .frame(height: max(s(2), 1))
        }
        .font(tvFont(22, .semibold))
        .foregroundStyle(uiText.opacity(0.65))
        .padding(.horizontal, s(8))
        .frame(height: s(52), alignment: .bottom)
    }

    private func row(_ entry: Entry, recentSection: Bool) -> some View {
        let selected = !recentSection && entry.num == selectedNumber
        let isCurrent = entry.num == runningNumber
        let quiet: Color = selected ? uiText : uiSecondary
        return HStack(spacing: s(16)) {
            Text("\(entry.num)")
                .font(tvFont(28, .bold))
                .foregroundStyle(quiet)
                .frame(width: s(52), alignment: .leading)
            LogoPlate(short: entry.short, height: s(44), width: s(88))
                .frame(width: s(96), alignment: .leading)
            VStack(alignment: .leading, spacing: s(3)) {
                Text(entry.prog)
                    .font(tvFont(26, .semibold))
                    .foregroundStyle(uiText)
                    .lineLimit(1)
                Text("\(entry.name) · \(entry.time)")
                    .font(tvFont(23))
                    .foregroundStyle(quiet)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            if isCurrent { OutlineBadge(text: "Läuft") }
        }
        .padding(.horizontal, s(20))
        .padding(.vertical, s(9))
        .frame(height: s(74))
        .background(selected ? selectedFill : (isCurrent ? buttonFill : Color.clear),
                    in: RoundedRectangle(cornerRadius: s(10)))
        .scaleEffect(selected ? 1.03 : 1)
        .zIndex(selected ? 1 : 0)
    }

    private var detailPane: some View {
        VStack(alignment: .leading, spacing: s(24)) {
            HStack(spacing: s(18)) {
                LogoPlate(short: "ARD", height: s(48), width: s(104))
                VStack(alignment: .leading, spacing: s(4)) {
                    Text("1 · Das Erste")
                        .font(tvFont(36, .heavy))
                        .foregroundStyle(uiText)
                    OutlineBadge(text: "HD")
                }
                Spacer()
            }
            Rectangle().fill(Color.white.opacity(0.18)).frame(height: 1)

            VStack(alignment: .leading, spacing: s(12)) {
                HStack {
                    Text("Jetzt").font(tvFont(23, .bold)).foregroundStyle(uiText)
                    Text("· 20:15 – 21:45").font(tvFont(22, .medium)).foregroundStyle(uiSecondary)
                }
                Text("Das Gipfeltreffen – Naturdoku")
                    .font(tvFont(34, .bold))
                    .foregroundStyle(uiText)
                ProgressLine(value: 0.30, height: s(6))
                Text("Naturdokumentation, Deutschland 2026")
                    .font(tvFont(22, .semibold))
                    .foregroundStyle(uiText.opacity(0.9))
                Text("Hoch über den Tälern der Ostalpen leben Steinböcke, Murmeltiere und Bartgeier. Ein Jahr lang hat ein Kamerateam die Bewohner der Gipfelregion begleitet – vom ersten Schnee bis zur Almsaison.")
                    .font(tvFont(20))
                    .foregroundStyle(uiSecondary)
                    .lineLimit(4)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .leading, spacing: s(8)) {
                Text("Danach · 21:45").font(tvFont(23, .bold)).foregroundStyle(uiSecondary)
                Text("Tagesthemen").font(tvFont(26, .bold)).foregroundStyle(uiText)
                Text("Nachrichten und Berichte aus dem In- und Ausland")
                    .font(tvFont(20))
                    .foregroundStyle(uiSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - 3. Sendungsinfo (InfoPanel) über der Timeshift-Leiste
struct InfoPanelTimeshiftScreenshotView: View {
    /// Knopfreihen wie `AppModel.infoPillRows`; angehalten zeigt der mittlere Knopf „Weiter“.
    let rows: [[String]] = [
        ["speaker.wave.2", "captions.bubble", "gearshape"],
        ["gobackward", "play.fill", "goforward"],
        ["backward.end", "magnifyingglass", "calendar.day.timeline.left"]
    ]
    /// Gewählt: „Von Anfang an“.
    let selected = 6

    var body: some View {
        ZStack {
            ScenicTVBackground(darken: 0.16)

            VStack(spacing: 0) {
                infoPanel
                Spacer()
                timeshiftBar
            }
            .padding(.horizontal, edgeH)
            .padding(.vertical, edgeV)
        }
        .frame(width: width, height: height)
    }

    private var infoPanel: some View {
        VStack(alignment: .leading, spacing: s(20)) {
            HStack(alignment: .top, spacing: s(36)) {
                nowColumn.frame(maxWidth: .infinity, alignment: .topLeading)
                buttonGrid
                nextColumn.frame(maxWidth: .infinity, alignment: .topLeading)
            }
            HStack(spacing: s(20)) {
                HStack(spacing: s(20)) {
                    Label("1920×1080 (1080p)", systemImage: "tv")
                    Label("9.8 Mbit/s", systemImage: "speedometer")
                    Label("0 Bildfehler", systemImage: "checkmark.shield")
                }
                .font(tvFont(23, .medium))
                .foregroundStyle(uiSecondary)
                Spacer(minLength: s(16))
                Text("Links/Rechts, Hoch/Runter: auswählen · Klick: ausführen · Zurück: schließen")
                    .font(tvFont(23))
                    .foregroundStyle(uiSecondary)
            }
            .lineLimit(1)
        }
        .foregroundStyle(uiText)
        .padding(.horizontal, s(36))
        .padding(.vertical, s(28))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { PanelBackground() }
    }

    private var nowColumn: some View {
        VStack(alignment: .leading, spacing: s(10)) {
            HStack(spacing: s(12)) {
                LogoPlate(short: "ZDF", height: s(28), width: s(60))
                Text("Zeitversetzt · 2 ZDF")
                    .font(tvFont(24, .semibold))
                    .foregroundStyle(uiSecondary)
            }
            Text("20:15 – 21:45")
                .font(tvFont(26, .medium).monospacedDigit())
            Text("Terra X: Wunder der Erde")
                .font(tvFont(36, .bold))
                .lineLimit(2)
            ProgressLine(value: 0.16, height: s(6))
            Text("Die Alpen von oben")
                .font(tvFont(24, .medium))
            Text("Spektakuläre Luftaufnahmen zeigen das empfindliche Ökosystem der Alpen im Wandel der Jahreszeiten. Gletscherforscher und Biologen berichten von den höchsten Gipfeln zwischen Mont Blanc und Zugspitze.")
                .font(tvFont(23))
                .foregroundStyle(uiSecondary)
                .lineLimit(4)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var buttonGrid: some View {
        VStack(spacing: s(16)) {
            ForEach(0..<rows.count, id: \.self) { row in
                HStack(spacing: s(18)) {
                    ForEach(0..<rows[row].count, id: \.self) { column in
                        RoundButton(icon: rows[row][column], selected: row * 3 + column == selected,
                                    size: column == 1 ? s(84) * 1.22 : s(84))
                    }
                }
            }
            Text("Von Anfang an")
                .font(tvFont(24, .medium))
                .foregroundStyle(uiSecondary)
                .frame(width: s(360))
        }
    }

    private var nextColumn: some View {
        VStack(alignment: .leading, spacing: s(10)) {
            Text("Danach")
                .font(tvFont(24, .semibold))
                .foregroundStyle(uiSecondary)
            Text("21:45 – 22:15")
                .font(tvFont(26, .medium).monospacedDigit())
            Text("heute journal")
                .font(tvFont(36, .bold))
            Text("Nachrichten, Hintergründe und Wetter")
                .font(tvFont(23))
                .foregroundStyle(uiSecondary)
                .lineLimit(5)
        }
    }

    /// Wie `TimeshiftBar`: Kopfzeile, Pufferleiste (90 min), Tastenhinweis.
    private var timeshiftBar: some View {
        VStack(alignment: .leading, spacing: s(14)) {
            HStack(alignment: .center, spacing: s(28)) {
                Text("2")
                    .font(tvFont(44, .semibold).monospacedDigit())
                LogoPlate(short: "ZDF", height: s(80), width: s(160))
                VStack(alignment: .leading, spacing: s(4)) {
                    Text("Terra X: Wunder der Erde")
                        .font(tvFont(40, .semibold))
                    Text("21:45 heute journal")
                        .font(tvFont(30))
                        .foregroundStyle(uiSecondary)
                }
                .lineLimit(1)
                Spacer(minLength: s(24))
                VStack(alignment: .trailing, spacing: s(4)) {
                    Text("Angehalten · -12:40")
                        .font(tvFont(34, .medium).monospacedDigit())
                    Text("ZDF")
                        .font(tvFont(24))
                        .foregroundStyle(uiSecondary)
                }
            }
            HStack(spacing: s(18)) {
                Text("-90 min")
                ProgressLine(value: 1 - 12.67 / 90)
                Text("Live")
            }
            .font(tvFont(26).monospacedDigit())
            Text("Play/Pause: weiter/anhalten · Links/Rechts: spulen (10 s, 30 s, 1 m, 3 m, 5 m) · Zurück: Live")
                .font(tvFont(23))
                .foregroundStyle(uiSecondary)
                .lineLimit(1)
        }
        .foregroundStyle(uiText)
        .padding(.horizontal, s(28))
        .padding(.vertical, s(22))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { PanelBackground() }
    }
}

// MARK: - 4. Mediathek-Suche (`MediathekSearchResultsView`)
struct MediathekScreenshotView: View {
    struct Item {
        let channel: String
        let topic: String
        let title: String
        let minutes: Int
        let desc: String
    }

    let items: [Item] = [
        Item(channel: "ZDF", topic: "Terra X", title: "Wunder der Erde – Die Alpen von oben", minutes: 44,
             desc: "Vom Mont Blanc bis zum Großglockner: Spektakuläre Luftaufnahmen zeigen das empfindliche Ökosystem der Alpen im Wandel der Jahreszeiten."),
        Item(channel: "ZDF", topic: "Terra X", title: "Wunder der Erde – Skandinaviens wilder Norden", minutes: 43,
             desc: "Zwischen Fjorden, Gletschern und Polarlichtern: Eine Reise durch die unberührten Nationalparks Norwegens und Schwedens."),
        Item(channel: "3sat", topic: "Terra X", title: "Wunder der Erde – Unsere Meere im Wandel", minutes: 45,
             desc: "Meeresbiologen erforschen die Korallenriffe und Kelpwälder der Weltmeere und zeigen überraschende Anpassungsstrategien."),
        Item(channel: "ZDFinfo", topic: "Terra X", title: "Wunder der Erde – Vulkane und Geysire auf Island", minutes: 44,
             desc: "Wo Feuer und Eis aufeinandertreffen: Geologen begleiten die jüngsten vulkanischen Aktivitäten auf der Reykjanes-Halbinsel."),
        Item(channel: "ARTE", topic: "Entdeckung", title: "Die Alpen – Gipfelstürmer und Gletscherwelten", minutes: 52,
             desc: "Dokumentation über den hochalpinen Lebensraum und die Auswirkungen des Klimawandels auf die europäischen Gebirgsflüsse.")
    ]
    let selected = 0

    var body: some View {
        VStack(alignment: .leading, spacing: s(16)) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: s(4)) {
                    Text("In der Mediathek gefunden")
                        .font(tvFont(36, .heavy))
                        .foregroundStyle(uiText)
                    Text("Suchbegriff: „Terra X: Wunder der Erde“")
                        .font(tvFont(22))
                        .foregroundStyle(uiSecondary)
                }
                Spacer()
                Text("Schließen")
                    .font(tvFont(22, .semibold))
                    .foregroundStyle(uiText)
                    .padding(.horizontal, s(28))
                    .padding(.vertical, s(12))
                    .background(Color.white.opacity(0.10), in: Capsule())
            }
            .padding(.horizontal, s(32))
            .padding(.top, s(24))

            VStack(spacing: s(8)) {
                ForEach(0..<items.count, id: \.self) { index in
                    row(items[index], isSelected: index == selected)
                }
            }
            .padding(.horizontal, s(24))
            Spacer(minLength: 0)
        }
        .padding(.horizontal, edgeH)
        .padding(.vertical, edgeV)
        .frame(width: width, height: height)
        .background(Color(red: 0.06, green: 0.07, blue: 0.09))
    }

    private func row(_ item: Item, isSelected: Bool) -> some View {
        HStack(spacing: s(16)) {
            VStack(alignment: .leading, spacing: s(6)) {
                HStack {
                    Text(item.channel)
                        .font(tvFont(20, .bold))
                        .foregroundStyle(isSelected ? Color.black : uiAccent)
                    Text("· \(item.topic)")
                        .font(tvFont(20))
                        .foregroundStyle(isSelected ? Color.black.opacity(0.7) : uiSecondary)
                    Spacer()
                    Text("\(item.minutes) Min.")
                        .font(tvFont(18, .medium))
                        .foregroundStyle(isSelected ? Color.black.opacity(0.7) : uiSecondary)
                }
                Text(item.title)
                    .font(tvFont(26, .semibold))
                    .foregroundStyle(isSelected ? Color.black : uiText)
                Text(item.desc)
                    .font(tvFont(20))
                    .foregroundStyle(isSelected ? Color.black.opacity(0.8) : uiSecondary)
                    .lineLimit(2)
            }
            if isSelected {
                Image(systemName: "play.fill")
                    .font(tvFont(24))
                    .foregroundStyle(Color.black)
                    .padding(.leading, s(8))
            }
        }
        .padding(.horizontal, s(20))
        .padding(.vertical, s(14))
        .background(isSelected ? uiText : Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: s(14)))
        .overlay(
            RoundedRectangle(cornerRadius: s(14))
                .stroke(isSelected ? Color.clear : Color.white.opacity(0.12), lineWidth: 1)
        )
    }
}

@MainActor
func save<V: View>(_ view: V, to filename: String) {
    let renderer = ImageRenderer(content: view)
    renderer.scale = 1.0
    guard let cgImage = renderer.cgImage else {
        fputs("Fehler beim Rendern von \(filename)\n", stderr)
        return
    }
    let rep = NSBitmapImageRep(cgImage: cgImage)
    guard let data = rep.representation(using: .png, properties: [:]) else { return }
    let url = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        .appendingPathComponent("docs/screenshots")
        .appendingPathComponent(filename)
    try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try? data.write(to: url)
    print("✔ Gespeichert:", url.path)
}

MainActor.assumeIsolated {
    save(EPGScreenshotView(), to: "epg-zeitstrahl.png")
    save(ChannelListScreenshotView(), to: "senderliste.png")
    save(InfoPanelTimeshiftScreenshotView(), to: "sendungsinfo-timeshift.png")
    save(MediathekScreenshotView(), to: "mediathek-suche.png")
}
