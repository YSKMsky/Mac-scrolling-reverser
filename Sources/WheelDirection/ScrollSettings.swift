import CoreGraphics

struct ScrollSettings {
    var reverseMouse = true

    func apply(to event: CGEvent) {
        guard reverseMouse, event.type == .scrollWheel,
              event.getIntegerValueField(.scrollWheelEventIsContinuous) == 0 else { return }

        let lines = event.getIntegerValueField(.scrollWheelEventDeltaAxis1)
        let points = event.getIntegerValueField(.scrollWheelEventPointDeltaAxis1)
        let preciseDelta = event.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1)
        guard lines != 0 || points != 0 || preciseDelta != 0 else { return }

        event.setIntegerValueField(.scrollWheelEventDeltaAxis1, value: -lines)
        event.setIntegerValueField(.scrollWheelEventPointDeltaAxis1, value: -points)
        event.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: -preciseDelta)
    }
}
