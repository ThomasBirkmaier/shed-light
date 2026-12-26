import Observation

/// Runs jobs one after the other in the order in which they come.
///
/// Files and taps come at any time, also while the app still works on the ones before.
@Observable
final class JobQueue {
    /// The number of jobs that are not finished.
    private var openJobs: Int = 0
    /// The end of the newest job.
    @ObservationIgnored private var last: Task<Void, Never>?

    /// Tells whether a job waits or runs.
    var isBusy: Bool { openJobs > 0 }

    /// Waits for all jobs before this one, runs it and waits for its end.
    func run(_ job: @escaping () async -> Void) async {
        let before: Task<Void, Never>? = last
        let task: Task<Void, Never> = .init {
            await before?.value
            await job()
        }
        last = task
        openJobs += 1
        await task.value
        openJobs -= 1
    }
}
