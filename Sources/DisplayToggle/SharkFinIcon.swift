import AppKit

/// Menu bar icon: Marian's shark fin over waves (Assets/shark-fin-source.png),
/// as a template image so it follows the menu bar's light/dark appearance.
enum SharkFinIcon {
    static let image: NSImage = {
        let size = NSSize(width: MenuBarIconData.width, height: MenuBarIconData.height)
        let image = NSImage(size: size)
        for data in [MenuBarIconData.png1x, MenuBarIconData.png2x] {
            if let rep = NSBitmapImageRep(data: data) {
                rep.size = size // points, so AppKit picks 1x or 2x per screen
                image.addRepresentation(rep)
            }
        }
        image.isTemplate = true
        image.accessibilityDescription = "Displays"
        return image
    }()
}
