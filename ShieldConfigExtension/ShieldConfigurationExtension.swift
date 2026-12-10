import UIKit
import ManagedSettings
import ManagedSettingsUI
import TimeLimitCore

/// Màn chặn B3: nền tối, đồng hồ cam, một nút "Đóng".
final class ShieldConfigurationExtension: ShieldConfigurationDataSource {
    override func configuration(shielding application: Application) -> ShieldConfiguration {
        make(name: application.localizedDisplayName, minutes: minutes(app: application.token))
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        let m = minutes(app: application.token) ?? minutes(category: category.token)
        return make(name: application.localizedDisplayName ?? category.localizedDisplayName, minutes: m)
    }

    private func minutes(app token: ApplicationToken?) -> Int? {
        guard let token else { return nil }
        return LimitStore(directory: AppGroup.directory).load()
            .first { $0.kind == .app && TokenCodec.app($0.tokenData) == token }?.minutesPerDay
    }

    private func minutes(category token: ActivityCategoryToken?) -> Int? {
        guard let token else { return nil }
        return LimitStore(directory: AppGroup.directory).load()
            .first { $0.kind == .category && TokenCodec.category($0.tokenData) == token }?.minutesPerDay
    }

    private func make(name: String?, minutes: Int?) -> ShieldConfiguration {
        let copy = ShieldCopy.make(appName: name, minutesPerDay: minutes)
        let accent = UIColor(red: 0xF5 / 255, green: 0xA5 / 255, blue: 0x24 / 255, alpha: 1)
        let icon = UIImage(systemName: "timer")?.withTintColor(accent, renderingMode: .alwaysOriginal)
        return ShieldConfiguration(
            backgroundBlurStyle: nil,
            backgroundColor: UIColor(red: 0x0E / 255, green: 0x0F / 255, blue: 0x11 / 255, alpha: 1),
            icon: icon,
            title: .init(text: copy.title, color: UIColor(red: 0xF2 / 255, green: 0xF3 / 255, blue: 0xF4 / 255, alpha: 1)),
            subtitle: .init(text: copy.subtitle, color: UIColor(red: 0xA0 / 255, green: 0xA6 / 255, blue: 0xAD / 255, alpha: 1)),
            primaryButtonLabel: .init(text: copy.button, color: UIColor(red: 0x1A / 255, green: 0x12 / 255, blue: 0x00, alpha: 1)),
            primaryButtonBackgroundColor: accent,
            secondaryButtonLabel: nil
        )
    }
}
