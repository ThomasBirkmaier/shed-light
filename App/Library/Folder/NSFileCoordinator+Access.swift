import Foundation

/// How the app reads and changes files that iCloud watches.
nonisolated extension NSFileCoordinator {
    /// Reads a file while no other program changes it.
    ///
    /// The system fetches a file in iCloud Drive first, if it is not on the iPhone.
    ///
    /// - Parameters:
    ///   - file: The place of the file.
    ///   - work: Reads the file at the place that it gets.
    /// - Throws: The error of `work`, or that of the system if it does not let the app read.
    static func read(_ file: URL, _ work: (URL) throws -> Void) throws {
        var refusal: NSError?
        var result: Result<Void, any Error> = .success(())
        unsafe NSFileCoordinator().coordinate(readingItemAt: file, error: &refusal) { place in
            result = Result { try work(place) }
        }
        if let refusal: NSError {
            throw refusal
        }
        try result.get()
    }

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
