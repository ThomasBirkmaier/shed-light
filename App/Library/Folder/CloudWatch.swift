import Foundation

/// Tells which files stand in the folder of the app in iCloud Drive, now and after each change.
final class CloudWatch {
    /// The search of the system, which also finds files that are not on the iPhone yet.
    private let query: NSMetadataQuery = .init()

    /// The places of all files that the system knows of.
    private var places: [URL] {
        query.disableUpdates()
        defer { query.enableUpdates() }
        return query.results.compactMap { result in
            (result as? NSMetadataItem)?.value(forAttribute: NSMetadataItemURLKey) as? URL
        }
    }

    /// Prepares the search for all files in the folder.
    init() {
        query.searchScopes = [NSMetadataQueryUbiquitousDocumentsScope]
        query.predicate = NSPredicate(format: "%K LIKE '*'", NSMetadataItemFSNameKey)
    }

    /// Hands out the places of all files, and again after each change, until the task is cancelled.
    ///
    /// - Parameter use: Takes the places. Changes that come while it works lead to one more call after it.
    func follow(_ use: ([URL]) async -> Void) async {
        let (changes, change): (AsyncStream<Void>, AsyncStream<Void>.Continuation) = AsyncStream.makeStream(
            bufferingPolicy: .bufferingNewest(1)
        )
        let center: NotificationCenter = .default
        let names: [Notification.Name] = [.NSMetadataQueryDidFinishGathering, .NSMetadataQueryDidUpdate]
        let observers: [any NSObjectProtocol] = names.map { name in
            center.addObserver(forName: name, object: query, queue: nil) { _ in change.yield() }
        }
        query.start()
        for await _: Void in changes {
            await use(places)
        }
        query.stop()
        for observer: any NSObjectProtocol in observers {
            center.removeObserver(observer)
        }
    }
}
