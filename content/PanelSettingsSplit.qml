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
    id: panelSettingsSplit

    //---------------------------------------------------------------------------------------------
    // Properties
    //---------------------------------------------------------------------------------------------

    property int minimumHeight: st.dp320

    //---------------------------------------------------------------------------------------------
    // Aliases
    //---------------------------------------------------------------------------------------------

    /* read */ property alias page: loader.item

    //---------------------------------------------------------------------------------------------
    // Settings
    //---------------------------------------------------------------------------------------------

    loader: loader

    //---------------------------------------------------------------------------------------------
    // Events
    //---------------------------------------------------------------------------------------------

    Component.onCompleted: loadSettings()

    //---------------------------------------------------------------------------------------------
    // Functions
    //---------------------------------------------------------------------------------------------

    function loadSettings()
    {
        model.clear();

        var settings = getSettings();

//#QT_4
        // NOTE Qt4: We can only append items one by one.
        for (/* var */ i = 0; i < settings.length; i++)
        {
            model.append(settings[i]);
        }
//#ELSE
        // NOTE: It's probably better to append everything at once.
        model.append(settings);

        // NOTE: Clearing the model resets the currentIndex so we bind it again.
        list.currentIndex = Qt.binding(function() { return panelSettingsSplit.currentIndex; });
//#END
    }

    //---------------------------------------------------------------------------------------------
    // BasePanelSettings reimplementation

    function getWidth()
    {
        var item = loader.item;

        if (item)
        {
             return borderSizeWidth + list.width + border.size + item.contentWidth;
        }
        else return borderSizeWidth + list.width;
    }

    function getHeight()
    {
        var size;

        var item = loader.item;

        if (item)
        {
             size = Math.min(loader.y + borderSizeHeight + item.contentHeight, gui.panelHeight);
        }
        else size = Math.min(loader.y + borderSizeHeight, gui.panelHeight);

        return Math.max(size, Math.max(minimumHeight, list.count * list.itemSize - st.border_size)
                              + borderSizeHeight);
    }

    //---------------------------------------------------------------------------------------------
    // Children
    //---------------------------------------------------------------------------------------------

    LoaderWipe
    {
        id: loader

        anchors.left  : parent.left
        anchors.right : border.left
        anchors.top   : parent.top
        anchors.bottom: parent.bottom
    }

    BorderVertical
    {
        id: border

        anchors.right: list.left
    }

    List
    {
        id: list

        anchors.right: parent.right

        // NOTE: We adjust the size to fit the BarControls buttons section.
        width: st.dp180

        currentIndex: panelSettingsSplit.currentIndex

        model: ListModel { id: model }

        delegate: ComponentListFull
        {
            // NOTE: A setting can have a cover that fills the row height and keeps its colors.
            icon: (typeof cover != "undefined") ? cover : ""

            text: title

            itemText.anchors.leftMargin: (itemIcon.width) ? background.height + st.dp8
                                                          : st.dp8

            itemIcon.sourceSize: Qt.size(background.height, background.height)

            itemIcon.defaultSize: st.size16x16

            itemIcon.sourceDefault: (typeof cover != "undefined") ? st.icon16x16_feed : ""

            itemIcon.enableFilter: itemIcon.isSourceDefault

            function onPress()
            {
//#QT_4
                selectTab(index);
//#ELSE
                Qt.callLater(selectTab, index);
//#END
            }
        }
    }
}
