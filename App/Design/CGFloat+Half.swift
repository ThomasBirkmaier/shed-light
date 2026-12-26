import CoreFoundation

extension CGFloat {
    /// Half of the value.
    nonisolated var half: Self { self / 2 } // swiftlint:disable:this no_magic_numbers - The name says it.
}
