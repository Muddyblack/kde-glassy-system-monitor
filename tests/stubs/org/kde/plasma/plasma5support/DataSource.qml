import QtQml

QtObject {
    property string engine: ""
    property var connectedSources: []
    signal newData(string source, var data)

    function connectSource(source) {
        connectedSources = connectedSources.concat([source]);
    }
    function disconnectSource(source) {
        connectedSources = connectedSources.filter(value => value !== source);
    }
}
