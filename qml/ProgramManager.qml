import QtQuick
import QtQml
import Win31DE

// Program Manager: the shell's main window. Program groups are document
// windows inside it; each holds program items that start applications.
DesktopWindow {
    id: progman

    signal controlPanelRequested()

    // Options menu.
    property bool autoArrange: false
    property bool minimizeOnUse: false
    property bool saveSettings: true

    property int activeGid: -1
    property int selectedIid: -1          // selected item of the active group
    property bool childMaximized: false
    property int nextId: 1
    property int nextOrder: 1
    property int revision: 0              // bumped when items are added, moved or removed
    property int groupsRevision: 0        // bumped when groups or their windows change
    property var groupWindows: ({})       // gid -> GroupWindow
    property var pendingMinimized: []     // process ids started with Run Minimized
    property var savedLayout: null        // window layout as last written to disk
    property bool loaded: false
    property bool altPending: false       // Alt went down and nothing else has yet
    property bool dragging: false
    property int editingIid: -1
    property int editingGid: -1

    readonly property alias workspace: workspace
    readonly property int cellWidth: Theme.iconSpacingX
    readonly property int cellHeight: Theme.iconSpacingY
    readonly property int iconInset: Math.floor((cellWidth - Theme.iconSize) / 2)

    // ---- Model access -----------------------------------------------------

    function groupIndex(gid) {
        for (var i = 0; i < groupsModel.count; ++i) {
            if (groupsModel.get(i).gid === gid)
                return i
        }
        return -1
    }
    function itemIndex(iid) {
        for (var i = 0; i < itemsModel.count; ++i) {
            if (itemsModel.get(i).iid === iid)
                return i
        }
        return -1
    }
    function group(gid) {
        var index = groupIndex(gid)
        return index >= 0 ? groupsModel.get(index) : null
    }
    function item(iid) {
        var index = itemIndex(iid)
        return index >= 0 ? itemsModel.get(index) : null
    }
    function itemsOf(gid) {
        var indices = []
        for (var i = 0; i < itemsModel.count; ++i) {
            if (itemsModel.get(i).gid === gid)
                indices.push(i)
        }
        return indices
    }
    // The selected item, if the active group is open and has one.
    function selectedItem() {
        var active = group(activeGid)
        var selected = item(selectedIid)
        return active && !active.minimized && selected && selected.gid === activeGid ? selected : null
    }

    function itemIconKind(icon) {
        return icon.indexOf("builtin:") === 0 ? icon.slice(8) : "program"
    }
    function itemIconSource(icon) {
        return icon === "" || icon.indexOf("builtin:") === 0 ? "" : desktopServices.iconUrl(icon)
    }

    // ---- Groups -----------------------------------------------------------

    function registerGroupWindow(gid, window) {
        var map = groupWindows
        if (window)
            map[gid] = window
        else
            delete map[gid]
        groupWindows = map
        groupsRevision++
    }
    function addGroup(name, minimized) {
        var gid = nextId++
        var slot = groupsModel.count % 6
        groupsModel.append({
            gid: gid, name: name, minimized: minimized, order: nextOrder++, selected: -1,
            gx: 6 + slot * 24, gy: 6 + slot * 24,
            gw: Math.max(240, Math.min(420, workspace.width - 40)),
            gh: Math.max(120, Math.min(220, workspace.height - 90)),
            ix: -1, iy: -1
        })
        if (minimized)
            parkGroup(gid)
        groupsRevision++
        return gid
    }
    function removeGroup(gid) {
        var indices = itemsOf(gid)
        for (var i = indices.length - 1; i >= 0; --i)
            itemsModel.remove(indices[i])
        groupsModel.remove(groupIndex(gid))
        revision++
        groupsRevision++
        if (activeGid === gid) {
            activeGid = -1
            activateTopGroup()
        }
    }
    function groupNamed(name) {
        for (var i = 0; i < groupsModel.count; ++i) {
            if (groupsModel.get(i).name.toLowerCase() === name.toLowerCase())
                return groupsModel.get(i).gid
        }
        return addGroup(name, true)
    }
    function storeGroupGeometry(gid, left, top, newWidth, newHeight) {
        var index = groupIndex(gid)
        if (index < 0)
            return
        groupsModel.setProperty(index, "gx", left)
        groupsModel.setProperty(index, "gy", top)
        groupsModel.setProperty(index, "gw", newWidth)
        groupsModel.setProperty(index, "gh", newHeight)
    }
    function storeGroupIcon(gid, left, top) {
        var index = groupIndex(gid)
        if (index < 0)
            return
        groupsModel.setProperty(index, "ix", Math.round(left))
        groupsModel.setProperty(index, "iy", Math.round(top))
    }
    // Minimized groups line up from the bottom-left of the workspace.
    function parkGroup(gid) {
        var columns = Math.max(1, Math.floor(workspace.width / cellWidth))
        for (var slot = 0; slot < 400; ++slot) {
            var left = (slot % columns) * cellWidth + iconInset
            var top = workspace.height - cellHeight * (Math.floor(slot / columns) + 1)
            var free = true
            for (var i = 0; i < groupsModel.count && free; ++i) {
                var other = groupsModel.get(i)
                free = other.gid === gid || !other.minimized || other.ix < 0
                    || Math.abs(other.ix - left) >= cellWidth || Math.abs(other.iy - top) >= cellHeight
            }
            if (free) {
                storeGroupIcon(gid, left, top)
                return
            }
        }
    }
    // True when another group's icon has taken this group's place since it
    // was opened.
    function iconPlaceTaken(gid) {
        var own = group(gid)
        for (var i = 0; i < groupsModel.count; ++i) {
            var other = groupsModel.get(i)
            if (other.gid !== gid && other.minimized && other.ix >= 0
                    && Math.abs(other.ix - own.ix) < cellWidth && Math.abs(other.iy - own.iy) < cellHeight)
                return true
        }
        return false
    }
    function activateGroup(gid) {
        var index = groupIndex(gid)
        if (index < 0)
            return
        if (activeGid !== gid || groupsModel.get(index).order !== nextOrder - 1)
            groupsModel.setProperty(index, "order", nextOrder++)
        activeGid = gid
        selectedIid = itemIndex(groupsModel.get(index).selected) >= 0 ? groupsModel.get(index).selected : -1
    }
    function activateTopGroup() {
        var best = -1
        var bestOrder = -1
        for (var i = 0; i < groupsModel.count; ++i) {
            var candidate = groupsModel.get(i)
            if (!candidate.minimized && candidate.order > bestOrder) {
                best = candidate.gid
                bestOrder = candidate.order
            }
        }
        if (best < 0 && groupsModel.count > 0)
            best = groupsModel.get(0).gid
        if (best >= 0)
            activateGroup(best)
    }
    function nextGroup(direction) {
        if (groupsModel.count === 0)
            return
        var index = groupIndex(activeGid)
        index = (index + direction + groupsModel.count) % groupsModel.count
        activateGroup(groupsModel.get(index).gid)
    }
    function minimizeGroup(gid) {
        var index = groupIndex(gid)
        if (index < 0 || groupsModel.get(index).minimized)
            return
        if (groupsModel.get(index).ix < 0 || iconPlaceTaken(gid))
            parkGroup(gid)
        if (gid === activeGid)
            childMaximized = false
        groupsModel.setProperty(index, "minimized", true)
        groupsRevision++
        if (gid === activeGid) {
            // The next open group takes over; with none, the icon stays active.
            activateTopGroup()
            if (group(activeGid).minimized)
                activeGid = gid
        }
    }
    function restoreGroup(gid) {
        var index = groupIndex(gid)
        if (index < 0)
            return
        if (groupsModel.get(index).minimized) {
            groupsModel.setProperty(index, "minimized", false)
            groupsRevision++
        } else if (gid === activeGid) {
            childMaximized = false
        }
        activateGroup(gid)
    }
    function maximizeGroup(gid) {
        var index = groupIndex(gid)
        if (index < 0)
            return
        if (groupsModel.get(index).minimized) {
            groupsModel.setProperty(index, "minimized", false)
            groupsRevision++
        }
        activateGroup(gid)
        childMaximized = true
    }
    function showGroupMenu(gid) {
        var window = groupWindows[gid]
        if (window)
            WindowManager.systemMenuRequested(window, false)
    }
    function childMenuAnchor() {
        return menuBar.mapToItem(WindowManager.overlay, 0, Theme.menuHeight)
    }
    function groupResized(gid) {
        if (autoArrange)
            arrange(gid)
    }
    function openGroups() {
        var list = []
        for (var i = 0; i < groupsModel.count; ++i) {
            if (!groupsModel.get(i).minimized)
                list.push(groupsModel.get(i))
        }
        list.sort(function (a, b) { return a.order - b.order })
        return list.map(function (entry) { return entry.gid })
    }
    function workHeight() {
        for (var i = 0; i < groupsModel.count; ++i) {
            if (groupsModel.get(i).minimized)
                return workspace.height - cellHeight
        }
        return workspace.height
    }
    function cascadeGroups() {
        childMaximized = false
        var list = openGroups()
        var stepSize = Theme.captionHeight + Theme.sizeBorder - 1
        var newWidth = Math.max(160, Math.round(workspace.width * 0.7))
        var newHeight = Math.max(90, Math.round(workHeight() * 0.65))
        var perRun = Math.max(1, Math.floor((workHeight() - newHeight) / stepSize) + 1)
        for (var i = 0; i < list.length; ++i) {
            var offset = (i % perRun) * stepSize
            groupWindows[list[i]].applyGeometry(offset, offset, newWidth, newHeight)
            groupResized(list[i])
        }
    }
    function tileGroups() {
        childMaximized = false
        var list = openGroups()
        if (list.length === 0)
            return
        var columns = Math.ceil(Math.sqrt(list.length))
        var index = 0
        for (var column = 0; column < columns; ++column) {
            var rows = Math.ceil((list.length - index) / (columns - column))
            var left = Math.round(workspace.width * column / columns)
            var right = Math.round(workspace.width * (column + 1) / columns)
            for (var row = 0; row < rows; ++row) {
                var top = Math.round(workHeight() * row / rows)
                var bottom = Math.round(workHeight() * (row + 1) / rows)
                var gid = list[index++]
                groupWindows[gid].applyGeometry(left, top, right - left, bottom - top)
                groupResized(gid)
            }
        }
    }
    // Arranges the active group's items, or the group icons when the active
    // group is itself an icon.
    function arrangeIcons() {
        var active = group(activeGid)
        if (active && !active.minimized) {
            arrange(activeGid)
            return
        }
        var minimized = []
        for (var i = 0; i < groupsModel.count; ++i) {
            if (groupsModel.get(i).minimized) {
                minimized.push(groupsModel.get(i).gid)
                groupsModel.setProperty(i, "ix", -1)
            }
        }
        for (var j = 0; j < minimized.length; ++j)
            parkGroup(minimized[j])
    }

    // ---- Items ------------------------------------------------------------

    function columnsFor(gid) {
        var window = groupWindows[gid]
        var available = window ? window.viewWidth : group(gid).gw - 10
        return Math.max(1, Math.floor(available / cellWidth))
    }
    function slotPosition(slot, columns) {
        return Qt.point((slot % columns) * cellWidth + iconInset,
                        Math.floor(slot / columns) * cellHeight + 4)
    }
    function freeSlot(gid) {
        var indices = itemsOf(gid)
        var columns = columnsFor(gid)
        for (var slot = 0; slot < 2000; ++slot) {
            var position = slotPosition(slot, columns)
            var free = true
            for (var i = 0; i < indices.length && free; ++i) {
                var other = itemsModel.get(indices[i])
                free = Math.abs(other.px - position.x) >= cellWidth / 2
                    || Math.abs(other.py - position.y) >= cellHeight / 2
            }
            if (free)
                return position
        }
        return Qt.point(iconInset, 4)
    }
    function arrange(gid) {
        var indices = itemsOf(gid)
        var columns = columnsFor(gid)
        for (var i = 0; i < indices.length; ++i) {
            var position = slotPosition(i, columns)
            itemsModel.setProperty(indices[i], "px", position.x)
            itemsModel.setProperty(indices[i], "py", position.y)
        }
        revision++
    }
    // Size of the area a group's items cover, for its scroll bars.
    function extent(gid) {
        var right = 0
        var bottom = 0
        for (var i = 0; i < itemsModel.count; ++i) {
            var entry = itemsModel.get(i)
            if (entry.gid !== gid)
                continue
            right = Math.max(right, entry.px + Theme.iconSize + iconInset)
            bottom = Math.max(bottom, entry.py + cellHeight - 6)
        }
        return Qt.size(right, bottom)
    }
    function addItem(gid, values, position) {
        var iid = nextId++
        var place = position ? position : freeSlot(gid)
        itemsModel.append({
            iid: iid, gid: gid,
            name: String(values.name || ""),
            command: String(values.command || ""),
            workingDir: String(values.workingDir || ""),
            icon: String(values.icon || "builtin:program"),
            runMinimized: values.runMinimized === true,
            terminal: values.terminal === true,
            px: place.x, py: place.y
        })
        revision++
        return iid
    }
    function removeItem(iid) {
        var index = itemIndex(iid)
        if (index < 0)
            return
        var gid = itemsModel.get(index).gid
        itemsModel.remove(index)
        if (selectedIid === iid)
            selectedIid = -1
        if (autoArrange)
            arrange(gid)
        revision++
    }
    function copyOf(entry) {
        return { name: entry.name, command: entry.command, workingDir: entry.workingDir,
                 icon: entry.icon, runMinimized: entry.runMinimized, terminal: entry.terminal }
    }
    function selectItem(iid) {
        var entry = item(iid)
        if (!entry)
            return
        if (activeGid !== entry.gid)
            activateGroup(entry.gid)
        selectedIid = iid
        groupsModel.setProperty(groupIndex(entry.gid), "selected", iid)
    }
    function reveal(iid) {
        var entry = item(iid)
        var window = entry ? groupWindows[entry.gid] : null
        if (window)
            window.ensureVisible(entry.px - iconInset, entry.py - 4,
                                 entry.px + Theme.iconSize + iconInset, entry.py + cellHeight - 6)
    }
    function moveItemTo(iid, gid, position) {
        var index = itemIndex(iid)
        var source = itemsModel.get(index).gid
        var place = position ? position : freeSlot(gid)
        itemsModel.setProperty(index, "gid", gid)
        itemsModel.setProperty(index, "px", place.x)
        itemsModel.setProperty(index, "py", place.y)
        if (selectedIid === iid)
            selectedIid = -1
        if (autoArrange) {
            arrange(source)
            arrange(gid)
        }
        revision++
    }
    function moveSelection(dx, dy) {
        var active = group(activeGid)
        if (!active)
            return
        if (active.minimized) {
            nextGroup(dx + dy > 0 ? 1 : -1)
            return
        }
        var indices = itemsOf(activeGid)
        if (indices.length === 0)
            return
        var current = selectedItem()
        var best = -1
        if (!current) {
            best = itemsModel.get(indices[0]).iid
        } else {
            var bestScore = Infinity
            for (var i = 0; i < indices.length; ++i) {
                var entry = itemsModel.get(indices[i])
                var along = dx !== 0 ? (entry.px - current.px) * dx : (entry.py - current.py) * dy
                var across = dx !== 0 ? Math.abs(entry.py - current.py) : Math.abs(entry.px - current.px)
                if (entry.iid === current.iid || along <= 0)
                    continue
                var score = along + 3 * across
                if (score < bestScore) {
                    bestScore = score
                    best = entry.iid
                }
            }
        }
        if (best >= 0) {
            selectItem(best)
            reveal(best)
        }
    }
    function selectByLetter(letter) {
        var indices = itemsOf(activeGid)
        var active = group(activeGid)
        if (!active || active.minimized || indices.length === 0)
            return
        var start = 0
        for (var i = 0; i < indices.length; ++i) {
            if (itemsModel.get(indices[i]).iid === selectedIid)
                start = i + 1
        }
        for (var step = 0; step < indices.length; ++step) {
            var entry = itemsModel.get(indices[(start + step) % indices.length])
            if (entry.name.toLowerCase().indexOf(letter) === 0) {
                selectItem(entry.iid)
                reveal(entry.iid)
                return
            }
        }
    }

    // ---- Dragging items between groups -------------------------------------

    function dragMove(iid, point) {
        var entry = item(iid)
        if (!entry)
            return
        dragProxy.icon = entry.icon
        dragProxy.x = Math.round(point.x)
        dragProxy.y = Math.round(point.y)
        dragging = true
    }
    function dragCancel() { dragging = false }
    // Group under a point of the overlay: an open window first, then an icon.
    function groupAt(point) {
        var spot = workspace.mapFromItem(WindowManager.overlay, point.x + Theme.iconSize / 2,
                                         point.y + Theme.iconSize / 2)
        if (spot.x < 0 || spot.y < 0 || spot.x >= workspace.width || spot.y >= workspace.height)
            return -1
        if (childMaximized)
            return activeGid
        var best = -1
        var bestOrder = -1
        for (var i = 0; i < groupsModel.count; ++i) {
            var open = groupsModel.get(i)
            if (!open.minimized && open.order > bestOrder && spot.x >= open.gx && spot.x < open.gx + open.gw
                    && spot.y >= open.gy && spot.y < open.gy + open.gh) {
                best = open.gid
                bestOrder = open.order
            }
        }
        if (best >= 0)
            return best
        for (var j = 0; j < groupsModel.count; ++j) {
            var icon = groupsModel.get(j)
            if (icon.minimized && spot.x >= icon.ix - iconInset && spot.x < icon.ix - iconInset + cellWidth
                    && spot.y >= icon.iy && spot.y < icon.iy + cellHeight)
                return icon.gid
        }
        return -1
    }
    function dragDrop(iid, point, copy) {
        dragging = false
        var entry = item(iid)
        var target = groupAt(point)
        if (!entry || target < 0)
            return
        var position = null
        if (!group(target).minimized && !autoArrange) {
            var local = groupWindows[target].itemLayer.mapFromItem(WindowManager.overlay, point.x, point.y)
            position = Qt.point(Math.max(0, Math.round(local.x)), Math.max(0, Math.round(local.y)))
        }
        if (copy) {
            addItem(target, copyOf(entry), position)
            if (autoArrange)
                arrange(target)
        } else if (target === entry.gid) {
            if (position) {
                itemsModel.setProperty(itemIndex(iid), "px", position.x)
                itemsModel.setProperty(itemIndex(iid), "py", position.y)
                revision++
            }
        } else {
            moveItemTo(iid, target, position)
        }
        saveContents()
    }

    // ---- Starting programs -------------------------------------------------

    function run(command, workingDir, terminal, minimized) {
        if (command.indexOf("win31de:") === 0) {
            internalCommand(command.slice(8))
            return
        }
        var processId = desktopServices.launch(command, workingDir, terminal)
        if (processId > 0)
            WindowManager.showBusy()
        if (processId <= 0)
            return
        if (minimized)
            pendingMinimized = pendingMinimized.concat([processId])
        if (minimizeOnUse)
            WindowManager.minimize(progman)
    }
    // True, once, for a process that was started with Run Minimized.
    function claimMinimized(processId) {
        var index = pendingMinimized.indexOf(processId)
        if (index < 0)
            return false
        pendingMinimized = pendingMinimized.filter(function (entry) { return entry !== processId })
        return true
    }
    function openItem(iid) {
        var entry = item(iid)
        if (entry)
            run(entry.command, entry.workingDir, entry.terminal, entry.runMinimized)
    }
    function openSelection() {
        var active = group(activeGid)
        if (!active)
            return
        if (active.minimized)
            restoreGroup(activeGid)
        else if (selectedItem())
            openItem(selectedIid)
    }
    // Ends the session: "logout", "shutdown" or "restart".
    function endSession(action) {
        if (saveSettings)
            save(true)
        desktopServices.endSession(action)
    }
    function internalCommand(name) {
        if (name === "control") {
            controlPanelRequested()
        } else if (name === "setup") {
            var added = importApplications()
            saveContents()
            messageBox.ask("Set Up Applications",
                           added === 0 ? "No new applications were found."
                                       : added === 1 ? "One application was added to Program Manager."
                                                     : added + " applications were added to Program Manager.",
                           ["OK"], null)
        }
    }
    // X11 programs can only start once XWayland has a display for them.
    property bool startupWaiting: false
    function runStartupGroup() {
        if (xwayland.starting) {
            startupWaiting = true
            return
        }
        startupWaiting = false
        for (var i = 0; i < groupsModel.count; ++i) {
            var candidate = groupsModel.get(i)
            if (candidate.name.toLowerCase().replace(/\s+/g, "") !== "startup")
                continue
            var indices = itemsOf(candidate.gid)
            for (var j = 0; j < indices.length; ++j) {
                var entry = itemsModel.get(indices[j])
                var processId = desktopServices.launch(entry.command, entry.workingDir, entry.terminal)
                if (processId > 0 && entry.runMinimized)
                    pendingMinimized = pendingMinimized.concat([processId])
            }
        }
    }

    // ---- Installed applications ---------------------------------------------

    // Main and Accessories are as in Windows. Everything else is sorted the
    // way desktop menus sort it, by the categories an application declares.
    readonly property var categoryGroups: ({
        "Development": "Development", "Education": "Education", "Graphics": "Graphics",
        "Network": "Internet", "AudioVideo": "Multimedia", "Audio": "Multimedia", "Video": "Multimedia",
        "Office": "Office", "Science": "Science"
    })
    // The order new groups are made in, and so the order of their icons.
    readonly property var groupOrder: ["Main", "Accessories", "Games", "StartUp", "Development", "Education",
                                       "Graphics", "Internet", "Multimedia", "Office", "Science", "Applications"]

    function groupNameForCategories(categories) {
        function has(name) { return categories.indexOf(name) >= 0 }
        if (has("TerminalEmulator") || has("FileManager") || has("Settings") || has("System")
                || has("PackageManager"))
            return "Main"
        if (has("Game"))
            return "Games"
        // The first category that names a group; an application lists its
        // main one first.
        for (var i = 0; i < categories.length; ++i) {
            var name = categoryGroups[categories[i]]
            if (name)
                return name
        }
        if (has("Utility") || has("Accessibility"))
            return "Accessories"
        return "Applications"
    }
    // Makes the groups in `names` that do not exist yet, in the usual order.
    function ensureGroups(names) {
        var wanted = names.slice().sort(function (a, b) {
            return groupOrder.indexOf(a) - groupOrder.indexOf(b)
        })
        for (var i = 0; i < wanted.length; ++i)
            groupNamed(wanted[i])
    }
    // Adds a program item for every installed application that has none yet.
    function importApplications() {
        desktopServices.rescanApplications()
        var known = {}
        for (var i = 0; i < itemsModel.count; ++i)
            known[itemsModel.get(i).command] = true
        var applications = desktopServices.applications()
        var fresh = []
        var names = []
        for (var j = 0; j < applications.length; ++j) {
            var entry = applications[j]
            if (known[entry.command])
                continue
            known[entry.command] = true
            var name = groupNameForCategories(entry.categories)
            if (names.indexOf(name) < 0)
                names.push(name)
            fresh.push({ group: name, entry: entry })
        }
        ensureGroups(names)
        for (var k = 0; k < fresh.length; ++k) {
            var application = fresh[k].entry
            addItem(groupNamed(fresh[k].group), {
                name: application.name, command: application.command, workingDir: application.workingDir,
                icon: application.icon !== "" ? application.icon : "builtin:program",
                terminal: application.terminal
            })
        }
        return fresh.length
    }
    // Earlier versions put every application that was not a tool or a game
    // into one Applications group. This sorts that group into the others,
    // once; what the system no longer knows about stays where it is.
    function sortApplicationsGroup() {
        var source = -1
        for (var g = 0; g < groupsModel.count; ++g) {
            if (groupsModel.get(g).name.toLowerCase() === "applications")
                source = groupsModel.get(g).gid
        }
        if (source < 0)
            return
        var categories = {}
        var applications = desktopServices.applications()
        for (var a = 0; a < applications.length; ++a)
            categories[applications[a].command] = applications[a].categories
        var moves = []
        var names = []
        var indices = itemsOf(source)
        for (var i = 0; i < indices.length; ++i) {
            var entry = itemsModel.get(indices[i])
            if (!categories[entry.command])
                continue
            var name = groupNameForCategories(categories[entry.command])
            if (name === "Applications")
                continue
            if (names.indexOf(name) < 0)
                names.push(name)
            moves.push({ iid: entry.iid, group: name })
        }
        if (moves.length === 0)
            return
        ensureGroups(names)
        for (var m = 0; m < moves.length; ++m)
            moveItemTo(moves[m].iid, groupNamed(moves[m].group), null)
        if (itemsOf(source).length === 0)
            removeGroup(source)
        else
            arrange(source)
    }
    function createDefaults() {
        var main = addGroup("Main", false)
        var accessories = addGroup("Accessories", true)
        addGroup("Games", true)
        addGroup("StartUp", true)
        addItem(main, { name: "Set Up Applications", command: "win31de:setup", icon: "builtin:setup" })
        var demo = desktopServices.demoClientCommand()
        if (demo !== "")
            addItem(accessories, { name: "Demo Client", command: demo, icon: "builtin:demo" })
        importApplications()
        // After the imported programs, which keep the places they had.
        addItem(main, { name: "Control Panel", command: "win31de:control", icon: "builtin:control" })
        activateGroup(main)
    }

    // ---- Saved state ---------------------------------------------------------

    function snapshotLayout() {
        var groups = {}
        for (var i = 0; i < groupsModel.count; ++i) {
            var entry = groupsModel.get(i)
            groups[entry.gid] = { x: entry.gx, y: entry.gy, width: entry.gw, height: entry.gh,
                                  minimized: entry.minimized, order: entry.order,
                                  iconX: entry.ix, iconY: entry.iy }
        }
        var normal = maximized ? normalGeometry : Qt.rect(x, y, width, height)
        return {
            window: { x: normal.x, y: normal.y, width: normal.width, height: normal.height },
            childMaximized: childMaximized, activeGid: activeGid, groups: groups
        }
    }
    // Group and item contents are always written. Window positions are only
    // refreshed when `withLayout` is set: on exit, if Save Settings on Exit
    // is checked.
    function save(withLayout) {
        if (!loaded)
            return
        if (withLayout || savedLayout === null)
            savedLayout = snapshotLayout()
        var current = snapshotLayout()
        var groups = []
        for (var i = 0; i < groupsModel.count; ++i) {
            var entry = groupsModel.get(i)
            var layout = savedLayout.groups[entry.gid] || current.groups[entry.gid]
            groups.push({ gid: entry.gid, name: entry.name, selected: entry.selected,
                          x: layout.x, y: layout.y, width: layout.width, height: layout.height,
                          minimized: layout.minimized, order: layout.order,
                          iconX: layout.iconX, iconY: layout.iconY })
        }
        var items = []
        for (var j = 0; j < itemsModel.count; ++j) {
            var program = itemsModel.get(j)
            items.push({ iid: program.iid, gid: program.gid, name: program.name, command: program.command,
                         workingDir: program.workingDir, icon: program.icon,
                         runMinimized: program.runMinimized, terminal: program.terminal,
                         x: program.px, y: program.py })
        }
        desktopServices.saveState({
            version: 3, nextId: nextId,
            options: { autoArrange: autoArrange, minimizeOnUse: minimizeOnUse, saveSettings: saveSettings },
            window: savedLayout.window, childMaximized: savedLayout.childMaximized,
            activeGid: savedLayout.activeGid, groups: groups, items: items
        })
    }
    function saveContents() { save(false) }
    function load() {
        var state = desktopServices.loadState()
        var firstRun = !state.groups || state.groups.length === 0
        if (firstRun) {
            createDefaults()
        } else {
            var options = state.options || {}
            autoArrange = options.autoArrange === true
            minimizeOnUse = options.minimizeOnUse === true
            saveSettings = options.saveSettings !== false
            if (state.window && state.window.width >= minimumWidth && state.window.height >= minimumHeight) {
                x = state.window.x
                y = state.window.y
                width = state.window.width
                height = state.window.height
            }
            var highest = 0
            for (var i = 0; i < state.groups.length; ++i) {
                var saved = state.groups[i]
                groupsModel.append({
                    gid: saved.gid, name: String(saved.name), minimized: saved.minimized === true,
                    order: saved.order || i + 1, selected: saved.selected === undefined ? -1 : saved.selected,
                    gx: saved.x, gy: saved.y, gw: saved.width, gh: saved.height,
                    ix: saved.iconX === undefined ? -1 : saved.iconX,
                    iy: saved.iconY === undefined ? -1 : saved.iconY
                })
                highest = Math.max(highest, saved.gid)
                nextOrder = Math.max(nextOrder, (saved.order || i + 1) + 1)
            }
            var entries = state.items || []
            for (var j = 0; j < entries.length; ++j) {
                var program = entries[j]
                itemsModel.append({
                    iid: program.iid, gid: program.gid, name: String(program.name),
                    command: String(program.command), workingDir: String(program.workingDir || ""),
                    icon: String(program.icon || "builtin:program"),
                    runMinimized: program.runMinimized === true, terminal: program.terminal === true,
                    px: program.x, py: program.y
                })
                highest = Math.max(highest, program.iid)
            }
            nextId = Math.max(state.nextId || 1, highest + 1)
            for (var k = 0; k < groupsModel.count; ++k) {
                if (groupsModel.get(k).minimized && groupsModel.get(k).ix < 0)
                    parkGroup(groupsModel.get(k).gid)
            }
            revision++
            groupsRevision++
            if (groupIndex(state.activeGid) >= 0)
                activateGroup(state.activeGid)
            else
                activateTopGroup()
            childMaximized = state.childMaximized === true && !group(activeGid).minimized
        }
        loaded = true
        savedLayout = snapshotLayout()
        // Groups saved before there was a Control Panel are given one, once.
        var older = !firstRun && !(state.version >= 2)
        if (older) {
            for (var m = 0; m < groupsModel.count; ++m) {
                if (groupsModel.get(m).name.toLowerCase() === "main") {
                    addItem(groupsModel.get(m).gid, { name: "Control Panel", command: "win31de:control",
                                                      icon: "builtin:control" })
                    break
                }
            }
        }
        // And those saved before applications had groups of their own.
        var unsorted = !firstRun && !(state.version >= 3)
        if (unsorted)
            sortApplicationsGroup()
        if (firstRun || older || unsorted)
            save(firstRun)
    }

    // ---- Commands ------------------------------------------------------------

    function newObject() {
        var active = group(activeGid)
        newDialog.show(!(active && !active.minimized))
    }
    function showProperties() {
        var active = group(activeGid)
        if (!active)
            return
        var selected = selectedItem()
        if (selected) {
            editingIid = selected.iid
            itemDialog.show(copyOf(selected))
        } else {
            editingGid = active.gid
            groupDialog.show(active.name)
        }
    }
    function deleteSelection() {
        var active = group(activeGid)
        if (!active)
            return
        var selected = selectedItem()
        if (selected) {
            var iid = selected.iid
            messageBox.ask("Delete", "Are you sure you want to delete the item '" + selected.name + "'?",
                           ["&Yes", "&No"], function (choice) {
                if (choice === 0) {
                    removeItem(iid)
                    saveContents()
                }
            })
        } else {
            var gid = active.gid
            messageBox.ask("Delete", "Are you sure you want to delete the group '" + active.name + "'?",
                           ["&Yes", "&No"], function (choice) {
                if (choice === 0) {
                    removeGroup(gid)
                    saveContents()
                }
            })
        }
    }
    function moveCopy(copy) {
        var selected = selectedItem()
        if (!selected)
            return
        var names = []
        var ids = []
        for (var i = 0; i < groupsModel.count; ++i) {
            var candidate = groupsModel.get(i)
            if (copy || candidate.gid !== selected.gid) {
                names.push(candidate.name)
                ids.push(candidate.gid)
            }
        }
        if (ids.length === 0)
            return
        editingIid = selected.iid
        moveCopyDialog.show(copy, selected.name, group(selected.gid).name, names, ids)
    }
    function trigger(action) {
        if (action === "new") newObject()
        else if (action === "open") openSelection()
        else if (action === "move") moveCopy(false)
        else if (action === "copy") moveCopy(true)
        else if (action === "delete") deleteSelection()
        else if (action === "properties") showProperties()
        else if (action === "run") runDialog.show()
        else if (action === "exit") exitDialog.show()
        else if (action === "autoArrange") {
            autoArrange = !autoArrange
            if (autoArrange) {
                for (var i = 0; i < groupsModel.count; ++i)
                    arrange(groupsModel.get(i).gid)
            }
            saveContents()
        } else if (action === "minimizeOnUse") {
            minimizeOnUse = !minimizeOnUse
            saveContents()
        } else if (action === "saveSettings") {
            saveSettings = !saveSettings
            saveContents()
        } else if (action === "cascade") cascadeGroups()
        else if (action === "tile") tileGroups()
        else if (action === "arrange") arrangeIcons()
        else if (action === "about") aboutDialog.show()
        else if (action.indexOf("group:") === 0) {
            var gid = parseInt(action.slice(6))
            if (group(gid).minimized)
                restoreGroup(gid)
            else
                activateGroup(gid)
        }
    }
    function keyLetter(event) {
        var letter = WindowManager.keyLetter(event)
        return /^[a-z0-9]$/.test(letter) ? letter : ""
    }

    readonly property var menus: {
        groupsRevision
        var active = group(activeGid)
        var hasItem = selectedItem() !== null
        var windowItems = [
            { label: "&Cascade", shortcut: "Shift+F5", action: "cascade" },
            { label: "&Tile", shortcut: "Shift+F4", action: "tile" },
            { label: "&Arrange Icons", action: "arrange" }
        ]
        if (groupsModel.count > 0)
            windowItems.push({ separator: true })
        for (var i = 0; i < groupsModel.count; ++i) {
            var entry = groupsModel.get(i)
            windowItems.push({ label: (i < 9 ? "&" : "") + (i + 1) + " " + entry.name,
                               action: "group:" + entry.gid, checked: entry.gid === activeGid })
        }
        return [
            { label: "&File", items: [
                { label: "&New...", action: "new" },
                { label: "&Open", shortcut: "Enter", action: "open", enabled: active !== null },
                { label: "&Move...", shortcut: "F7", action: "move", enabled: hasItem && groupsModel.count > 1 },
                { label: "&Copy...", shortcut: "F8", action: "copy", enabled: hasItem },
                { label: "&Delete", shortcut: "Del", action: "delete", enabled: active !== null },
                { label: "&Properties...", shortcut: "Alt+Enter", action: "properties", enabled: active !== null },
                { separator: true },
                { label: "&Run...", action: "run" },
                { separator: true },
                { label: "E&xit Windows...", action: "exit" }
            ] },
            { label: "&Options", items: [
                { label: "&Auto Arrange", action: "autoArrange", checked: autoArrange },
                { label: "&Minimize on Use", action: "minimizeOnUse", checked: minimizeOnUse },
                { label: "&Save Settings on Exit", action: "saveSettings", checked: saveSettings }
            ] },
            { label: "&Window", items: windowItems },
            { label: "&Help", items: [
                { label: "&Contents", action: "help", enabled: false },
                { label: "&Search for Help on...", action: "help", enabled: false },
                { separator: true },
                { label: "&How to Use Help", action: "help", enabled: false },
                { label: "&Windows Tutorial", action: "help", enabled: false },
                { separator: true },
                { label: "&About Program Manager...", action: "about" }
            ] }
        ]
    }

    function requestClose() { exitDialog.show() }

    title: {
        groupsRevision
        var active = group(activeGid)
        return childMaximized && active && !active.minimized ? "Program Manager - [" + active.name + "]"
                                                             : "Program Manager"
    }
    iconKind: "progman"
    x: 48
    y: 36
    width: 640
    height: 440
    minimumWidth: 240
    minimumHeight: topInset + bottomInset + 80
    clientColor: Theme.appWorkspace

    onActiveFocusChanged: altPending = false
    Component.onCompleted: {
        load()
        Qt.callLater(runStartupGroup)
    }

    Connections {
        target: xwayland
        function onStartingChanged() {
            if (!xwayland.starting && progman.startupWaiting)
                progman.runStartupGroup()
        }
    }

    Connections {
        target: WindowManager
        function onDismissPopups() { progman.altPending = false }
    }

    ListModel { id: groupsModel }
    ListModel { id: itemsModel }

    MenuBar {
        id: menuBar
        width: parent.width
        height: implicitHeight
        z: 2
        menus: progman.menus
        leading: progman.childMaximized ? Theme.captionButton + 1 : 0
        onTriggered: (action) => progman.trigger(action)
        onClosed: WindowManager.refocus()

        // A maximized group's system-menu box and restore button move here.
        Rectangle {
            visible: progman.childMaximized
            width: Theme.captionButton
            height: Theme.menuHeight
            color: Theme.buttonFace

            PixelGlyph {
                rows: Glyphs.systemMenuChild
                colors: ({ "#": Theme.windowFrame, "W": Theme.buttonHighlight, "s": Theme.buttonShadow })
                x: 6
                y: 7
                width: implicitWidth
                height: implicitHeight
            }
            MouseArea {
                anchors.fill: parent
                onClicked: progman.showGroupMenu(progman.activeGid)
                onDoubleClicked: progman.minimizeGroup(progman.activeGid)
            }
        }
        Rectangle {
            visible: progman.childMaximized
            x: Theme.captionButton
            width: 1
            height: Theme.menuHeight
            color: Theme.windowFrame
        }
        CaptionButton {
            visible: progman.childMaximized
            x: parent.width - width
            kind: "restore"
            onClicked: progman.restoreGroup(progman.activeGid)
        }
    }

    Item {
        id: workspace
        y: menuBar.height
        width: parent.width
        height: parent.height - y
        clip: true

        Repeater {
            model: groupsModel
            GroupIcon { manager: progman }
        }
        Repeater {
            model: groupsModel
            GroupWindow { manager: progman }
        }
    }

    Instantiator {
        model: itemsModel
        delegate: ProgramItem { manager: progman }
    }

    AppIcon {
        id: dragProxy
        property string icon: ""
        parent: WindowManager.overlay
        visible: progman.dragging
        z: 500
        source: progman.itemIconSource(icon)
        kind: progman.itemIconKind(icon)
    }

    NewObjectDialog {
        id: newDialog
        onChosen: (wantGroup) => {
            if (wantGroup) {
                progman.editingGid = -1
                groupDialog.show("")
            } else {
                progman.editingIid = -1
                itemDialog.show({ icon: "builtin:program" })
            }
        }
    }
    GroupDialog {
        id: groupDialog
        onApplied: (name) => {
            if (progman.editingGid < 0) {
                progman.activateGroup(progman.addGroup(name, false))
            } else {
                groupsModel.setProperty(progman.groupIndex(progman.editingGid), "name", name)
                progman.groupsRevision++
            }
            progman.saveContents()
        }
    }
    ItemDialog {
        id: itemDialog
        manager: progman
        browseDialog: browseDialog
        iconDialog: iconDialog
        onApplied: (values) => {
            if (progman.editingIid < 0) {
                if (groupsModel.count === 0)
                    progman.activateGroup(progman.addGroup("Applications", false))
                var created = progman.addItem(progman.activeGid, values)
                if (progman.autoArrange)
                    progman.arrange(progman.activeGid)
                progman.selectItem(created)
                progman.reveal(created)
            } else {
                var index = progman.itemIndex(progman.editingIid)
                for (var key in values)
                    itemsModel.setProperty(index, key, values[key])
            }
            progman.saveContents()
        }
    }
    IconDialog {
        id: iconDialog
        manager: progman
        browseDialog: browseDialog
    }
    BrowseDialog { id: browseDialog }
    MoveCopyDialog {
        id: moveCopyDialog
        onChosen: (gid, copying) => {
            var entry = progman.item(progman.editingIid)
            if (!entry)
                return
            if (copying) {
                progman.addItem(gid, progman.copyOf(entry))
                if (progman.autoArrange)
                    progman.arrange(gid)
            } else {
                progman.moveItemTo(entry.iid, gid, null)
            }
            progman.saveContents()
        }
    }
    RunDialog {
        id: runDialog
        browseDialog: browseDialog
        onRun: (command, minimized, terminal) => progman.run(command, "", terminal, minimized)
    }
    ExitDialog {
        id: exitDialog
        onConfirmed: (action) => progman.endSession(action)
    }
    AboutDialog { id: aboutDialog }
    MessageDialog { id: messageBox }

    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Alt) {
            altPending = true
            return
        }
        altPending = false
        var alt = (event.modifiers & Qt.AltModifier) !== 0
        var control = (event.modifiers & Qt.ControlModifier) !== 0
        var shift = (event.modifiers & Qt.ShiftModifier) !== 0
        var letter = keyLetter(event)

        if (alt && !control) {
            if (event.key === Qt.Key_Minus) showGroupMenu(activeGid)
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) showProperties()
            else if (letter === "" || !menuBar.openMnemonic(letter)) return
        } else if (control) {
            if (event.key === Qt.Key_F6 || event.key === Qt.Key_Tab) nextGroup(shift ? -1 : 1)
            else if (event.key === Qt.Key_Backtab) nextGroup(-1)
            else if (event.key === Qt.Key_F4) minimizeGroup(activeGid)
            else return
        } else if (shift && event.key === Qt.Key_F5) cascadeGroups()
        else if (shift && event.key === Qt.Key_F4) tileGroups()
        else if (event.key === Qt.Key_F10) menuBar.arm(0)
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) openSelection()
        else if (event.key === Qt.Key_Delete) deleteSelection()
        else if (event.key === Qt.Key_F7) moveCopy(false)
        else if (event.key === Qt.Key_F8) moveCopy(true)
        else if (event.key === Qt.Key_Left) moveSelection(-1, 0)
        else if (event.key === Qt.Key_Right) moveSelection(1, 0)
        else if (event.key === Qt.Key_Up) moveSelection(0, -1)
        else if (event.key === Qt.Key_Down) moveSelection(0, 1)
        else if (letter !== "") selectByLetter(letter)
        else return
        event.accepted = true
    }
    Keys.onReleased: (event) => {
        if (event.key === Qt.Key_Alt && altPending) {
            // Alt on its own highlights the first menu and waits for a key.
            altPending = false
            menuBar.arm(0)
            event.accepted = true
        }
    }
}
