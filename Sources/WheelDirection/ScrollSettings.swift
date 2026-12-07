import CoreGraphics

struct ScrollSettings {
    var reverseMouse = true
    var reverseTrackpad = false

    func apply(to event: CGEvent) {
        let isContinuous = event.getIntegerValueField(.scrollWheelEventIsContinuous) != 0
        guard isContinuous ? reverseTrackpad : reverseMouse else { return }

        let lines = event.getIntegerValueField(.scrollWheelEventDeltaAxis1)
        let points = event.getIntegerValueField(.scrollWheelEventPointDeltaAxis1)
        let preciseDelta = event.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1)

        event.setIntegerValueField(.scrollWheelEventDeltaAxis1, value: -lines)
        event.setIntegerValueField(.scrollWheelEventPointDeltaAxis1, value: -points)
        event.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: -preciseDelta)
    }
}
