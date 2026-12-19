require "axmol.init"

local function main()
    -- =========================================================================
    -- 1. SETUP & LAYOUT MEASUREMENTS
    -- =========================================================================
    local director = ax.Director:getInstance()
    local winSize  = director:getWinSize()
    local scene    = ax.Scene:create()

    local fileUtils = ax.FileUtils:getInstance()
    local baseDir   = fileUtils:getWritablePath() -- App's private writable folder

    local headerHeight  = 80
    local consoleHeight = 170
    local padding       = 14

    -- =========================================================================
    -- 2. BACKGROUND & TOP HEADER BAR
    -- =========================================================================
    local bg = ax.LayerColor:create(ax.c4b(30, 30, 30, 255))
    scene:addChild(bg)

    local header = ax.LayerColor:create(ax.c4b(45, 45, 45, 255), winSize.width, headerHeight)
    header:setPosition(0, winSize.height - headerHeight)
    scene:addChild(header)

    -- Editable filename box (type ANY extension: .lua, .py, .html, .json, .txt)
    local fileNameInput = axui.TextField:create("filename.ext", "Courier", 22)
    fileNameInput:setString("main.lua")
    fileNameInput:setMaxLengthEnabled(true)
    fileNameInput:setMaxLength(40)
    fileNameInput:setAnchorPoint(ax.p(0, 0.5))
    fileNameInput:setPosition(padding, headerHeight / 2)
    fileNameInput:setTextColor(ax.c4b(240, 240, 240, 255))
    header:addChild(fileNameInput)

    -- =========================================================================
    -- 3. MAIN CODE EDITOR
    -- =========================================================================
    local editorHeight = winSize.height - headerHeight - consoleHeight - (padding * 2)

    local editor = axui.TextField:create("Write or edit code here...", "Courier", 22)
    editor:setMaxLengthEnabled(false)
    editor:setTextAreaSize(ax.size(winSize.width - (padding * 2), editorHeight))
    editor:setAnchorPoint(ax.p(0, 1))
    editor:setPosition(padding, winSize.height - headerHeight - padding)
    editor:setTextColor(ax.c4b(220, 220, 170, 255))
    editor:setPlaceHolderColor(ax.c4b(110, 110, 110, 255))
    scene:addChild(editor)

    -- =========================================================================
    -- 4. BOTTOM OUTPUT / STATUS CONSOLE
    -- =========================================================================
    local consoleBg = ax.LayerColor:create(ax.c4b(20, 20, 20, 255), winSize.width, consoleHeight)
    consoleBg:setPosition(0, 0)
    scene:addChild(consoleBg)

    local divider = ax.LayerColor:create(ax.c4b(70, 70, 70, 255), winSize.width, 2)
    divider:setPosition(0, consoleHeight - 2)
    consoleBg:addChild(divider)

    local consoleLabel = ax.Label:createWithSystemFont("Ready.", "Courier", 18)
    consoleLabel:setAnchorPoint(ax.p(0, 1))
    consoleLabel:setPosition(padding, consoleHeight - padding)
    consoleLabel:setDimensions(winSize.width - (padding * 2), consoleHeight - (padding * 2))
    consoleLabel:setTextColor(ax.c4b(150, 220, 150, 255))
    consoleBg:addChild(consoleLabel)

    -- Helper to update console text and color easily
    local function logConsole(text, isError)
        if isError then
            consoleLabel:setTextColor(ax.c4b(255, 110, 110, 255))
        else
            consoleLabel:setTextColor(ax.c4b(150, 220, 150, 255))
        end
        consoleLabel:setString(text)
    end

    -- Helper to get the full path from whatever filename is in the top bar
    local function getCurrentPath()
        local name = fileNameInput:getString()
        if name == "" then name = "untitled.txt" end
        return baseDir .. name, name
    end

    -- Load starter file on launch if it exists
    local startPath = baseDir .. "main.lua"
    if fileUtils:isFileExist(startPath) then
        editor:setString(fileUtils:getStringFromFile(startPath))
    else
        editor:setString('print("Hello from Acode Mini!")\nprint(2 + 2)')
    end

    -- =========================================================================
    -- 5. FILE PICKER OVERLAY (Lists existing files to open & edit)
    -- =========================================================================
    local pickerLayer = ax.LayerColor:create(ax.c4b(22, 22, 28, 245))
    pickerLayer:setVisible(false) -- Hidden until user taps OPEN
    scene:addChild(pickerLayer, 10) -- z-order 10 puts it on top of everything

    local pickerTitle = ax.Label:createWithSystemFont("Select a file to edit:", "Arial", 26)
    pickerTitle:setAnchorPoint(ax.p(0, 0.5))
    pickerTitle:setPosition(padding, winSize.height - 45)
    pickerLayer:addChild(pickerTitle)

    local closeBtn = axui.Button:create()
    closeBtn:setTitleText("CLOSE")
    closeBtn:setTitleFontSize(22)
    closeBtn:setTitleColor(ax.c4b(255, 120, 120, 255))
    closeBtn:setPosition(winSize.width - 60, winSize.height - 45)
    closeBtn:addClickEventListener(function()
        pickerLayer:setVisible(false)
    end)
    pickerLayer:addChild(closeBtn)

    -- Scrollable list container for filenames
    local listView = axui.ListView:create()
    listView:setContentSize(ax.size(winSize.width - (padding * 2), winSize.height - 110))
    listView:setPosition(padding, padding)
    pickerLayer:addChild(listView)

    -- Refreshes the list of files currently inside baseDir
    local function openFilePicker()
        listView:removeAllItems()

        -- listFiles returns full paths of every file in the directory
        local files = fileUtils:listFiles(baseDir)
        local foundAny = false

        for _, fullPath in ipairs(files) do
            -- Extract just the filename from the full path
            local shortName = fullPath:match("[^/\\]+$")
            -- Skip directories (Axmol appends a trailing slash to folders)
            if shortName and fullPath:sub(-1) ~= "/" and fullPath:sub(-1) ~= "\\" then
                foundAny = true
                local btn = axui.Button:create()
                btn:setTitleText(shortName)
                btn:setTitleFontSize(22)
                btn:setTitleColor(ax.c4b(200, 220, 255, 255))
                btn:addClickEventListener(function()
                    local content = fileUtils:getStringFromFile(fullPath)
                    fileNameInput:setString(shortName)
                    editor:setString(content)
                    pickerLayer:setVisible(false)
                    logConsole("Opened: " .. shortName, false)
                end)
                listView:pushBackCustomItem(btn)
            end
        end

        if not foundAny then
            local emptyBtn = axui.Button:create()
            emptyBtn:setTitleText("(No saved files yet — tap SAVE first)")
            emptyBtn:setTitleFontSize(20)
            emptyBtn:setTitleColor(ax.c4b(140, 140, 140, 255))
            listView:pushBackCustomItem(emptyBtn)
        end

        pickerLayer:setVisible(true)
    end

    -- =========================================================================
    -- 6. HEADER BUTTONS: OPEN | SAVE | RUN
    -- =========================================================================
    -- OPEN button
    local openBtn = axui.Button:create()
    openBtn:setTitleText("OPEN")
    openBtn:setTitleFontSize(20)
    openBtn:setTitleColor(ax.c4b(255, 210, 100, 255))
    openBtn:setPosition(winSize.width - 210, headerHeight / 2)
    openBtn:addClickEventListener(openFilePicker)
    header:addChild(openBtn)

    -- SAVE / EXPORT button (saves with whatever extension is in fileNameInput)
    local saveBtn = axui.Button:create()
    saveBtn:setTitleText("SAVE")
    saveBtn:setTitleFontSize(20)
    saveBtn:setTitleColor(ax.c4b(100, 200, 255, 255))
    saveBtn:setPosition(winSize.width - 130, headerHeight / 2)
    saveBtn:addClickEventListener(function()
        local fullPath, name = getCurrentPath()
        local ok = fileUtils:writeStringToFile(editor:getString(), fullPath)
        if ok then
            logConsole("Saved: " .. name .. "\nPath: " .. fullPath, false)
        else
            logConsole("Failed to save: " .. name, true)
        end
    end)
    header:addChild(saveBtn)

    -- RUN button (only executes .lua files)
    local runBtn = axui.Button:create()
    runBtn:setTitleText("RUN")
    runBtn:setTitleFontSize(20)
    runBtn:setTitleColor(ax.c4b(100, 230, 100, 255))
    runBtn:setPosition(winSize.width - 55, headerHeight / 2)
    runBtn:addClickEventListener(function()
        local _, name = getCurrentPath()
        if not name:lower():match("%.lua$") then
            logConsole("RUN only works on .lua files.\nCurrent file: " .. name, true)
            return
        end

        local code = editor:getString()
        local outputLines = {}
        local oldPrint = print

        print = function(...)
            local parts = {}
            for i = 1, select("#", ...) do
                parts[#parts + 1] = tostring(select(i, ...))
            end
            outputLines[#outputLines + 1] = table.concat(parts, "\t")
        end

        local chunk, compileErr = (load or loadstring)(code)
        if not chunk then
            logConsole("Syntax Error:\n" .. tostring(compileErr), true)
        else
            local ok, runErr = pcall(chunk)
            if not ok then
                logConsole("Runtime Error:\n" .. tostring(runErr), true)
            elseif #outputLines == 0 then
                logConsole("(Ran with no output)", false)
            else
                logConsole(table.concat(outputLines, "\n"), false)
            end
        end

        print = oldPrint
    end)
    header:addChild(runBtn)

    -- =========================================================================
    -- 7. LAUNCH SCENE
    -- =========================================================================
    director:runWithScene(scene)
end

xpcall(main, function(err)
    print("LUA ERROR: " .. tostring(err))
end)
