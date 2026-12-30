import Testing

@testable import ShedLight

/// Checks that work on the same files or on the same screen does not mix.
@Suite("Jobs in a row")
struct JobQueueTests {
    @Test("starts a job only after the one before, also if that one has to wait")
    func runsOneAfterTheOther() async {
        let queue: JobQueue = .init()
        var steps: [String] = []
        let jobs: [Task<Void, Never>] = ["first", "second"].map { name in
            .immediate {
                await queue.run {
                    steps.append("\(name) starts")
                    for _: Int in 0..<10 {
                        await Task.yield()
                    }
                    steps.append("\(name) ends")
                }
            }
        }
        for job: Task<Void, Never> in jobs {
            await job.value
        }

        #expect(steps == ["first starts", "first ends", "second starts", "second ends"])
        #expect(!queue.isBusy)
    }
}
