import QtQuick
import "Groups.js" as Groups

QtObject {
    id: group
    required property var member
    required property string key
    property var scope: null
    property bool enabled: true
    property var members: []
    readonly property var leader: members[0] || null
    property bool ready: false

    onEnabledChanged: if (ready)
        Groups.update(group)
    onKeyChanged: if (ready)
        Groups.update(group)
    onScopeChanged: if (ready)
        Groups.update(group)
    Component.onCompleted: {
        ready = true;
        Groups.update(group);
    }
    Component.onDestruction: {
        ready = false;
        Groups.leave(group);
    }
}
