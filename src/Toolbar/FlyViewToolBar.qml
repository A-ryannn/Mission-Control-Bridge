import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

import QGroundControl
import QGroundControl.Controls
import QGroundControl.FlyView

Item {
    required property var guidedValueSlider

    id:     control
    width:  parent.width
    height: ScreenTools.toolbarHeight

    property var    _activeVehicle:     QGroundControl.multiVehicleManager.activeVehicle
    property bool   _communicationLost: _activeVehicle ? _activeVehicle.vehicleLinkManager.communicationLost : false
    property color  _mainStatusBGColor: qgcPal.brandingPurple
    property real   _leftRightMargin:   ScreenTools.defaultFontPixelWidth * 0.75
    property var    _guidedController:  globals.guidedControllerFlyView

    function dropMainStatusIndicatorTool() {
        mainStatusIndicator.dropMainStatusIndicator();
    }

    QGCPalette { id: qgcPal }

    QGCFlickable {
        anchors.fill:       parent
        contentWidth:       toolBarLayout.width
        flickableDirection: Flickable.HorizontalFlick

        Row {
            id:         toolBarLayout
            height:     parent.height
            spacing:    0

            Item {
                id:     leftPanel
                width:  leftPanelLayout.implicitWidth
                height: parent.height

                // Gradient background behind Q button and main status indicator
                Rectangle {
                    id:         gradientBackground
                    height:     parent.height
                    width:      mainStatusLayout.width
                    opacity:    qgcPal.windowTransparent.a

                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: _mainStatusBGColor }
                        //GradientStop { position: qgcButton.x + qgcButton.width; color: _mainStatusBGColor }
                        GradientStop { position: 1; color: qgcPal.window }
                    }
                }

                // Standard toolbar background to the right of the gradient
                Rectangle {
                    anchors.left:   gradientBackground.right
                    anchors.right:  parent.right
                    height:         parent.height
                    color:          qgcPal.windowTransparent
                }

                RowLayout {
                    id:         leftPanelLayout
                    height:     parent.height
                    spacing:    ScreenTools.defaultFontPixelWidth * 2

                    RowLayout {
                        id:         mainStatusLayout
                        height:     parent.height
                        spacing:    0

                        QGCToolBarButton {
                            id:                 qgcButton
                            objectName:         "toolbar_qgcLogo"
                            Layout.fillHeight:  true
                            icon.source:        "/res/QGCLogoFull.svg"
                            logo:               true
                            onClicked:          mainWindow.showToolSelectDialog()
                        }

                        MainStatusIndicator {
                            id:                 mainStatusIndicator
                            Layout.fillHeight:  true
                        }
                    }

                    QGCButton {
                        id:         disconnectButton
                        text:       qsTr("Disconnect")
                        onClicked:  _activeVehicle.closeVehicle()
                        visible:    _activeVehicle && _communicationLost
                    }

                    FlightModeIndicator {
                        Layout.fillHeight:  true
                        visible:            _activeVehicle
                    }
                }
            }
            Item {
                id:     centerPanel
                // center panel takes up all remaining space in toolbar between left and right panels
                width:  Math.max(guidedActionConfirm.visible ? guidedActionConfirm.width : 0, control.width - (leftPanel.width + rightPanel.width))
                height: parent.height

                Rectangle {
                    anchors.fill:   parent
                    color:          qgcPal.windowTransparent
                }

                GuidedActionConfirm {
                    id:                         guidedActionConfirm
                    height:                     parent.height
                    anchors.horizontalCenter:   parent.horizontalCenter
                    guidedController:           control._guidedController
                    guidedValueSlider:          control.guidedValueSlider
                    messageDisplay:             guidedActionMessageDisplay
                }
            }

            Item {
                id:     rightPanel
                width:  rightPanelLayout.width
                height: parent.height

                Rectangle {
                    anchors.fill:   parent
                    color:          qgcPal.windowTransparent
                }

                Row {
                    id:         rightPanelLayout
                    height:     parent.height
                    spacing:    ScreenTools.defaultFontPixelWidth * 2

                    RowLayout {
                        id: manualCommLayout
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: ScreenTools.defaultFontPixelWidth * 0.5

                        property bool isNetwork: portCombo.currentText === "UDP" || portCombo.currentText === "TCP" || portCombo.currentText === "UDPCL"

                        QGCComboBox {
                            id: portCombo
                            Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 12

                            model: {
                                var networkOptions = ["UDP", "TCP", "UDPCL"]
                                var serialPorts = QGroundControl.linkManager.serialPortStrings
                                return networkOptions.concat(serialPorts)
                            }
                        }

                        QGCComboBox {
                            id: baudCombo
                            visible: !manualCommLayout.isNetwork
                            model: QGroundControl.linkManager.serialBaudRates
                            Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 10

                            Component.onCompleted: {
                                var defaultIndex = find("115200")
                                if (defaultIndex !== -1) {
                                    currentIndex = defaultIndex
                                }
                            }
                        }

                        QGCButton {
                            id: connectButton
                            text: QGroundControl.multiVehicleManager.activeVehicle ? qsTr("DISCONNECT") : qsTr("CONNECT")

                            onClicked: {
                                if (QGroundControl.multiVehicleManager.activeVehicle) {
                                    QGroundControl.linkManager.disconnectManual()
                                } else {
                                    if (manualCommLayout.isNetwork) {
                                        networkDialogFactory.open()
                                    } else {
                                        var selectedPort = portCombo.currentText
                                        var selectedBaud = parseInt(baudCombo.currentText)
                                        if (selectedPort) {
                                            QGroundControl.linkManager.connectManual(selectedPort, selectedBaud, "", 0)
                                        }
                                    }
                                }
                            }
                        }

                        QGCPopupDialogFactory {
                            id: networkDialogFactory
                            dialogComponent: networkDialogComponent
                        }

                        Component {
                            id: networkDialogComponent
                            QGCPopupDialog {
                                title: qsTr("Network Details")
                                buttons: Dialog.Ok | Dialog.Cancel

                                GridLayout {
                                    columns: 2
                                    columnSpacing: ScreenTools.defaultFontPixelWidth * 2
                                    rowSpacing: ScreenTools.defaultFontPixelHeight
                                    Layout.margins: ScreenTools.defaultFontPixelWidth

                                    QGCLabel {
                                        text: qsTr("Name:")
                                    }

                                    QGCTextField {
                                        id: nameField
                                        text: portCombo.currentText + " Link"
                                        Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 15
                                    }

                                    QGCLabel {
                                        text: qsTr("Host IP:")
                                        visible: portCombo.currentText === "TCP" || portCombo.currentText === "UDPCL"
                                    }

                                    QGCTextField {
                                        id: ipField
                                        text: "127.0.0.1"
                                        visible: portCombo.currentText === "TCP" || portCombo.currentText === "UDPCL"
                                        Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 15
                                    }

                                    QGCLabel {
                                        text: qsTr("Port:")
                                    }

                                    QGCTextField {
                                        id: portField
                                        text: portCombo.currentText === "TCP" ? "5760" : "14550"
                                        Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 15
                                    }
                                }

                                onAccepted: {
                                    var netPort = parseInt(portField.text)
                                    QGroundControl.linkManager.connectManual(nameField.text, portCombo.currentText, 0, ipField.text, netPort)
                                }
                            }
                        }
                    }

                    FlyViewToolBarIndicators {
                        id:     flyViewIndicators
                        height: parent.height
                    }
                }
            }
        }
    }

    // The guided action message display is outside of the GuidedActionConfirm control so that it doesn't end up as
    // part of the Flickable
    Rectangle {
        id:                         guidedActionMessageDisplay
        anchors.top:                control.bottom
        anchors.topMargin:          _margins
        x:                          control.mapFromItem(guidedActionConfirm.parent, guidedActionConfirm.x, 0).x + (guidedActionConfirm.width - guidedActionMessageDisplay.width) / 2
        width:                      messageLabel.contentWidth + (_margins * 2)
        height:                     messageLabel.contentHeight + (_margins * 2)
        color:                      qgcPal.windowTransparent
        radius:                     ScreenTools.defaultBorderRadius
        visible:                    guidedActionConfirm.visible

        QGCLabel {
            id:         messageLabel
            x:          _margins
            y:          _margins
            width:      ScreenTools.defaultFontPixelWidth * 30
            wrapMode:   Text.WordWrap
            text:       guidedActionConfirm.message
        }

        PropertyAnimation {
            id:         messageOpacityAnimation
            target:     guidedActionMessageDisplay
            property:   "opacity"
            from:       1
            to:         0
            duration:   500
        }

        Timer {
            id:             messageFadeTimer
            interval:       4000
            onTriggered:    messageOpacityAnimation.start()
        }
    }

    ParameterDownloadProgress {
        anchors.fill: parent
    }

    Shortcut {
        sequence:       "Ctrl+F"
        onActivated:    _hiddenSystemPanel.open()
    }

    Popup {
        id:                 _hiddenSystemPanel
        parent:             Overlay.overlay
        anchors.centerIn:   parent
        width:              ScreenTools.defaultFontPixelWidth * 62
        height:             ScreenTools.defaultFontPixelHeight * 26
        modal:              true
        focus:              true
        closePolicy:        Popup.CloseOnEscape | Popup.CloseOnPressOutside

        property real _margins:         ScreenTools.defaultFontPixelWidth * 2
        property real _fieldWidth:      ScreenTools.defaultFontPixelWidth * 26
        property bool _isSafetyOff:     false
        property var  _activeVehicle:   QGroundControl.multiVehicleManager.activeVehicle

        background: Rectangle {
            color:          qgcPal.windowTransparent
            border.color:   qgcPal.windowShade
            border.width:   1
            radius:         ScreenTools.defaultBorderRadius * 2
        }

        ColumnLayout {
            anchors.fill:       parent
            anchors.margins:    _hiddenSystemPanel._margins
            spacing:            _hiddenSystemPanel._margins

            RowLayout {
                Layout.fillWidth: true

                QGCLabel {
                    text:               qsTr("Menu")
                    font.pointSize:     ScreenTools.largeFontPointSize
                    Layout.fillWidth:   true
                }

                QGCButton {
                    text:               qsTr("Close")
                    onClicked:          _hiddenSystemPanel.close()
                }
            }

            QGCFlickable {
                Layout.fillWidth:   true
                Layout.fillHeight:  true
                contentWidth:       width
                contentHeight:      settingsLayout.height
                clip:               true

                ColumnLayout {
                    id:                 settingsLayout
                    width:              parent.width
                    spacing:            ScreenTools.defaultFontPixelHeight

                    SettingsGroupLayout {
                        Layout.fillWidth: true
                        heading:          qsTr("Stream Setup")

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing:          ScreenTools.defaultFontPixelHeight / 2

                            RowLayout {
                                Layout.fillWidth: true
                                QGCLabel { text: qsTr("Normal Stream"); Layout.fillWidth: true }
                                QGCTextField {
                                    id: normalInput
                                    text: "rtsp://192.168.144.10:8554/normal"
                                    Layout.preferredWidth: _hiddenSystemPanel._fieldWidth
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                QGCLabel { text: qsTr("Second Stream"); Layout.fillWidth: true }
                                QGCTextField {
                                    id: secondInput
                                    text: "rtsp://192.168.144.10:8554/live"
                                    Layout.preferredWidth: _hiddenSystemPanel._fieldWidth
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                QGCLabel { text: qsTr("Third Stream"); Layout.fillWidth: true }
                                QGCTextField {
                                    id: thirdInput
                                    text: "rtsp://192.168.144.10:8554/live"
                                    Layout.preferredWidth: _hiddenSystemPanel._fieldWidth
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                QGCLabel { text: qsTr("Fourth Stream"); Layout.fillWidth: true }
                                QGCTextField {
                                    id: fourthInput
                                    text: "rtsp://192.168.144.10:8554/live"
                                    Layout.preferredWidth: _hiddenSystemPanel._fieldWidth
                                }
                            }
                        }
                    }

                    SettingsGroupLayout {
                        Layout.fillWidth: true
                        heading:          qsTr("Active Camera Feed")

                        ColumnLayout {
                            Layout.fillWidth: true

                            QGCComboBox {
                                id:                 cameraSelect
                                Layout.fillWidth:   true
                                model:              [qsTr("Normal Camera"), qsTr("Second Camera"), qsTr("Third Camera"), qsTr("Fourth Camera")]

                                onActivated: function(index) {
                                    QGroundControl.settingsManager.videoSettings.videoSource.rawValue = "RTSP Video Stream"

                                    if (index === 0) {
                                        QGroundControl.settingsManager.videoSettings.rtspUrl.rawValue = normalInput.text
                                    } else if (index === 1) {
                                        QGroundControl.settingsManager.videoSettings.rtspUrl.rawValue = secondInput.text
                                    } else if (index === 2) {
                                        QGroundControl.settingsManager.videoSettings.rtspUrl.rawValue = thirdInput.text
                                    } else if (index === 3) {
                                        QGroundControl.settingsManager.videoSettings.rtspUrl.rawValue = fourthInput.text
                                    }

                                    QGroundControl.videoManager.stopVideo()
                                    QGroundControl.videoManager.startVideo()
                                }
                            }
                        }
                    }

                    SettingsGroupLayout {
                        Layout.fillWidth: true
                        heading:          qsTr("Hardware Safety State")

                        ColumnLayout {
                            Layout.fillWidth: true

                            QGCButton {
                                text:               qsTr("Safety Switch")
                                Layout.fillWidth:   true

                                background: Rectangle {
                                    color:  qgcPal.colorRed ? qgcPal.colorRed : "#cc0000"
                                    radius: ScreenTools.defaultBorderRadius
                                }

                                onClicked: {
                                    if (_hiddenSystemPanel._activeVehicle) {
                                        _hiddenSystemPanel._isSafetyOff = !_hiddenSystemPanel._isSafetyOff
                                        _hiddenSystemPanel._activeVehicle.setSafetySwitchState(!_hiddenSystemPanel._isSafetyOff)
                                    }
                                    _hiddenSystemPanel.close()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
