import Foundation

/// Navigation in einem Raster mit unterschiedlich langen Zeilen, dessen Elemente fortlaufend
/// nummeriert sind (Knopfreihen der Sendungsinfo).
public struct GridNavigation: Equatable, Sendable {
    /// Anzahl der Elemente je Zeile; leere Zeilen werden verworfen.
    public let rowLengths: [Int]

    public init(rowLengths: [Int]) {
        self.rowLengths = rowLengths.filter { $0 > 0 }
    }

    public var count: Int { rowLengths.reduce(0, +) }

    /// Zeile und Spalte eines fortlaufenden Index; `nil` außerhalb des Rasters.
    public func position(of index: Int) -> (row: Int, column: Int)? {
        guard index >= 0 else { return nil }
        var start = 0
        for (row, length) in rowLengths.enumerated() {
            if index < start + length { return (row, index - start) }
            start += length
        }
        return nil
    }

    /// Fortlaufender Index des ersten Elements einer Zeile.
    public func startIndex(ofRow row: Int) -> Int {
        rowLengths.prefix(max(row, 0)).reduce(0, +)
    }

    /// Index eine Zeile höher (`rowDelta` −1) oder tiefer (+1). Die Spalte bleibt erhalten und
    /// wird auf die Länge der Zielzeile begrenzt. `nil`, wenn es die Zielzeile nicht gibt.
    public func index(from index: Int, rowDelta: Int) -> Int? {
        guard let current = position(of: index) else { return nil }
        let targetRow = current.row + rowDelta
        guard rowLengths.indices.contains(targetRow) else { return nil }
        return startIndex(ofRow: targetRow) + min(current.column, rowLengths[targetRow] - 1)
    }

    /// Index ein Element nach links (−1) oder rechts (+1), begrenzt auf das Raster.
    public func index(from index: Int, step: Int) -> Int {
        min(max(index + step, 0), max(count - 1, 0))
    }
}
