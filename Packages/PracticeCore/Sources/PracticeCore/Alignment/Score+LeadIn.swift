extension Score {
    /// Returns the score behind empty bars of the given length in ticks.
    func behind(_ leadIn: Int) -> Self {
        guard leadIn > 0 else {
            return self
        }
        let bars: LeadIn = .init(of: self)
        let tempoChanges: [TempoChange] = tempoMap.changes.map { change in
            TempoChange(
                position: change.position.advanced(by: leadIn),
                microsecondsPerQuarter: change.microsecondsPerQuarter
            )
        }
        let laterMeters: [MeterChange] = meterChanges.map { change in
            MeterChange(position: change.position.advanced(by: leadIn), timeSignature: change.timeSignature)
        }
        return Self(
            notes: notes.map { note in
                DrumNote(
                    position: note.position.advanced(by: leadIn),
                    instrument: note.instrument,
                    velocity: note.velocity
                )
            },
            tempoChanges: [bars.tempo] + tempoChanges,
            meterChanges: [MeterChange(position: .zero, timeSignature: bars.timeSignature)] + laterMeters,
            markers: markers.map { marker in
                Marker(position: marker.position.advanced(by: leadIn), name: marker.name)
            },
            source: source
        )
    }
}
