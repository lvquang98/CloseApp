import DeviceActivity
import SwiftUI

@main
struct TimeLimitReport: DeviceActivityReportExtension {
    var body: some DeviceActivityReportScene {
        TodayReportScene { config in
            TodayReportView(config: config)
        }
    }
}
