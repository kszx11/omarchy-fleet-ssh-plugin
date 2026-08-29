import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui

Panel {
  id: root
  moduleName: "io.github.kspringall.fleet-ssh"

  readonly property string defaultGroup: String(settings.defaultGroup || "default")
  property string selectedGroup: defaultGroup
  property var groups: []
  property bool groupsLoading: false
  property string groupsError: ""
  property string popupMode: "none"
  property int selectedIndex: 0
  readonly property string launcherPath: {
    var path = String(Qt.resolvedUrl("bin/fleet-ssh"))
    return decodeURIComponent(path.replace(/^file:\/\//, ""))
  }

  function refreshGroups() {
    if (groupsProcess.running) return
    groupsLoading = true
    groupsError = ""
    groupsProcess.running = true
  }

  function showGroupPicker() {
    popupMode = "picker"
    selectedIndex = 0
    refreshGroups()
    open()
  }

  function primaryAction() {
    if (statusProcess.running) return
    statusProcess.command = [launcherPath, "status", selectedGroup]
    statusProcess.running = true
  }

  function openGroup(group) {
    selectedGroup = group
    Quickshell.execDetached(["xdg-terminal-exec", "-e", launcherPath, "toggle", group])
    close()
  }

  function confirmEndFleet() {
    popupMode = "end"
    open()
  }

  function endFleet() {
    Quickshell.execDetached([launcherPath, "end", selectedGroup, "--yes"])
    close()
  }

  onOpenedChanged: if (!opened) popupMode = "none"

  Process {
    id: groupsProcess
    command: [root.launcherPath, "list"]
    stdout: StdioCollector { id: groupsStdout; waitForEnd: true }
    stderr: StdioCollector { id: groupsStderr; waitForEnd: true }
    onExited: function(exitCode) {
      root.groupsLoading = false
      if (exitCode !== 0) {
        root.groups = []
        root.groupsError = String(groupsStderr.text || "Could not read Fleet groups.").trim()
        return
      }
      var output = String(groupsStdout.text || "").trim()
      root.groups = output === "" ? [] : output.split(/\r?\n/)
      root.groupsError = ""
      var existing = root.groups.indexOf(root.selectedGroup)
      root.selectedIndex = existing >= 0 ? existing : 0
    }
  }

  Process {
    id: statusProcess
    stdout: StdioCollector { id: statusStdout; waitForEnd: true }
    onExited: function(exitCode) {
      var status = exitCode === 0 ? String(statusStdout.text || "").trim() : ""
      if (status === "visible") {
        Quickshell.execDetached([root.launcherPath, "toggle", root.selectedGroup])
      } else {
        root.showGroupPicker()
      }
    }
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰒋"
    tooltipText: "Fleet SSH · " + root.selectedGroup + "\nLeft-click: hide open Fleet or choose Fleet · Right-click: end Fleet"
    onPressed: function(buttonCode) {
      if (buttonCode === Qt.LeftButton) root.primaryAction()
      else if (buttonCode === Qt.RightButton) root.confirmEndFleet()
    }
  }

  KeyboardPanel {
    id: groupPicker
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened && root.popupMode === "picker"
    focusTarget: groupKeyCatcher
    contentWidth: groupPicker.fittedContentWidth(Style.space(300))
    contentHeight: groupPicker.fittedContentHeight(groupContent.implicitHeight)

    PanelKeyCatcher {
      id: groupKeyCatcher
      anchors.fill: parent
      onMoveRequested: function(dx, dy) {
        if (dy === 0 || root.groups.length === 0) return
        root.selectedIndex = Math.max(0, Math.min(root.groups.length - 1, root.selectedIndex + dy))
      }
      onActivateRequested: {
        if (root.groups.length > 0) root.openGroup(root.groups[root.selectedIndex])
      }
      onCloseRequested: root.close()

      Column {
        id: groupContent
        anchors.fill: parent
        spacing: Style.space(10)

        Text {
          width: parent.width
          text: "Choose a Fleet"
          textFormat: Text.PlainText
          color: root.bar.foreground
          font.family: root.bar.fontFamily
          font.pixelSize: Style.font.title
          font.bold: true
        }
        Text {
          visible: !root.groupsLoading && root.groupsError === "" && root.groups.length > 0
          width: parent.width
          text: "Commands go to every server in the selected Fleet."
          textFormat: Text.PlainText
          color: Qt.darker(root.bar.foreground, 1.4)
          font.family: root.bar.fontFamily
          font.pixelSize: Style.font.bodySmall
          wrapMode: Text.Wrap
        }
        Text {
          visible: root.groupsLoading
          text: "Loading Fleets…"
          color: Qt.darker(root.bar.foreground, 1.4)
          font.family: root.bar.fontFamily
          font.pixelSize: Style.font.body
        }
        Text {
          visible: !root.groupsLoading && root.groupsError !== ""
          width: parent.width
          text: root.groupsError
          textFormat: Text.PlainText
          color: root.bar.urgent
          font.family: root.bar.fontFamily
          font.pixelSize: Style.font.body
          wrapMode: Text.Wrap
        }
        Text {
          visible: !root.groupsLoading && root.groupsError === "" && root.groups.length === 0
          width: parent.width
          text: "No Fleets are configured yet."
          textFormat: Text.PlainText
          color: Qt.darker(root.bar.foreground, 1.4)
          font.family: root.bar.fontFamily
          font.pixelSize: Style.font.body
          wrapMode: Text.Wrap
        }
        Repeater {
          model: root.groups
          Button {
            required property string modelData
            required property int index
            width: groupContent.width
            text: modelData
            bordered: true
            foreground: root.bar.foreground
            background: Color.popups.background
            accent: Color.accent
            fontFamily: root.bar.fontFamily
            hasCursor: root.selectedIndex === index
            onHovered: function(on) { if (on) root.selectedIndex = index }
            onClicked: root.openGroup(modelData)
          }
        }
      }
    }
  }

  KeyboardPanel {
    id: endConfirmation
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened && root.popupMode === "end"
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
          text: "This disconnects every server in “" + root.selectedGroup + "”."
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
