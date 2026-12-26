/// Something in the audio engine that others made and whose license asks for a notice.
public struct ThirdPartyComponent: Hashable, Sendable {
    /// Everything that the audio engine contains; the app has to show it.
    public static let all: [Self] = [
        Self(
            name: "Signalsmith Stretch",
            version: "1.4.0",
            copyright: "Copyright (c) 2022 Geraint Luff / Signalsmith Audio Ltd."
        ),
        Self(name: "Signalsmith Linear", version: "0.6.4", copyright: "Copyright (c) 2025 Signalsmith Audio")
    ]

    private static let terms: String = """
        Permission is hereby granted, free of charge, to any person obtaining a copy
        of this software and associated documentation files (the "Software"), to deal
        in the Software without restriction, including without limitation the rights
        to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
        copies of the Software, and to permit persons to whom the Software is
        furnished to do so, subject to the following conditions:

        The above copyright notice and this permission notice shall be included in all
        copies or substantial portions of the Software.

        THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
        IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
        FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
        AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
        LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
        OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
        SOFTWARE.
        """

    /// What it is called.
    public let name: String
    /// The version that the audio engine contains.
    public let version: String
    /// The license with the copyright, word for word.
    public let license: String

    private init(name: String, version: String, copyright: String) {
        self.name = name
        self.version = version
        license = "MIT License\n\n\(copyright)\n\n\(Self.terms)"
    }
}
