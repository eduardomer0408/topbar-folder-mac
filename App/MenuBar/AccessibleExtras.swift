import AppKit

final class AccessibleExtras {
    struct Entry {
        let item: MenuBarItem
        let element: AXUIElement
    }
    var elements: [CGWindowID: AXUIElement] = [:]
    private let queue = DispatchQueue(label: "local.cajon.drawer.extras")
    private var ids: [AXUIElement: CGWindowID] = [:]
    private var nextID: CGWindowID = 1

    func read(_ completion: @escaping ([Entry]) -> Void) {
        let apps = NSWorkspace.shared.runningApplications
        queue.async {
            var entries = [Entry]()
            var currentIDs = [AXUIElement: CGWindowID]()
            for app in apps where app.processIdentifier != getpid() {
                let application = AXUIElementCreateApplication(app.processIdentifier)
                AXUIElementSetMessagingTimeout(application, 0.15)
                guard let menu: AXUIElement = application.attribute("AXExtrasMenuBar"),
                      let children: [AXUIElement] = menu.attribute(kAXChildrenAttribute) else { continue }
                for child in children {
                    guard let point = child.pointAttribute(kAXPositionAttribute),
                          let size = child.sizeAttribute(kAXSizeAttribute),
                          point.x.isFinite, size.width > 0, size.height > 0,
                          currentIDs[child] == nil else { continue }
                    let id = self.ids[child] ?? self.nextID
                    if self.ids[child] == nil { self.nextID += 1 }
                    currentIDs[child] = id
                    let label: String? = child.attribute(kAXDescriptionAttribute)
                    let owner = MenuBarItem.Owner(pid: app.processIdentifier, bundleID: app.bundleIdentifier,
                        appName: app.localizedName ?? label ?? "Icono", label: label, identifier: child.attribute("AXIdentifier"))
                    let item = MenuBarItem(windowID: id, frame: CGRect(origin: point, size: size), owner: owner)
                    entries.append(Entry(item: item, element: child))
                }
            }
            self.ids = currentIDs
            let sorted = entries.sorted { $0.item.frame.midX < $1.item.frame.midX }
            DispatchQueue.main.async { completion(sorted) }
        }
    }
}
