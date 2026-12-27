import Foundation

extension SoundOutline {
    /// Listens to a recording piece by piece, because all of its samples together need much memory.
    ///
    /// - Parameter file: A file in any format that the iPhone can play.
    /// - Returns: The outline.
    /// - Throws: The error of the system if it cannot read the file.
    @concurrent
    nonisolated static func read(_ file: URL) async throws -> Self {
        var outline: Self = .init()
        try AudioFileReader.readPieces(of: file) { left, right in outline.append(left: left, right: right) }
        return outline
    }
}
