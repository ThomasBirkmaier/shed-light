/// The colors of all styles, each as three bytes for red, green and blue.
enum Palette: UInt32 {
    /// The line at the start of a bar.
    case barLine = 0x6F_7B_8E
    /// The number at the start of a bar.
    case barNumber = 0xDF_E6_F0
    /// The line at a beat.
    case beatLine = 0x2A_31_3C
    /// The number of a beat.
    case beatNumber = 0x97_A2_B4
    /// A long chain of kicks, which steps back behind the hands.
    case carpet = 0x43_70_8F
    /// The accent cymbals.
    case cymbals = 0xFF_CF_3D
    /// The field of the second and the fourth beat.
    case darkField = 0x12_16_1C
    /// The field of the third beat.
    case field = 0x19_1E_26
    /// The mark of a fill in the overview and over the fields.
    case fill = 0xFF_7A_59
    /// The field of the first beat.
    case firstField = 0x22_28_33
    /// The floor tom.
    case floorTom = 0xEA_5C_40
    /// The line that follows the hands.
    case handPath = 0x82_94_AD
    /// The high tom.
    case highTom = 0xFF_C0_8C
    /// The kick.
    case kick = 0x6F_AB_DB
    /// The low tom.
    case lowTom = 0xF2_7C_45
    /// The middle tom.
    case middleTom = 0xF9_9A_57
    /// What sounds right now, and the line that shows the time.
    case now = 0xFF_FF_FF
    /// The panel behind a fill.
    case panel = 0x1C_22_2C
    /// The light on the beat that is played; it is drawn with little opacity.
    case playedBeat = 0xD7_E6_FF
    /// The field of the beat that is played.
    case playedField = 0x39_42_4F
    /// The lines that keep time: hi-hat and ride.
    case quiet = 0xC4_AD_5E
    /// The snare.
    case snare = 0xF1_E9_E2
    /// The lines at the height of the snare and of the hi-hat in a score.
    case staffLine = 0x34_3C_48
    /// The stage behind every row.
    case stage = 0x0F_12_17

    /// The color for drawing.
    var tint: Tint { Tint(rgb: rawValue) }
}
