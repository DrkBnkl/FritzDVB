import Foundation

/// Erkennt, ob bei einem Live-Stream wirklich Ton läuft und wann er abreißt.
///
/// Die Wiedergabezeit von libVLC taugt dafür allein nicht: Bei DVB-Radio bleibt sie je nach Strom
/// dauerhaft 0, obwohl Ton läuft. Maßgeblich sind daher die abgespielten Tonpuffer; eine laufende
/// Wiedergabezeit zählt weiterhin ebenfalls als Fortschritt.
public struct AudioProgress: Sendable {
    private var time = 0
    private var playedBuffers = 0
    private var lastAdvance: Date

    public init(startedAt: Date) {
        lastAdvance = startedAt
    }

    /// Seit dem Verbinden ist Ton gelaufen.
    public var hasAudio: Bool { playedBuffers > 0 || time > 0 }

    /// Übernimmt den aktuellen Stand der Wiedergabe.
    public mutating func update(time: Int, playedBuffers: Int, now: Date) {
        guard time != self.time || playedBuffers != self.playedBuffers else { return }
        self.time = time
        self.playedBuffers = playedBuffers
        lastAdvance = now
    }

    /// Sekunden, seit denen die Wiedergabe nicht weiterläuft.
    public func stalledSeconds(now: Date) -> TimeInterval {
        now.timeIntervalSince(lastAdvance)
    }
}
