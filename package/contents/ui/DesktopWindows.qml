import QtQuick
import org.kde.taskmanager as Tasks
import org.kde.kwindowsystem 1.0

// One task model for the desktop. Changes to titles and icons do not affect coverage.
Item {
    id: windows
    property var regions: []
    readonly property bool showingDesktop: KWindowSystem.showingDesktop

    Tasks.ActivityInfo {
        id: activities
    }
    Tasks.VirtualDesktopInfo {
        id: desktops
    }
    Tasks.TasksModel {
        id: tasks
        groupMode: Tasks.TasksModel.GroupDisabled
        filterMinimized: true
        filterHidden: true
        filterByVirtualDesktop: true
        virtualDesktop: desktops.currentDesktop
        filterByActivity: true
        activity: activities.currentActivity
    }
    Instantiator {
        id: entries
        model: tasks
        delegate: QtObject {
            required property var model
            readonly property rect bounds: model.IsWindow && !model.SkipTaskbar && model.Geometry ? model.Geometry : Qt.rect(0, 0, 0, 0)
            onBoundsChanged: Qt.callLater(windows.collect)
        }
        onObjectAdded: Qt.callLater(windows.collect)
        onObjectRemoved: Qt.callLater(windows.collect)
    }
    function collect() {
        const rects = [];
        for (let i = 0; i < entries.count; ++i) {
            const entry = entries.objectAt(i);
            if (entry && entry.bounds.width > 0 && entry.bounds.height > 0)
                rects.push(entry.bounds);
        }
        regions = rects;
    }
}
