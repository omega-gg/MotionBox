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

PanelSettingsSplit
{
    //---------------------------------------------------------------------------------------------
    // Properties
    //---------------------------------------------------------------------------------------------

    /* read */ property variant current: accounts.accounts[currentIndex]

    //---------------------------------------------------------------------------------------------
    // Settings
    //---------------------------------------------------------------------------------------------

    isTop: true

    borderTop   : 0
    borderBottom: borderSize

    minimumHeight: st.dp256

    sources: [ Qt.resolvedUrl("PageAccount.qml") ]

    //---------------------------------------------------------------------------------------------
    // Connections
    //---------------------------------------------------------------------------------------------

    Connections
    {
        target: accounts

        /* QML_CONNECTION */ function onAccountsChanged()
        {
            loadSettings();
        }
    }

    //---------------------------------------------------------------------------------------------
    // Functions
    //---------------------------------------------------------------------------------------------
    // BasePanelSettings reimplementation

    function selectTab(index)
    {
        if (loader.isAnimated || currentIndex == index) return;

        // NOTE: The accounts share the same page, so we wipe it on the new account.
        loader.init();

        pAnimate = true;

        if (currentIndex < index)
        {
             loader.startLeft();
        }
        else loader.startRight();

        currentIndex = index;

        pAnimate = false;
    }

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

            settings.push({ "title": item.title, "cover": item.cover });
        }

        return settings;
    }
}
