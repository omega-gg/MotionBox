//=================================================================================================
/*
    Copyright (C) 2015-2026 MotionBox authors united with omega. <http://omega.gg/about>

    Author: Benjamin Arnaud. <http://bunjee.me> <bunjee@omega.gg>

    This file is part of MotionBox.

    - GNU General Public License Usage:
    This file may be used under the terms of the GNU General Public License version 3 as published
    by the Free Software Foundation and appearing in the LICENSE.md file included in the packaging
    of this file. Please review the following information to ensure the GNU General Public License
    requirements will be met: https://www.gnu.org/licenses/gpl.html.

    - Private License Usage:
    MotionBox licensees holding valid private licenses may use this file in accordance with the
    private license agreement provided with the Software or, alternatively, in accordance with the
    terms contained in written agreement between you and MotionBox authors. For further information
    contact us at contact@omega.gg.
*/
//=================================================================================================

import QtQuick 1.0
import Sky     1.0

Item
{
    //---------------------------------------------------------------------------------------------
    // Properties
    //---------------------------------------------------------------------------------------------

    /* read */ property variant account: pageAccount.account

    //---------------------------------------------------------------------------------------------
    // Settings
    //---------------------------------------------------------------------------------------------

    height: buttonConnect.y + buttonConnect.height

    //---------------------------------------------------------------------------------------------
    // Keys
    //---------------------------------------------------------------------------------------------

    Keys.onReturnPressed: pConnect()

    //---------------------------------------------------------------------------------------------
    // Functions
    //---------------------------------------------------------------------------------------------
    // Private

    function pConnect()
    {
        if (account.isLoading || buttonConnect.enabled == false) return;

        account.login(editEmail.editText, editPassword.editText, buttonRemember.checked);
    }

    function pGetError()
    {
        var error = account.error;

        if      (error == Account.ErrorCredentials) return qsTr("Wrong email or password");
        else if (error == Account.ErrorAccess)      return qsTr("No MonkeyPlus subscription");
        else if (error == Account.ErrorNetwork)     return qsTr("Connection failed");
        else                                        return "";
    }

    //---------------------------------------------------------------------------------------------
    // Children
    //---------------------------------------------------------------------------------------------

    LineEditLabel
    {
        id: editEmail

        anchors.left : parent.left
        anchors.right: parent.right
        anchors.top  : parent.top

        anchors.margins: st.dp4

        labelWidth: editPassword.labelWidth

        visible: (account.isLoading == false)

        text: qsTr("Email")

        KeyNavigation.tab: editPassword
    }

    LineEditLabel
    {
        id: editPassword

        anchors.left : editEmail.left
        anchors.right: editEmail.right
        anchors.top  : editEmail.bottom

        anchors.topMargin: st.dp8

        visible: (account.isLoading == false)

        text: qsTr("Password")

        echoMode: TextInput.Password

        KeyNavigation.backtab: editEmail
    }

    ButtonCheckLabel
    {
        id: buttonRemember

        anchors.left: editPassword.left
        anchors.top : editPassword.bottom

        anchors.topMargin: st.dp8

        visible: (account.isLoading == false)

        checked: true

        text: qsTr("Stay connected")
    }

    TextLink
    {
        anchors.right: editPassword.right
        anchors.top  : editPassword.bottom

        anchors.topMargin: st.dp4

        height: st.dp24

        visible: (account.isLoading == false)

        verticalAlignment: Text.AlignVCenter

        text: qsTr("forgot my credentials")

        onClicked: gui.openUrl(pageAccount.urlAccount)
    }

    LabelAction
    {
        id: labelError

        anchors.left : parent.left
        anchors.right: parent.right
        anchors.top: (account.isLoading) ? parent.top
                                         : buttonRemember.bottom

        visible: (text != "")

        text: (account.isLoading) ? qsTr("Connecting...")
                                  : pGetError()
    }

    ButtonPiano
    {
        id: buttonConnect

        anchors.left : parent.left
        anchors.right: parent.right

        anchors.top: (labelError.visible) ? labelError.bottom
                                          : buttonRemember.bottom

        anchors.topMargin: (labelError.visible) ? 0 : st.dp8

        borderTop: borderSize

        enabled: (account.isLoading || (editEmail.editText != "" && editPassword.editText != ""))

        text: (account.isLoading) ? qsTr("Cancel")
                                  : qsTr("Connect")

        onClicked:
        {
            if (account.isLoading)
            {
                account.logout();
            }
            else pConnect();
        }
    }
}
