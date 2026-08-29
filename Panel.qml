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
    // Confirmation happens in the Omarchy popup, so no extra terminal window
    // is left behind after ending every SSH connection.
    Quickshell.execDetached([launcherPath, "end", group, "--yes"])
    close()
  }

  function confirmEndFleet() {
    open()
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
      else if (buttonCode === Qt.RightButton) root.confirmEndFleet()
    }
  }

  KeyboardPanel {
    id: endConfirmation
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: endKeyCatcher
    contentWidth: endConfirmation.fittedContentWidth(Style.space(300))
    contentHeight: endConfirmation.fittedContentHeight(endContent.implicitHeight)

    PanelKeyCatcher {
      id: endKeyCatcher
      anchors.fill: parent
      onActivateRequested: root.endFleet()
      onCloseRequested: root.close()

      Column {
        id: endContent
        anchors.fill: parent
        spacing: Style.space(12)

        Text {
          width: parent.width
          text: "End Fleet SSH?"
          textFormat: Text.PlainText
          color: root.bar.foreground
          font.family: root.bar.fontFamily
          font.pixelSize: Style.font.title
          font.bold: true
        }
        Text {
          width: parent.width
          text: "This disconnects every server in “" + root.group + "”."
          textFormat: Text.PlainText
          color: Qt.darker(root.bar.foreground, 1.4)
          font.family: root.bar.fontFamily
          font.pixelSize: Style.font.body
          wrapMode: Text.Wrap
        }
        Row {
          spacing: Style.space(8)
          Button {
            text: "Cancel"
            bordered: true
            foreground: root.bar.foreground
            background: Color.popups.background
            accent: Color.accent
            fontFamily: root.bar.fontFamily
            onClicked: root.close()
          }
          Button {
            text: "End Fleet"
            bordered: true
            foreground: root.bar.foreground
            background: Color.popups.background
            accent: root.bar.urgent
            fontFamily: root.bar.fontFamily
            onClicked: root.endFleet()
          }
        }
      }
    }
  }
}
