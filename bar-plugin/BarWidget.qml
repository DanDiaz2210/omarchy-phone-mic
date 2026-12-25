import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "dandiaz2210.phonemic"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  readonly property string homeDir: Quickshell.env("HOME") || ""
  readonly property string ctlBin: homeDir + "/.local/bin/phone-mic-ctl"

  property bool popupOpen: false
  property bool micActive: false
  property bool busy: false
  property bool showConnectForm: false
  property bool pairMode: false
  property string deviceLabel: ""
  property string feedbackMessage: ""
  property bool feedbackIsError: false

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  function close() {
    popupOpen = false
  }

  function sanitizeText(raw) {
    return String(raw || "").replace(/[<>]/g, "").trim()
  }

  function runCtl(args) {
    if (ctlProcess.running) return
    root.busy = true
    ctlProcess.command = [root.ctlBin].concat(args)
    ctlProcess.running = true
  }

  function refreshStatus() {
    if (statusProcess.running) return
    statusProcess.command = [root.ctlBin, "status"]
    statusProcess.running = true
  }

  function handleCtlResult(rawText) {
    root.busy = false
    var txt = String(rawText || "").trim()
    if (!txt) {
      root.feedbackMessage = strings.t("error.noDevice")
      root.feedbackIsError = true
      return
    }
    try {
      var res = JSON.parse(txt)
      if (res.active !== undefined) {
        root.micActive = Boolean(res.active)
      }
      if (res.device !== undefined) {
        root.deviceLabel = sanitizeText(res.device)
      }
      if (res.ok) {
        root.feedbackMessage = sanitizeText(res.message)
        root.feedbackIsError = false
      } else {
        root.feedbackIsError = true
        if (res.code === "NO_DEVICE" || res.code === "CONNECT_FAILED") {
          root.feedbackMessage = strings.t("error.noDevice")
        } else {
          root.feedbackMessage = sanitizeText(res.message) || strings.t("error.noDevice")
        }
      }
    } catch (e) {
      root.feedbackMessage = strings.t("error.noDevice")
      root.feedbackIsError = true
    }
  }

  Component.onCompleted: refreshStatus()

  Process {
    id: statusProcess
    running: false
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          var res = JSON.parse(String(text || "{}").trim())
          root.micActive = Boolean(res.active)
          root.deviceLabel = root.sanitizeText(res.device)
        } catch (e) {}
      }
    }
  }

  Process {
    id: ctlProcess
    running: false
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.handleCtlResult(text)
    }
  }

  Timer {
    id: pollTimer
    interval: 5000
    repeat: true
    running: root.micActive || root.popupOpen
    onTriggered: root.refreshStatus()
  }

  Connections {
    target: root.bar
    function onActivePopoutChanged() {
      if (root.popupOpen && root.bar && root.bar.activePopout !== root) {
        root.popupOpen = false
      }
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    active: root.micActive
    text: "\u{F036C}"
    tooltipText: root.micActive
      ? strings.t("tooltip.active").arg(root.deviceLabel || "Android")
      : strings.t("tooltip.inactive")

    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) {
        root.runCtl([root.micActive ? "stop" : "start"])
      } else {
        root.popupOpen = !root.popupOpen
        if (root.popupOpen) root.refreshStatus()
      }
    }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(280))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(8)
      Keys.onEscapePressed: root.close()

      Row {
        width: parent.width
        spacing: Style.space(6)

        Text {
          width: parent.width - closeBtn.width - parent.spacing
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: strings.t("title")
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.subtitle
          font.bold: true
        }

        Button {
          id: closeBtn
          text: "✕"
          horizontalPadding: Style.space(6)
          verticalPadding: Style.space(2)
          onClicked: root.close()
        }
      }

      Text {
        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: root.busy
          ? strings.t("status.busy")
          : (root.micActive
              ? strings.t("status.active").arg(root.deviceLabel || "Android")
              : strings.t("status.inactive"))
        color: root.micActive ? Commons.Color.accent : Qt.darker(Commons.Color.popups.text, 1.3)
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }

      Text {
        visible: root.feedbackMessage.length > 0
        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: root.feedbackMessage
        color: root.feedbackIsError ? Commons.Color.urgent : Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Math.max(10, Style.font.body - 2)
      }

      Button {
        width: parent.width
        bordered: true
        active: root.micActive
        text: root.micActive ? strings.t("action.stop") : strings.t("action.start")
        onClicked: root.runCtl([root.micActive ? "stop" : "start"])
      }

      Button {
        width: parent.width
        bordered: true
        selected: root.showConnectForm
        text: strings.t("action.connectToggle")
        onClicked: root.showConnectForm = !root.showConnectForm
      }

      Column {
        visible: root.showConnectForm
        width: parent.width
        spacing: Style.space(6)

        TextField {
          id: ipField
          width: parent.width
          placeholderText: strings.t("connect.ipPlaceholder")
          text: "192.168.80.30"
        }

        TextField {
          id: portField
          width: parent.width
          placeholderText: strings.t("connect.portPlaceholder")
        }

        Row {
          width: parent.width
          spacing: Style.space(8)

          ToggleSwitch {
            id: pairToggle
            checked: root.pairMode
            onToggled: root.pairMode = checked
          }

          Text {
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: strings.t("connect.pairToggle")
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Math.max(10, Style.font.body - 2)
          }
        }

        TextField {
          id: codeField
          visible: root.pairMode
          width: parent.width
          placeholderText: strings.t("connect.codePlaceholder")
        }

        Button {
          width: parent.width
          bordered: true
          text: root.pairMode ? strings.t("action.pairSubmit") : strings.t("action.connectSubmit")
          onClicked: {
            var ip = ipField.text.trim()
            var port = portField.text.trim()
            if (root.pairMode) {
              root.runCtl(["pair", ip, port, codeField.text.trim()])
            } else {
              root.runCtl(["connect", ip, port])
            }
          }
        }
      }
    }
  }
}
