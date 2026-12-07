import CoreGraphics
import Testing
@testable import WheelDirection

@Test(arguments: [false, true], [false, true])
func reversesOnlyTheEnabledScrollType(mouse: Bool, trackpad: Bool) throws {
    for (unit, shouldReverse) in [(CGScrollEventUnit.line, mouse), (.pixel, trackpad)] {
        let event = try #require(CGEvent(
            scrollWheelEvent2Source: nil,
            units: unit,
            wheelCount: 2,
            wheel1: 3,
            wheel2: -2,
            wheel3: 0
        ))
        event.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: 1.25)
        let verticalLines = event.getIntegerValueField(.scrollWheelEventDeltaAxis1)
        let verticalPoints = event.getIntegerValueField(.scrollWheelEventPointDeltaAxis1)
        let horizontalLines = event.getIntegerValueField(.scrollWheelEventDeltaAxis2)
        let horizontalPoints = event.getIntegerValueField(.scrollWheelEventPointDeltaAxis2)
        let horizontalPrecise = event.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis2)
        let factor: Int64 = shouldReverse ? -1 : 1

        ScrollSettings(reverseMouse: mouse, reverseTrackpad: trackpad).apply(to: event)

        #expect(event.getIntegerValueField(.scrollWheelEventDeltaAxis1) == verticalLines * factor)
        #expect(event.getIntegerValueField(.scrollWheelEventPointDeltaAxis1) == verticalPoints * factor)
        #expect(event.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1) == 1.25 * Double(factor))
        #expect(event.getIntegerValueField(.scrollWheelEventDeltaAxis2) == horizontalLines)
        #expect(event.getIntegerValueField(.scrollWheelEventPointDeltaAxis2) == horizontalPoints)
        #expect(event.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis2) == horizontalPrecise)
    }
}
