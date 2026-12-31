import QtQuick
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "Model.js" as Model

BarWidget {
  id: root
  moduleName: "sirbrasscat.now-playing"

  readonly property var service: bar && bar.shell && typeof bar.shell.serviceFor === "function"
    ? bar.shell.serviceFor(moduleName) : null
  property var track: service ? service.current : null
  property var history: service ? service.history : []
  property bool listening: service ? service.listening : false
  property bool ambient: service ? service.ambient : false
  property string outcome: service ? service.outcome : ""
  property var missing: service ? service.missing : []
  property bool popupOpen: false
  readonly property bool showLabel: setting("showLabel", true) === true

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  function close() { popupOpen = false }
  function identify() { if (service) service.identify() }
  function toggleAmbient() { if (service) service.setAmbient(!service.ambient) }

  function sync() {
    if (!service) return
    service.configure(settings)
    service.locked = !!(bar && bar.sessionLocked)
  }
  onServiceChanged: sync()
  // Opening the card notices packages installed since the last check.
  onPopupOpenChanged: if (popupOpen && service) service.checkDeps()
  onSettingsChanged: sync()
  Connections {
    target: root.bar
    ignoreUnknownSignals: true
    function onSessionLockedChanged() { root.sync() }
  }

  function statusText() {
    if (root.listening) return strings.t("status.listening")
    if (root.missing.length > 0) return strings.t("status.missing").arg(root.missing.join(", "))
    if (root.outcome === "" || root.outcome === "match")
      return root.ambient ? strings.t("status.ambient") : strings.t("status.ready")
    return strings.t("status." + root.outcome)
  }

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    // waveform while listening, a note once a song is known
    text: root.listening ? "󱑽" : (!root.track && root.ambient ? "󰟅" : "󰎇")
    labelText: root.showLabel && !root.vertical && !root.listening ? Model.label(root.track, 36) : ""
    active: root.listening
    dimmed: !root.listening && !root.track && !root.ambient
    tooltipText: root.track && !root.listening ? Model.label(root.track, 120) : root.statusText()
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) root.identify()
      else if (mouseButton === Qt.MiddleButton) root.toggleAmbient()
      else root.popupOpen = !root.popupOpen
    }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(340))
    contentHeight: popup.fittedContentHeight(panel.implicitHeight)

    Loader {
      id: panel
      width: parent.width
      // Built only while shown, so no monitor fetches art nobody is looking at.
      active: popup.visible
      sourceComponent: Component {
        NowPlayingCard {
          widget: root
          strings: strings
        }
      }
    }
  }
}
