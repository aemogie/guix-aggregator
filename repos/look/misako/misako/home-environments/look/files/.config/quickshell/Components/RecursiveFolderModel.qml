import QtQuick
import Qt.labs.folderlistmodel

Item {
    id: root

    property url folder
    property var nameFilters: ["*"]
    property var allFiles: []
    property bool ready: false

    signal filesReady()

    property var _selfComponent: null
    property var _children: []
    property int _pendingDirs: 0
    property int _resolvedDirs: 0

    function _getSelfComponent() {
        if (!_selfComponent) {
            _selfComponent = Qt.createComponent(Qt.resolvedUrl("RecursiveFolderModel.qml"))
        }
        return _selfComponent
    }

    function _clearChildren() {
        for (var i = 0; i < _children.length; i++) {
            if (_children[i])
                _children[i].destroy()
        }
        _children = []
    }

    function _finish() {
        ready = true
        filesReady()
    }

    function _childDone() {
        _resolvedDirs++
        if (_resolvedDirs >= _pendingDirs)
            _finish()
    }

    function _attach(c) {
        c.filesReady.connect(function() {
            root.allFiles = root.allFiles.concat(c.allFiles)
            c.destroy()
            root._childDone()
        })
    }

    function _collect() {
        _clearChildren()
        ready = false

        var found = []
        var subdirs = []

        for (var i = 0; i < _mainModel.count; i++) {
            var u = _mainModel.get(i, "fileUrl")
            if (_mainModel.isFolder(i))
                subdirs.push(u)
            else
                found.push(u.toString())
        }

        allFiles = found
        _pendingDirs = subdirs.length
        _resolvedDirs = 0

        if (subdirs.length === 0) {
            _finish()
            return
        }

        var comp = _getSelfComponent()
        if (comp.status !== Component.Ready)
            console.warn("RecursiveFolderModel component:", comp.errorString())

        for (var j = 0; j < subdirs.length; j++) {
            var child = comp.createObject(root, {
                folder: subdirs[j],
                nameFilters: root.nameFilters
            })
            if (!child) {
                console.warn("RecursiveFolderModel: child failed for",
                             subdirs[j], typeof subdirs[j], comp.errorString())
                _childDone()   // don't hang the parent forever
                continue
            }
            _children.push(child)
            _attach(child)
        }
    }

    FolderListModel {
        id: _mainModel
        folder: root.folder
        showFiles: true
        showDirs: true
        showHidden: false
        nameFilters: root.nameFilters

        onStatusChanged: {
            if (status === FolderListModel.Ready) {
                root._collect()
            } else if (status === FolderListModel.Null && root.folder.toString() !== "") {
                root._clearChildren()
                root.allFiles = []
                root._finish()
            }
        }
    }
}
