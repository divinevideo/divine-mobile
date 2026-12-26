import SwiftUI
import WidgetKit

/// Everything the widget extension offers: the camera quick action, on iOS
/// 16.2 and later the camera and new-post Live Activities, and on iOS 18 and
/// later the camera control.
@main
struct DivineWidgetBundle: WidgetBundle {
    var body: some Widget {
        CameraQuickActionWidget()
        if #available(iOSApplicationExtension 16.2, *) {
            RecorderLiveActivity()
            PostLiveActivityWidget()
        }
        if #available(iOSApplicationExtension 18.0, *) {
            CameraQuickActionControl()
        }
    }
}
