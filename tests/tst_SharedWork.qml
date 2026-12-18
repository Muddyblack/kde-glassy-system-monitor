import QtQuick
import QtTest
import "../package/contents/ui" as Ui
import "../package/contents/ui/Coverage.js" as Coverage
import "../package/contents/ui/diagram" as Diagrams
import "../package/contents/ui/studio" as Studio

TestCase {
    name: "SharedWork"
    when: windowShown
    visible: true

    Component {
        id: monitor
        Ui.MonitorCore {
            live: false
            onScreen: true
            cfg: ({
                    sections: "cpu",
                    historySize: 12,
                    smoothScroll: true,
                    targetFps: 24
                })
        }
    }

    Component {
        id: chart
        Diagrams.Diagram {
            width: 200
            height: 100
            onScreen: false
            renderer: "canvas"
        }
    }

    Component {
        id: tile
        Studio.TilePreview {
            width: 160
            height: 100
            kind: "line"
        }
    }

    function test_canvasTilePreview() {
        const preview = createTemporaryObject(tile, this, {
            visible: false
        });
        const diagram = preview.children.find(child => child instanceof Diagrams.Diagram);
        verify(!!diagram);
        diagram.renderer = "canvas";
        verify(!diagram.onScreen);
        preview.visible = true;
        tryCompare(diagram, "onScreen", true, 500);
        compare(diagram.renderSeries.length, 2);
        preview.visible = false;
        verify(!diagram.onScreen);
    }

    function test_tiledWindows() {
        const bounds = Qt.rect(-200, 0, 200, 100);
        const left = Qt.rect(-300, -100, 200, 300);
        verify(!Coverage.covered(bounds, [left, Qt.rect(-99, 0, 100, 100)]));
        verify(Coverage.covered(bounds, [left, Qt.rect(-100, 0, 100, 100)]));
        verify(!Coverage.covered(bounds, [Qt.rect(0, 0, 200, 100)]));
    }

    function test_clockHandoff() {
        const peers = [];
        for (let i = 0; i < 4; ++i) {
            const peer = createTemporaryObject(monitor, this);
            peer.applyCpuSample(5, []);
            peers.push(peer);
        }
        compare(peers.filter(p => p.drivesScroll).length, 1);
        const first = peers.find(p => p.drivesScroll);
        first.onScreen = false;
        first.applyCpuSample(25, []);
        compare(first.cpuHistory[1], 25);
        compare(peers.filter(p => p.drivesScroll).length, 1);
        verify(!first.drivesScroll);
        first.cfg = {
            sections: "cpu",
            smoothScroll: true,
            targetFps: 15
        };
        first.onScreen = true;
        compare(peers.filter(p => p.drivesScroll).length, 2);
    }

    function test_removedLeader() {
        const a = createTemporaryObject(monitor, this);
        const b = createTemporaryObject(monitor, this);
        a.applyCpuSample(7, []);
        b.applyCpuSample(8, []);
        verify(a.drivesScroll);
        verify(!b.drivesScroll);
        a.destroy();
        tryCompare(b, "drivesScroll", true);
        tryVerify(() => b.scrollTick > 0);
        b.onScreen = false;
        const tick = b.scrollTick;
        wait(100);
        compare(b.scrollTick, tick);
    }

    function test_reuseAndResume() {
        const d = createTemporaryObject(chart, this);
        d.series = [
            {
                values: [1, 2]
            }
        ];
        d.sampleSerial++;
        wait(10);
        compare(d.renderSeries.length, 0);
        d.onScreen = true;
        compare(d.renderSeries[0].values[1], 2);
        const serial = d.renderSerial;
        d.series = [
            {
                values: [1, 2]
            }
        ];
        d.sampleSerial++;
        wait(10);
        compare(d.renderSerial, serial + 1);
        d.series = [
            {
                values: [2, 3]
            }
        ];
        d.series = [
            {
                values: [2, 4]
            }
        ];
        d.sampleSerial++;
        compare(d.renderSerial, serial + 2);
        tryVerify(() => d.renderSeries[0].values[1] === 4);
    }
}
