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
    id: pageAccount

    //---------------------------------------------------------------------------------------------
    // Properties
    //---------------------------------------------------------------------------------------------

    // NOTE: The loaded pages read these through the pageAccount id.

    /* read */ property variant current: panelAccount.current

    /* read */ property variant account: (current) ? current.account : null

    /* read */ property string urlAccount: (current) ? current.url : ""

    // NOTE: We have to rely on these properties to avoid binding loops in BasePanelSettings.

    /* read */ property int contentWidth: st.dp240

    /* read */ property int contentHeight: bar.height + ((account) ? loader.height
                                                                   : label .height)

    //---------------------------------------------------------------------------------------------
    // Functions
    //---------------------------------------------------------------------------------------------
    // Private

    function pGetSource()
    {
        if (account == null) return "";

        if (account.isConnected) return "PageAccountUser.qml";

        // NOTE: A backend that scripts its login gives us a code to enter on its link page.
        if (current.login) return "PageAccountDevice.qml";
        else               return "PageAccountLogin.qml";
    }

    //---------------------------------------------------------------------------------------------
    // Children
    //---------------------------------------------------------------------------------------------

    BarTitle
    {
        id: bar

        anchors.left : parent.left
        anchors.right: parent.right

        borderTop: 0

        Icon
        {
            id: itemIcon

            anchors.left: parent.left

            anchors.verticalCenter: parent.verticalCenter

            sourceSize: st.size32x32

            source: (current) ? current.cover : ""

            // NOTE: The backend cover keeps its colors.
            enableFilter: false
        }

        BarTitleText
        {
            anchors.left  : itemIcon.right
            anchors.right : parent.right
            anchors.top   : parent.top
            anchors.bottom: parent.bottom

            text: (current) ? current.title : qsTr("Account")
        }
    }

    LabelAction
    {
        id: label

        anchors.left : parent.left
        anchors.right: parent.right
        anchors.top  : bar.bottom

        visible: (account == null)

        text: qsTr("No account available")
    }

    ScrollArea
    {
        anchors.left  : parent.left
        anchors.right : parent.right
        anchors.top   : bar.bottom
        anchors.bottom: parent.bottom

        contentHeight: loader.height

        Loader
        {
            id: loader

            anchors.left : parent.left
            anchors.right: parent.right

            source: pGetSource()
        }
    }
}
