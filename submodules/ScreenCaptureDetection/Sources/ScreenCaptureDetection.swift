import Foundation
import SwiftSignalKit
import UIKit

public enum ScreenCaptureEvent {
    case still
    case video
}

public func screenCaptureEvents() -> Signal<ScreenCaptureEvent, NoError> {
    return .never()
}

public final class ScreenCaptureDetectionManager {
    public var isRecordingActive = false

    public init(check: @escaping () -> Bool) {
        let _ = check
    }
}
