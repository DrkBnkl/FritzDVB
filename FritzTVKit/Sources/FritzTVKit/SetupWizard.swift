import Foundation

/// Ablauf des Einrichtungsassistenten: feste Schrittfolge mit Vor und Zurück.
public struct SetupWizard: Equatable, Sendable {
    public enum Step: Int, CaseIterable, Sendable {
        case welcome
        case connection
        case options
        case controls
        case done
    }

    public private(set) var step: Step

    public init(step: Step = .welcome) {
        self.step = step
    }

    public var isFirst: Bool { step == Step.allCases.first }
    public var isLast: Bool { step == Step.allCases.last }

    /// Zum nächsten Schritt; am Ende bleibt der letzte Schritt stehen.
    public mutating func advance() {
        if let next = Step(rawValue: step.rawValue + 1) { step = next }
    }

    /// Zum vorigen Schritt; am Anfang bleibt der erste Schritt stehen.
    public mutating func goBack() {
        if let previous = Step(rawValue: step.rawValue - 1) { step = previous }
    }

    /// Der Assistent startet von selbst nur bei einer frischen Installation: noch nicht
    /// abgeschlossen und noch kein Sender gesehen (bestehende Installationen bleiben unberührt).
    public static func isNeeded(completed: Bool, hasWatchedBefore: Bool) -> Bool {
        !completed && !hasWatchedBefore
    }
}
