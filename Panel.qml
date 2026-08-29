import QtQuick
import Quickshell
import qs.Commons
import qs.Ui

Panel {
  id: root
  moduleName: "io.github.kspringall.fleet-ssh"

  readonly property string group: String(settings.defaultGroup || "default")
  readonly property string launcherPath: {
    var path = String(Qt.resolvedUrl("bin/fleet-ssh"))
    return decodeURIComponent(path.replace(/^file:\/\//, ""))
  }

  function openFleet() {
    // xdg-terminal-exec respects the user's selected Omarchy terminal.
    Quickshell.execDetached(["xdg-terminal-exec", "-e", launcherPath, "toggle", group])
  }

  function endFleet() {
    // This opens a confirmation terminal; ending a Fleet disconnects every host.
    Quickshell.execDetached(["xdg-terminal-exec", "-e", launcherPath, "end", group])
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰒋"
    tooltipText: "Fleet SSH · " + root.group + "\nLeft-click: open or hide · Right-click: end Fleet"
    onPressed: function(buttonCode) {
      if (buttonCode === Qt.LeftButton) root.openFleet()
      else if (buttonCode === Qt.RightButton) root.endFleet()
    }
  }
}
