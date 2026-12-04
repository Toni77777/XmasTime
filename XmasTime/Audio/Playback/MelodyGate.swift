/// When the phrase sounding must stop: on a falling edge of the snow being shown or of the hourly switch, and only then.
nonisolated struct MelodyGate {
    private var shown = false
    private var switchedOn = false

    /// Takes the new state; true when the snow stopped being shown or the switch was turned off since the last update.
    mutating func update(shown: Bool, switchedOn: Bool) -> Bool {
        let falling = (self.shown && !shown) || (self.switchedOn && !switchedOn)
        self.shown = shown
        self.switchedOn = switchedOn
        return falling
    }
}
