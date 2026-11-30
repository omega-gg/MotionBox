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
    // Settings
    //---------------------------------------------------------------------------------------------

    height: buttonLogout.y + buttonLogout.height

    //---------------------------------------------------------------------------------------------
    // Children
    //---------------------------------------------------------------------------------------------

    LabelAction
    {
        id: label

        anchors.left : parent.left
        anchors.right: parent.right

        text: account.email
    }

    BarSettings
    {
        id: bar

        anchors.top: label.bottom

        text: qsTr("Account")
    }

    ButtonActionFull
    {
        id: buttonPage

        anchors.top: bar.bottom

        icon          : st.icon16x16_external
        iconSourceSize: st.size16x16

        text: qsTr("Account page")

        onClicked: gui.openUrl(pageAccount.urlAccount)
    }

    ButtonActionFull
    {
        id: buttonLogout

        anchors.top: buttonPage.bottom

        text: qsTr("Logout")

        onClicked: account.logout()
    }
}
