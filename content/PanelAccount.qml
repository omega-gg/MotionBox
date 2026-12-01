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

BasePanelSettings
{
    //---------------------------------------------------------------------------------------------
    // Properties
    //---------------------------------------------------------------------------------------------

    property int indexAccount: 0

    /* read */ property variant current: accounts.accounts[indexAccount]

    //---------------------------------------------------------------------------------------------
    // Settings
    //---------------------------------------------------------------------------------------------

    isTop: true

    borderTop   : 0
    borderBottom: borderSize

    loader: loader

    sources: [ Qt.resolvedUrl("PageAccount.qml") ]

    //---------------------------------------------------------------------------------------------
    // Events
    //---------------------------------------------------------------------------------------------

    // NOTE: The menu is no longer aligned when the page changes, so we hide it.
    onHeightChanged: if (areaContextual.item == button) areaContextual.hidePanels()

    //---------------------------------------------------------------------------------------------
    // Functions
    //---------------------------------------------------------------------------------------------
    // BasePanelSettings reimplementation

    function expose()
    {
        if (isExposed || actionCue.tryPush(gui.actionAccountExpose)) return;

        gui.panelAddHide();

        panelSettings .collapse();
        panelSubtitles.collapse();
        panelOutput   .collapse();
        panelDownloads.collapse();

        loadPage();

        isExposed = true;

        visible = true;

        gui.startActionCue(st.duration_faster);
    }

    function collapse()
    {
        if (isExposed == false || actionCue.tryPush(gui.actionAccountCollapse)) return;

        isExposed = false;

        gui.startActionCue(st.duration_faster);
    }

    function getSettings()
    {
        var settings = new Array;

        var list = accounts.accounts;

        for (var i = 0; i < list.length; i++)
        {
            var item = list[i];

            // NOTE: The backend cover fills the row height on the left.
            if (item.cover)
            {
                settings.push({ "type": ContextualPage.ItemCover, "title": item.title,
                                "icon": item.cover,
                                "iconSize": Qt.size(st.contextualItem_height,
                                                    st.contextualItem_height) });
            }
            else settings.push({ "title": item.title });
        }

        return settings;
    }

    //---------------------------------------------------------------------------------------------
    // Children
    //---------------------------------------------------------------------------------------------

    BarTitle
    {
        id: bar

        anchors.left : parent.left
        anchors.right: parent.right

        height: st.dp32 + borderSizeHeight

        borderTop: 0

        ButtonSettingsAction
        {
            id: button

            width: st.dp128

            spacing: padding

            icon          : (current) ? current.cover : ""
            iconSourceSize: st.size32x32

            // NOTE: The backend cover keeps its colors.
            enableFilter: false

            text: (current) ? current.title : qsTr("Account")

            settings: getSettings()

            currentIndex: indexAccount

            font.pixelSize: st.dp14

            //-------------------------------------------------------------------------------------
            // ButtonSettingsAction events

            function onSelect(index)
            {
                indexAccount = index;
            }
        }
    }

    // NOTE: The page is only created the first time the panel is exposed.
    Loader
    {
        id: loader

        anchors.left  : parent.left
        anchors.right : parent.right
        anchors.top   : bar.bottom
        anchors.bottom: parent.bottom
    }
}
