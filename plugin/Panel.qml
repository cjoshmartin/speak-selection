import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.Ui
import qs.Commons
import qs.Commons as Commons

// Bar menu for ~/.local/bin/speak-selection, which does all the work.
Panel {
  id: root
  moduleName: "josh.speak-selection"
  ipcTarget: "josh.speak-selection"

  readonly property string script: Quickshell.env("HOME") + "/.local/bin/speak-selection"
  readonly property string statePath: Quickshell.env("XDG_RUNTIME_DIR") + "/speak-selection/state"

  readonly property color foreground: bar ? bar.foreground : Commons.Color.foreground
  readonly property color dim: Qt.darker(foreground, 1.4)
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family

  readonly property string iconSpeak: String.fromCodePoint(0xF050A)
  readonly property string iconPlay: String.fromCodePoint(0xF040A)
  readonly property string iconStop: String.fromCodePoint(0xF04DB)
  readonly property string iconCheck: String.fromCodePoint(0xF012C)
  readonly property string iconDownload: String.fromCodePoint(0xF01DA)
  readonly property string iconBusy: String.fromCodePoint(0xF0772)

  property bool speaking: false
  property real speed: 1
  property string voice: ""
  property var voices: []
  property string downloading: ""
  property string problem: ""

  // Keyboard cursor: 0 is play/stop, 1 is the speed slider, then the voices.
  property int row: 0
  property bool cursorActive: false
  readonly property int rowCount: 2 + voices.length

  function refresh() {
    if (statusProc.running) statusProc.again = true
    else statusProc.running = true
  }

  function togglePlay() { Quickshell.execDetached([script, "toggle"]) }

  function snap(value) { return Math.round(Math.max(0.5, Math.min(2, value)) * 10) / 10 }

  function setSpeed(value) {
    speed = snap(value)
    runSetting(["speed", speed.toFixed(1)])
  }

  // Settings are saved one at a time, and the newest one wins.
  property var queued: null
  function runSetting(args) {
    if (settingProc.running) { queued = args; return }
    settingProc.command = [script].concat(args)
    settingProc.running = true
  }

  function pickVoice(entry) {
    if (!entry || downloading !== "") return
    problem = ""
    if (entry.installed) {
      voice = entry.id
      runSetting(["voice", entry.id])
    } else {
      downloading = entry.id
      downloadProc.command = [script, "download", entry.id]
      downloadProc.running = true
    }
  }

  function activateRow() {
    if (row === 0) togglePlay()
    else if (row >= 2) pickVoice(voices[row - 2])
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Component.onCompleted: refresh()
  onOpenedChanged: if (opened) { row = 0; cursorActive = false; problem = ""; refresh() }

  // The script writes "speaking" or "idle" here, however reading was started.
  FileView {
    id: stateFile
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.speaking = text().trim() === "speaking"
  }

  Process {
    id: statusProc
    property bool again: false
    command: [root.script, "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          var s = JSON.parse(text)
          root.speaking = s.speaking === true
          root.speed = root.snap(Number(s.speed) || 1)
          root.voice = String(s.voice)
          root.voices = s.voices.slice(0, 40)
        } catch (e) {
          root.problem = "Could not read the speech settings."
        }
        // The script creates the state file, so start watching only now.
        stateFile.path = root.statePath
      }
    }
    onRunningChanged: if (!running && again) { again = false; running = true }
  }

  Process {
    id: settingProc
    onRunningChanged: {
      if (running) return
      if (root.queued) { var next = root.queued; root.queued = null; root.runSetting(next) }
      else root.refresh()
    }
  }

  Process {
    id: downloadProc
    stderr: StdioCollector { id: downloadError; waitForEnd: true }
    onExited: function(code) {
      root.downloading = ""
      if (code !== 0) root.problem = downloadError.text.trim().split("\n").pop().slice(0, 160) || "The download failed."
      root.refresh()
    }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.speaking ? root.iconStop : root.iconSpeak
    tooltipText: root.speaking ? "Reading aloud" : "Speak selection"
    onPressed: function(b) {
      if (b === Qt.RightButton) root.togglePlay()
      else root.toggle()
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(320))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight, Style.space(560))

    content: PanelKeyCatcher {
      implicitHeight: column.implicitHeight
      anchors.fill: parent
      onMoveRequested: function(dx, dy) {
        if (!root.cursorActive) { root.cursorActive = true; return }
        if (dy !== 0) root.row = Math.max(0, Math.min(root.rowCount - 1, root.row + dy))
        else if (dx !== 0 && root.row === 1) root.setSpeed(root.speed + dx * 0.1)
      }
      onActivateRequested: if (root.cursorActive) root.activateRow()
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Flickable {
        anchors.fill: parent
        contentWidth: width
        contentHeight: column.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        Column {
          id: column
          width: parent.width
          spacing: Style.space(12)

          Button {
            width: parent.width
            bordered: true
            foreground: root.foreground
            fontFamily: root.fontFamily
            iconText: root.speaking ? root.iconStop : root.iconPlay
            text: root.speaking ? "Stop" : "Read highlighted text"
            hasCursor: root.cursorActive && root.row === 0
            onClicked: root.togglePlay()
            onHovered: function(over) { if (over) { root.cursorActive = true; root.row = 0 } }
          }

          PanelSeparator { foreground: root.foreground }

          Column {
            width: parent.width
            spacing: Style.space(6)

            Item {
              width: parent.width
              implicitHeight: speedHeader.implicitHeight

              PanelSectionHeader {
                id: speedHeader
                text: "Speed"
                foreground: root.foreground
                fontFamily: root.fontFamily
              }

              Text {
                anchors.right: parent.right
                anchors.rightMargin: Style.space(6)
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: root.snap(slider.dragging ? slider.liveValue : root.speed).toFixed(1) + "×"
                color: root.dim
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
                font.bold: true
              }
            }

            CursorSurface {
              width: parent.width
              height: slider.implicitHeight + Style.spacing.controlGap
              hasCursor: root.cursorActive && root.row === 1
              foreground: root.foreground
              outline: true

              PanelSlider {
                id: slider
                bar: root.bar
                anchors.fill: parent
                anchors.leftMargin: Style.space(6)
                anchors.rightMargin: Style.space(6)
                minimum: 0.5
                maximum: 2
                step: 0.1
                value: root.speed
                onReleased: function(v) { root.setSpeed(v) }
              }

              HoverHandler {
                onHoveredChanged: if (hovered) { root.cursorActive = true; root.row = 1 }
              }
            }
          }

          PanelSeparator { foreground: root.foreground }

          Column {
            width: parent.width
            spacing: Style.space(4)

            PanelSectionHeader {
              text: "Voice"
              foreground: root.foreground
              fontFamily: root.fontFamily
            }

            Repeater {
              model: root.voices

              Button {
                id: voiceRow
                required property var modelData
                required property int index
                readonly property bool busy: root.downloading === modelData.id
                width: parent.width
                leftAlign: true
                foreground: root.foreground
                fontFamily: root.fontFamily
                selected: root.voice === modelData.id
                text: modelData.name + (modelData.about ? "  ·  " + modelData.about : "")
                hasCursor: root.cursorActive && root.row === index + 2
                onClicked: root.pickVoice(modelData)
                onHovered: function(over) { if (over) { root.cursorActive = true; root.row = index + 2 } }

                Text {
                  anchors.right: parent.right
                  anchors.rightMargin: Style.spacing.controlPaddingX
                  anchors.verticalCenter: parent.verticalCenter
                  textFormat: Text.PlainText
                  text: voiceRow.busy ? "Downloading…"
                    : voiceRow.selected ? root.iconCheck
                    : voiceRow.modelData.installed ? "" : "63 MB " + root.iconDownload
                  color: root.dim
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                }
              }
            }
          }

          Text {
            visible: root.problem !== ""
            width: parent.width
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            text: root.problem
            color: root.bar ? root.bar.urgent : Commons.Color.urgent
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
        }
      }
    }
  }
}
