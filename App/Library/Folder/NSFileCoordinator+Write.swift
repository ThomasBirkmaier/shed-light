import Foundation

/// How the app changes files that iCloud watches.
nonisolated extension NSFileCoordinator {
    /// Writes a file while iCloud waits, so that it never sends half of the file.
    ///
    /// - Parameters:
    ///   - file: The place of the file.
    ///   - work: Writes the file to the place that it gets.
    /// - Throws: The error of `work`, or that of the system if it does not let the app write.
    static func write(to file: URL, _ work: (URL) throws -> Void) throws {
        var refusal: NSError?
        var result: Result<Void, any Error> = .success(())
        unsafe NSFileCoordinator().coordinate(writingItemAt: file, error: &refusal) { place in
            result = Result { try work(place) }
        }
        if let refusal: NSError {
            throw refusal
        }
        try result.get()
    }
}
