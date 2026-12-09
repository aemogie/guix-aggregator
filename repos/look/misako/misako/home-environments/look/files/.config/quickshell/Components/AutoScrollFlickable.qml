import QtQuick

Flickable {
    id: root

    property Item tracked: null
    property real revealMargin: 8

    function reveal(item) {
        if (!item || !item.visible) return
        const top = item.mapToItem(contentItem, 0, 0).y
        const bottom = top + item.height
        let y = contentY
        if (bottom + revealMargin > y + height) y = bottom + revealMargin - height
        if (top - revealMargin < y) y = top - revealMargin
        y = Math.max(0, Math.min(y, contentHeight - height))
        if (y !== contentY) contentY = y
    }

    function track(item) {
        tracked = item
        reveal(item)
    }

    function untrack(item) {
        if (tracked === item) tracked = null
    }

    clip: true
    boundsBehavior: Flickable.StopAtBounds

    onContentHeightChanged: reveal(tracked)
    onHeightChanged: reveal(tracked)
}
