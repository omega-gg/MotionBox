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

    // NOTE: The backend gives us a code that the user enters on its sign-in page.
    /* read */ property string code: account.code

    //---------------------------------------------------------------------------------------------
    // Settings
    //---------------------------------------------------------------------------------------------

    height: buttonConnect.y + buttonConnect.height

    //---------------------------------------------------------------------------------------------
    // Functions
    //---------------------------------------------------------------------------------------------
    // Private

    function pCopy()
    {
        gui.applyClipboard(code, qsTr("Code copied to clipboard"));
    }

    //---------------------------------------------------------------------------------------------
    // Children
    //---------------------------------------------------------------------------------------------

    Column
    {
        id: column

        anchors.left : parent.left
        anchors.right: parent.right

        LabelAction
        {
            text:
            {
                if      (code)              return qsTr("Enter this code on the sign-in page");
                else if (account.isLoading) return qsTr("Connecting...");
                else                        return qsTr("Connect with a code on the sign-in page");
            }
        }

        Item
        {
            anchors.left : parent.left
            anchors.right: parent.right

            height: lineEdit.height + st.dp8

            visible: (code != "")

            LineEditCopy
            {
                id: lineEdit

                anchors.left : parent.left
                anchors.right: buttonCopy.left

                anchors.leftMargin : st.dp4
                anchors.rightMargin: st.dp4

                anchors.verticalCenter: parent.verticalCenter

                text: code
            }

            ButtonPush
            {
                id: buttonCopy

                anchors.right : parent.right
                anchors.top   : lineEdit.top
                anchors.bottom: lineEdit.bottom

                anchors.rightMargin: st.dp4

                text: qsTr("Copy")

                onClicked: pCopy()
            }
        }

        ButtonActionFull
        {
            visible: (code != "")

            icon          : st.icon16x16_external
            iconSourceSize: st.size16x16

            text: qsTr("Open sign-in page")

            onClicked: gui.openUrl(account.link)
        }

        Item
        {
            anchors.left : parent.left
            anchors.right: parent.right

            height: buttonRemember.height + st.dp8

            visible: (code == "")

            ButtonCheckLabel
            {
                id: buttonRemember

                anchors.left: parent.left

                anchors.leftMargin: st.dp4

                anchors.verticalCenter: parent.verticalCenter

                enabled: (account.isLoading == false)

                checked: true

                text: qsTr("Stay connected")
            }
        }

        LabelAction
        {
            visible: (text != "")

            text: account.error
        }
    }

    ButtonPiano
    {
        id: buttonConnect

        anchors.left : parent.left
        anchors.right: parent.right
        anchors.top  : column.bottom

        borderTop: borderSize

        text: (account.isLoading) ? qsTr("Cancel")
                                  : qsTr("Connect")

        onClicked:
        {
            if (account.isLoading)
            {
                account.logout();
            }
            else account.login(buttonRemember.checked);
        }
    }
}
