import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import "network" as Network
import "Coverage.js" as Coverage
import "Sections.js" as Sections

// Plasma host: hands KConfig, the executable engine and the theme to the
// shared MonitorCore, and shows MonitorView (desktop) or the pill (panel).
PlasmoidItem {
    id: root

    readonly property bool isInPanel: plasmoid.configuration.panelMode || [PlasmaCore.Types.TopEdge, PlasmaCore.Types.BottomEdge, PlasmaCore.Types.LeftEdge, PlasmaCore.Types.RightEdge].indexOf(Plasmoid.location) !== -1
    property bool fullShown: false
    SharedGroup {
        id: desktops
        member: root
        key: "desktop-windows"
        enabled: !root.isInPanel
    }
    Loader {
        id: taskLoader
        active: desktops.leader === root
        source: "DesktopWindows.qml"
    }
    readonly property var localWindows: taskLoader.item
    readonly property var desktopWindows: desktops.leader ? desktops.leader.localWindows : null
    readonly property bool covered: {
        const windows = root.desktopWindows;
        const win = root.Window.window;
        if (!win || !windows || windows.showingDesktop || root.arranging || !windows.regions.length)
            return false;
        // Observe the desktop layout's parent offsets as well as the applet.
        let x = win.x, y = win.y;
        for (let item = root; item; item = item.parent) {
            x += item.x;
            y += item.y;
        }
        return Coverage.covered(Qt.rect(x, y, root.width, root.height), windows.regions);
    }
    // The hover card lives in Plasma's tooltip window while it is open.
    readonly property bool hoverShown: !!hoverCard.Window.window && hoverCard.Window.window.visible

    // Hovering the pill shows the card as its tooltip; a click opens it as
    // the popup, which stays until closed.
    toolTipItem: isInPanel && plasmoid.configuration.panelHoverCard ? hoverCard : null
    // Not a child of the applet: the tooltip window takes it when it opens.
    property Item hoverCard: MonitorView {
        monitor: core
        cfg: plasmoid.configuration
        width: preferredWidth
        height: preferredHeight
        implicitWidth: preferredWidth
        implicitHeight: preferredHeight
        Layout.minimumWidth: preferredWidth
        Layout.minimumHeight: preferredHeight
        Layout.preferredWidth: preferredWidth
        Layout.preferredHeight: preferredHeight
    }

    preferredRepresentation: isInPanel ? compactRepresentation : fullRepresentation

    // Right-click › Arrange sections: drag and resize them on the desktop.
    property bool arranging: false
    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: root.arranging ? "Stop arranging" : "Arrange sections"
            icon.name: "transform-move"
            visible: !root.isInPanel
            onTriggered: root.arranging = !root.arranging
        }
    ]
    // Plasma's own blur behind glass, when asked for; otherwise no frame.
    Plasmoid.backgroundHints: plasmoid.configuration.compositorGlass && ["glass", "liquid"].indexOf(plasmoid.configuration.surfaceStyle) !== -1 ? "TranslucentBackground" : "NoBackground"

    // The desktop wallpaper is a separate scene item, safe for glass to
    // sample; panel popups live in another window and get none.
    readonly property Item desktopWallpaper: {
        if (isInPanel)
            return null;
        for (let item = root.parent; item; item = item.parent)
            if (item instanceof ContainmentItem)
                return item.wallpaper;
        return null;
    }

    MonitorCore {
        id: core
        cfg: plasmoid.configuration
        commandSourceComponent: Component {
            PlasmaCommandSource {}
        }
        writeConfig: (key, value) => plasmoid.configuration[key] = value
        onScreen: (root.fullShown && !root.covered) || (root.isInPanel && root.hoverShown)
        active: root.visible
        inPanel: root.isInPanel
        systemAccent: Kirigami.Theme.highlightColor
        systemTextColor: Kirigami.Theme.textColor
    }

    compactRepresentation: CompactRepresentation {
        monitor: core
        cfg: plasmoid.configuration
        inPanel: root.isInPanel
        vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        // Across a horizontal panel the pill sets the width; down a vertical
        // one, the height.
        Layout.minimumWidth: vertical ? -1 : implicitWidth
        Layout.preferredWidth: vertical ? -1 : implicitWidth
        Layout.minimumHeight: vertical ? implicitHeight : -1
        Layout.preferredHeight: vertical ? implicitHeight : -1
        onActivated: root.expanded = !root.expanded
    }

    fullRepresentation: MonitorView {
        id: view
        monitor: core
        cfg: plasmoid.configuration
        backdrop: root.desktopWallpaper
        arranging: root.arranging && !root.isInPanel
        offerDone: true
        onArrangeDone: root.arranging = false
        onManualRequested: positions => {
            plasmoid.configuration.sectionPositions = positions;
            plasmoid.configuration.layoutMode = "manual";
        }
        onSectionMoved: (id, place) => plasmoid.configuration.sectionPositions = Sections.position(plasmoid.configuration.sectionPositions, id, place)
        // Plasma never sizes the card below what its sections need.
        Layout.minimumWidth: minimumWidth
        Layout.minimumHeight: minimumHeight
        // The desktop grows a widget to its preferred size whenever that hint
        // changes (it does on every load), overriding the size the user gave
        // it. There the preferred size is just the minimum; the popup keeps
        // the roomier one.
        Layout.preferredWidth: root.isInPanel ? preferredWidth : minimumWidth
        Layout.preferredHeight: root.isInPanel ? preferredHeight : minimumHeight
        // In a panel this is created on first expand and then only hidden, so
        // visibility, not existence, says whether anything is worth drawing.
        onVisibleChanged: root.fullShown = visible
        Component.onCompleted: root.fullShown = visible
        Component.onDestruction: root.fullShown = false
    }

    // The network window: a normal top-level window (own taskbar entry),
    // created when the network section's "window" link is clicked and
    // destroyed when it closes. The service outlives it: it keeps the saved
    // state and records traffic in the background while a network reading is shown.
    Network.NetworkService {
        id: networkService
        commandSourceComponent: Component {
            PlasmaCommandSource {}
        }
        windowOpen: networkWindow.active
        featureActive: core.showNetworkSpeed
        pillActive: core.showNetApps
    }
    Binding {
        target: core
        property: "netApps"
        value: networkService.pillApps
    }
    function openNetworkWindow() {
        if (networkWindow.item) {
            networkWindow.item.show();
            networkWindow.item.raise();
            networkWindow.item.requestActivate();
            return;
        }
        networkWindow.active = true;
    }
    Connections {
        target: core
        function onNetworkWindowRequested() {
            root.openNetworkWindow();
        }
    }
    Loader {
        id: networkWindow
        active: false
        sourceComponent: Network.NetworkWindow {
            visible: true
            service: networkService
            onClosing: Qt.callLater(() => networkWindow.active = false)
        }
    }
}
