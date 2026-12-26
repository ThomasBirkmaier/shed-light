/// The colors of all styles, each on a light and on a dark ground.
///
/// Only the drums have a color. Everything else is gray, so that the eye finds the hits.
enum Palette {
    // The numbers are the colors themselves.
    // swiftlint:disable no_magic_numbers

    /// The line at the start of a bar.
    static let barLine: Tint = .init(light: 0xB5_B5_B5, dark: 0x56_56_56)
    /// The line at a beat.
    static let beatLine: Tint = .init(light: 0xE6_E6_E6, dark: 0x1C_1C_1C)
    /// A long chain of kicks, which steps back behind the hands.
    static let carpet: Tint = .init(light: 0x8F_B4_D2, dark: 0x43_70_8F)
    /// The accent cymbals.
    static let cymbals: Tint = .init(light: 0xC2_8A_00, dark: 0xFF_CF_3D)
    /// The field of the second and the fourth beat.
    static let darkField: Tint = .init(light: 0xF2_F2_F2, dark: 0x0F_0F_0F)
    /// The field of the third beat.
    static let field: Tint = .init(light: 0xEC_EC_EC, dark: 0x17_17_17)
    /// The field of the first beat.
    static let firstField: Tint = .init(light: 0xE3_E3_E3, dark: 0x22_22_22)
    /// The ground of a fill in the picture of the whole song.
    static let fillField: Tint = .init(light: 0xDE_DE_DE, dark: 0x28_28_28)
    /// The floor tom.
    static let floorTom: Tint = .init(light: 0xC4_3D_22, dark: 0xEA_5C_40)
    /// The line that follows the hands.
    static let handPath: Tint = .init(light: 0x9A_A6_B6, dark: 0x82_94_AD)
    /// The thin line on which a finger marks bars.
    static let hairline: Tint = .init(light: 0xDA_DA_DA, dark: 0x2C_2C_2C)
    /// The high tom.
    static let highTom: Tint = .init(light: 0xD9_90_1F, dark: 0xFF_C0_8C)
    /// A hit while it sounds.
    static let hit: Tint = .init(light: 0x11_11_11, dark: 0xFF_FF_FF)
    /// What a drummer reads first beside the hits.
    static let ink: Tint = .init(light: 0x22_22_22, dark: 0xE6_E6_E6)
    /// The kick.
    static let kick: Tint = .init(light: 0x2F_7D_BD, dark: 0x6F_AB_DB)
    /// The low tom.
    static let lowTom: Tint = .init(light: 0xD9_60_1F, dark: 0xF2_7C_45)
    /// The thin lines at the bars in the picture of the whole song, which lie on several grounds.
    static let measureLine: Tint = .init(light: 0x00_00_00, dark: 0xFF_FF_FF).opacity(0.13)
    /// The middle tom.
    static let middleTom: Tint = .init(light: 0xE0_7B_1D, dark: 0xF9_9A_57)
    /// What a drummer reads only at times.
    static let mutedInk: Tint = .init(light: 0x76_76_76, dark: 0x7D_7D_7D)
    /// The signs of the app: the stick at the time that plays and the line above the bars that repeat.
    static let now: Tint = .init(light: 0x11_11_11, dark: 0xF3_F3_F3)
    /// The ground of a fill and of a bar that hides its hits.
    static let panel: Tint = .init(light: 0xEF_EF_EF, dark: 0x15_15_15)
    /// The field of the beat that is played.
    static let playedField: Tint = .init(light: 0xD2_D2_D2, dark: 0x38_38_38)
    /// The lines that keep time: hi-hat and ride.
    static let quiet: Tint = .init(light: 0x8F_7A_22, dark: 0xC4_AD_5E)
    /// The snare.
    static let snare: Tint = .init(light: 0x3C_46_54, dark: 0xF1_E9_E2)
    /// The lines at the height of the snare and of the hi-hat in a score.
    static let staffLine: Tint = .init(light: 0xD6_D6_D6, dark: 0x2E_2E_2E)
    /// The stage behind every row.
    static let stage: Tint = .init(light: 0xF8_F8_F8, dark: 0x06_06_06)

    // swiftlint:enable no_magic_numbers
}
