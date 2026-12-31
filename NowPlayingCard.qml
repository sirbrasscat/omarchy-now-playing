import QtQuick
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons

Column {
  id: card

  required property var widget
  required property var strings

  readonly property var track: widget.track
  readonly property color ink: Commons.Color.popups.text
  readonly property var earlier: widget.history.slice(track ? 1 : 0, (track ? 1 : 0) + 5)

  spacing: Style.space(10)

  component Label: Text {
    textFormat: Text.PlainText
    color: card.ink
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
    elide: Text.ElideRight
  }

  component Action: Button {
    foreground: card.ink
    bordered: true
  }

  function copy(entry) {
    Quickshell.execDetached(["wl-copy", "--", entry.artist ? entry.artist + " - " + entry.title : entry.title])
  }

  function open(entry) {
    if (!entry.url) return
    Quickshell.execDetached(["xdg-open", entry.url])
    widget.close()
  }

  function when(at) {
    var date = new Date(at)
    var today = date.toDateString() === new Date().toDateString()
    return date.toLocaleString(Qt.locale(Commons.I18n.formatLocale), today ? "HH:mm" : "d MMM")
  }

  Label {
    width: parent.width
    text: card.strings.t("title")
    font.pixelSize: Style.font.subtitle
    font.bold: true
  }

  Row {
    width: parent.width
    spacing: Style.space(10)
    visible: card.track !== null

    BorderSurface {
      id: cover
      width: Style.space(72)
      height: width
      radius: Style.cornerRadius
      color: Style.normalFillFor(card.ink, Commons.Color.accent)
      borderSpec: Border.controlSpec("normal", card.ink, Commons.Color.accent)

      Label {
        anchors.centerIn: parent
        visible: art.status !== Image.Ready
        text: "󰎇"
        font.pixelSize: Style.font.displayLarge
      }

      SizedImage {
        id: art
        anchors.fill: parent
        anchors.margins: Style.space(2)
        crop: true
        url: card.track ? card.track.art : ""
      }
    }

    Column {
      width: parent.width - cover.width - parent.spacing
      spacing: Style.space(4)

      Label {
        width: parent.width
        text: card.track ? card.track.title : ""
        font.pixelSize: Style.font.subtitle
        font.bold: true
        wrapMode: Text.Wrap
        maximumLineCount: 2
      }
      Label { width: parent.width; text: card.track ? card.track.artist : ""; visible: text !== "" }
      Label { width: parent.width; text: card.track ? card.track.album : ""; visible: text !== ""; opacity: 0.6 }
    }
  }

  Row {
    spacing: Style.space(6)
    visible: card.track !== null

    Action { iconText: "󰆏"; text: card.strings.t("copy"); onClicked: card.copy(card.track) }
    Action {
      iconText: "󰏌"
      text: card.strings.t("open")
      visible: !!card.track && card.track.url !== ""
      onClicked: card.open(card.track)
    }
  }

  Label {
    width: parent.width
    text: card.widget.statusText()
    wrapMode: Text.Wrap
    opacity: 0.7
  }

  Action {
    width: parent.width
    visible: card.widget.missing.length > 0
    iconText: "󰇚"
    text: card.strings.t("install")
    onClicked: {
      if (card.widget.service) card.widget.service.installDeps()
      card.widget.close()
    }
  }

  Action {
    width: parent.width
    visible: card.widget.missing.length === 0
    iconText: card.widget.listening ? "󱑽" : "󰍬"
    text: card.widget.listening ? card.strings.t("status.listening") : card.strings.t("identify")
    enabled: !card.widget.listening
    onClicked: card.widget.identify()
  }

  Toggle {
    width: parent.width
    label: card.strings.t("ambient")
    description: card.strings.t("ambient.description")
    checked: card.widget.ambient
    foreground: card.ink
    onClicked: card.widget.toggleAmbient()
  }

  PanelSeparator {
    visible: card.earlier.length > 0
    foreground: card.ink
  }

  Label {
    visible: card.earlier.length > 0
    text: card.strings.t("history")
    opacity: 0.7
  }

  Repeater {
    model: card.earlier

    Item {
      id: row
      required property var modelData
      width: card.width
      height: names.implicitHeight

      Column {
        id: names
        anchors.left: parent.left
        anchors.right: time.left
        anchors.rightMargin: Style.space(8)
        Label { width: parent.width; text: row.modelData.title }
        Label { width: parent.width; text: row.modelData.artist; opacity: 0.6; font.pixelSize: Style.font.caption }
      }

      Label {
        id: time
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: card.when(row.modelData.at)
        opacity: 0.6
        font.pixelSize: Style.font.caption
      }

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: function(mouse) {
          if (mouse.button === Qt.RightButton) card.copy(row.modelData)
          else card.open(row.modelData)
        }
      }
    }
  }

  Action {
    visible: card.widget.history.length > 0
    iconText: "󰧧"
    text: card.strings.t("clear")
    onClicked: if (card.widget.service) card.widget.service.clearHistory()
  }
}
