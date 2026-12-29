import Foundation
import Testing

/// Compressed files with a click after 0.1 s of silence, in the ways to say how much silence the encoder added.
///
/// The system leaves 13 ms of silence at the start of an MP3 file that does not say it. Nobody can know the right
/// length then, and it does no harm as long as both recordings of a song come from the same program.
///
/// The bytes are no recording: a program computed the click, a short wave of 2 kHz in 0.2 s of silence, and LAME or
/// ffmpeg encoded it with one channel and 44,100 samples per second.
nonisolated enum ClickFile: CaseIterable {
    /// An M4A file that names the added silence only in a comment, as iTunes does.
    case comment
    /// An M4A file that names the added silence only in its edit list.
    case editList
    /// An M4A file that names the added silence both in its edit list and in such a comment.
    case editListAndComment
    /// An MP3 file that starts with the tag of LAME, which names the length of the added silence.
    case lameTag

    /// The frame with the tag of LAME.
    private static let lameFrame: String = """
        //tQxAAAAAAAAAAAAAAAAAAAAAAASW5mbwAAAA8AAAAJAAAIKAAcHBwcHBwcHBwcHDg4ODg4ODg4ODg4VVVVVVVVVVVVVVVx
        cXFxcXFxcXFxcY6Ojo6Ojo6Ojo6OqqqqqqqqqqqqqqrHx8fHx8fHx8fHx+Pj4+Pj4+Pj4+Pj//////////////8AAAA4TEFN
        RTMuMTAxAaUAAAAALHEAABRAJAPMQgAAQAAACCgmJZoZAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA==
        """

    /// The frames with the sound.
    private static let soundFrames: String = """
        //tQxAADwAABpAAAACAAADSAAAAETEFNRTMuMTAxIChiZXRhIDMpVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVV
        VVZMxq9nhKx0T8JAYgwwM4c6eC8AdAMAMdHAwAAgDQN0BLAFY60WdbO/vh5BJWEgNQV8B3DnP4GwBAEwR7YWwegljCQchb4g
        6PRBODIbS3k7LmhFTnJ2dbcWwuD00FQpzTUcJDDQNA64x+E4MhtLeXN2n2eRWPKv1eo1BMnzTQuEch0OmBklf//7UsRdg8AA
        AaQAAAAgAAA0gAAABB8QGBWKOdOGgoIJznW5scfFKe8NXqCZTmmo4RyHQ4QImv/8MCjnYEMUEFPoe55ve+/TUNWTMaHs9lYo
        ImKUp/fvFfOwIYyQU+h7PW973xSkNWRGND2eysUEQAX97p/oO00QMYOlhlgpa/ZuFoe88GIkxjooyND4ycSkzLdMbMHARkxk
        B6wUAoEAUISzMXHJNB4tQx4BTDIOIFML0bYyAx0pVLopmYbALBhfgrpHKwGL+JwYAQH5gmAYmAkA//tSxKGDwAABpAAAACAA
        ADSAAAAED3//75+AtU0qjVqIq2lwS1rcwAHMQJCAqHxkUBsYBz7B2aRkQWIQoMEjACEzhJNORzMAkwUwNBNgoPGsvhx8ocfA
        G2qRmYYFB8zxRNUSyYrMiQzUlU0w/MsFxoBSqQeWNDtA5TvRboKqTEFNRTMuMTAxIChiZXRhIDMpqqqqqqqqqqqqqqqqqqqq
        qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqr/+1LE/4PAAAGkAAAAI4Y2D0Ke8AGq
        qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqkxBTUUzLjEwMSAoYmV0YSAzKaqq
        qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq
        qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqv/7UsTsgAzoZyYZvwABh4zeA7WwAaqqqqqqqqqq
        qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqTEFNRTMuMTAxIChiZXRhIDMpqqqqqqqqqqqq
        qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq
        qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq//tSxKGDwAABpAAAACAAADSAAAAEqqqqqqqqqqqqqqqqqqqq
        qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqpMQU1FMy4xMDEgKGJldGEgMymqqqqqqqqqqqqqqqqqqqqq
        qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq
        qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqr/+1LEoYPAAAGkAAAAIAAANIAAAASqqqqqqqqqqqqqqqqqqqqqqqqqqqqq
        qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqkxBTUUzLjEwMSAoYmV0YSAzKaqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq
        qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq
        qqqqqqqqqqqqqqqqqqqqqqqqqqqqqv/7UsShg8AAAaQAAAAgAAA0gAAABKqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq
        qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq
        qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq
        qqqqqqqqqqqqqqqqqqqq//tSxKGDwAABpAAAACAAADSAAAAEqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq
        qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq
        qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq
        qqqqqqqqqqo=
        """

    /// The M4A file.
    private static let container: String = """
        AAAAHGZ0eXBNNEEgAAACAE00QSBpc29taXNvMgAAAAhmcmVlAAAA9G1kYXTeAgBMYXZjNjIuMTEuMTAwAAIwQA4BGCAHARgg
        BwEYQAcBBJWkOw7vu+z7Pj+Z+D9P+w/739wODtcgFtv1vliBxXWX47AIlngISZhNDCAiZPB/Q+59wbHIMaTSogU5MZCARZ3B
        /k/X/nPW+1Oy9ibHzBmPM2VcBK5MAmTsGo6D+zCQhZYnjc9w7dZDQXSeJL+hzdakLd02zigXqwATZKIHYTETJgAA0TO4PwHr
        fZC84vFJscQQomY5AZEzSOpMzSYRZ0B/n/Wfn/WEZwFwp7tfsjjfYmj8wcABGOAHARggBwEYIAcBGCAHARggBwAAA7ptb292
        AAAAbG12aGQAAAAAAAAAAAAAAAAAAAPoAAAAyAABAAABAAAAAAAAAAAAAAAAAQAAAAAAAAAAAAAAAAAAAAEAAAAAAAAAAAAA
        AAAAAEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACAAACTXRyYWsAAABcdGtoZAAAAAMAAAAAAAAAAAAAAAEAAAAA
        AAAAyAAAAAAAAAAAAAAAAQEAAAAAAQAAAAAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAAAAACRlZHRz
        AAAAHGVsc3QAAAAAAAAAAQAAAMgAAAQAAAEAAAAAAcVtZGlhAAAAIG1kaGQAAAAAAAAAAAAAAAAAAKxEAAAmdFXEAAAAAAAt
        aGRscgAAAAAAAAAAc291bgAAAAAAAAAAAAAAAFNvdW5kSGFuZGxlcgAAAAFwbWluZgAAABBzbWhkAAAAAAAAAAAAAAAkZGlu
        ZgAAABxkcmVmAAAAAAAAAAEAAAAMdXJsIAAAAAEAAAE0c3RibAAAAGpzdHNkAAAAAAAAAAEAAABabXA0YQAAAAAAAAABAAAA
        AAAAAAAAAQAQAAAAAKxEAAAAAAA2ZXNkcwAAAAADgICAJQABAASAgIAXQBUAAAAAAH0AAAAhCgWAgIAFEghW5QAGgICAAQIA
        AAAgc3R0cwAAAAAAAAACAAAACQAABAAAAAABAAACdAAAABxzdHNjAAAAAAAAAAEAAAABAAAACgAAAAEAAAA8c3RzegAAAAAA
        AAAAAAAACgAAABUAAAAEAAAABAAAAAQAAAC3AAAABAAAAAQAAAAEAAAABAAAAAQAAAAUc3RjbwAAAAAAAAABAAAALAAAABpz
        Z3BkAQAAAHJvbGwAAAACAAAAAf//AAAAHHNiZ3AAAAAAcm9sbAAAAAEAAAAKAAAAAQAAAPl1ZHRhAAAA8W1ldGEAAAAAAAAA
        IWhkbHIAAAAAAAAAAG1kaXJhcHBsAAAAAAAAAAAAAAAAxGlsc3QAAAC8LS0tLQAAABxtZWFuAAAAAGNvbS5hcHBsZS5pVHVu
        ZXMAAAAUbmFtZQAAAABpVHVuU01QQgAAAIRkYXRhAAAAAQAAAAAgMDAwMDAwMDAgMDAwMDA0MDAgMDAwMDAxOEMgMDAwMDAw
        MDAwMDAwMjI3NCAwMDAwMDAwMCAwMDAwMDAwMCAwMDAwMDAwMCAwMDAwMDAwMCAwMDAwMDAwMCAwMDAwMDAwMCAwMDAwMDAw
        MCAwMDAwMDAwMA==
        """

    /// The name of the file.
    var name: String {
        switch self {
        case .lameTag:
            "Click.mp3"

        case .editListAndComment, .editList, .comment:
            "Click.m4a"
        }
    }

    /// Returns the bytes that a text stands for.
    private static func decode(_ text: String) throws -> Data {
        try #require(Data(base64Encoded: text, options: .ignoreUnknownCharacters))
    }

    /// Returns the M4A file with another name for one of its parts, so that readers skip this part.
    private static func container(hiding part: String) throws -> Data {
        var file: Data = try decode(container)
        let place: Range<Data.Index> = try #require(file.range(of: Data(part.utf8)))
        file.replaceSubrange(place, with: Data("free".utf8))
        return file
    }

    /// Returns the bytes of the file.
    func bytes() throws -> [UInt8] {
        let data: Data =
            switch self {
            case .lameTag:
                try Self.decode(Self.lameFrame) + Self.decode(Self.soundFrames)

            case .editListAndComment:
                try Self.decode(Self.container)

            case .editList:
                try Self.container(hiding: "----")

            case .comment:
                try Self.container(hiding: "edts")
            }
        return Array(data)
    }
}
