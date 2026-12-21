import Foundation

/// Belegung der vier Richtungstasten im Live-Bild (ohne Einblendung).
///
/// Oben öffnet die Senderliste, unten die Programmübersicht, links/rechts wechseln den Sender.
/// Beim zeitversetzten Schauen spulen links/rechts stattdessen, und „Zurück“ führt zum Live-Bild.
public enum LiveKeyMap {
    public enum Direction: Sendable {
        case up, down, left, right
    }

    public enum Action: Equatable, Sendable {
        case channelList
        case programGuide
        /// Senderwechsel: +1 nächster, −1 voriger Sender.
        case channelStep(Int)
        case seek(forward: Bool)
    }

    public enum BackAction: Equatable, Sendable {
        case channelList
        case goLive
    }

    /// „Zurück“ im Live-Bild: zeitversetzt zuerst zurück zum Live-Bild, sonst die Senderliste.
    public static func backAction(timeshifted: Bool) -> BackAction {
        timeshifted ? .goLive : .channelList
    }

    /// - Parameter timeshifted: Wiedergabe läuft aus dem Puffer oder ist angehalten.
    public static func action(for direction: Direction, timeshifted: Bool) -> Action {
        switch direction {
        case .up: return .channelList
        case .down: return .programGuide
        case .left: return timeshifted ? .seek(forward: false) : .channelStep(-1)
        case .right: return timeshifted ? .seek(forward: true) : .channelStep(1)
        }
    }
}
