local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local StatsService = game:GetService("Stats")
local MarketplaceService = game:GetService("MarketplaceService")
local TeleportService = game:GetService("TeleportService")
local GuiService = game:GetService("GuiService")
local TextService = game:GetService("TextService")

local runtimeEnvironment = _G
if type(getgenv) == "function" then
    local envOk, env = pcall(getgenv)
    if envOk and type(env) == "table" then
        runtimeEnvironment = env
    end
end

local previousRuntime = runtimeEnvironment.EdgeHubRuntime
if type(previousRuntime) == "table" and type(previousRuntime.Unload) == "function" then
    pcall(previousRuntime.Unload)
end

local LOGO_URL = "https://raw.githubusercontent.com/Cld390/Source/refs/heads/main/file_00000000ae708211bdeba7990af6377c.png"
local LOGO_URL_FALLBACK = "https://raw.githubusercontent.com/Cld390/Source/main/file_00000000ae708211bdeba7990af6377c.png"
local LOGO_FILE = "EdgeHub_Claude_Logo.png"
local function resolveLogoAsset()
    local assetGetter = getcustomasset or getsynasset
    local function validPng(data)
        return type(data) == "string" and #data > 100 and string.sub(data, 1, 8) == "\137PNG\r\n\26\n"
    end

    if type(assetGetter) == "function" and type(isfile) == "function" then
        local exists = false
        pcall(function()
            exists = isfile(LOGO_FILE)
        end)
        if exists then
            local validCache = true
            if type(readfile) == "function" then
                local ok, cached = pcall(readfile, LOGO_FILE)
                validCache = ok and validPng(cached)
            end
            if validCache then
                local ok, asset = pcall(assetGetter, LOGO_FILE)
                if ok and type(asset) == "string" and asset ~= "" then
                    return asset
                end
            end
        end
    end

    local urls = {LOGO_URL, LOGO_URL_FALLBACK}
    local body
    local httpRequest = request
    if type(httpRequest) ~= "function" and type(http_request) == "function" then
        httpRequest = http_request
    end
    if type(httpRequest) ~= "function" and syn and type(syn.request) == "function" then
        httpRequest = syn.request
    end

    for _, url in ipairs(urls) do
        if type(httpRequest) == "function" then
            local ok, response = pcall(httpRequest, {Url = url, Method = "GET"})
            if ok and type(response) == "table" then
                local status = tonumber(response.StatusCode or response.Status or 0)
                if validPng(response.Body) and (status == 0 or status == 200) then
                    body = response.Body
                    break
                end
            end
        end
        if not body then
            pcall(function()
                local downloaded = game:HttpGet(url)
                if validPng(downloaded) then
                    body = downloaded
                end
            end)
        end
        if body then
            break
        end
    end

    if body and type(writefile) == "function" and type(assetGetter) == "function" then
        local wrote = pcall(writefile, LOGO_FILE, body)
        if wrote then
            local ok, asset = pcall(assetGetter, LOGO_FILE)
            if ok and type(asset) == "string" and asset ~= "" then
                return asset
            end
        end
    end

    return LOGO_URL
end
local LOGO_IMAGE = resolveLogoAsset()
local Lucide = nil
local LUCIDE_URL = "https://github.com/latte-soft/lucide-roblox/releases/latest/download/lucide-roblox.luau"
pcall(function()
    local source = game:HttpGet(LUCIDE_URL)
    local chunk = loadstring(source)
    assert(type(chunk) == "function", "Lucide loader did not compile")
    local library = chunk()
    assert(type(library) == "table", "Lucide module did not return a library")
    assert(type(library.ImageLabel) == "function", "Lucide ImageLabel API unavailable")
    Lucide = library
end)
local player = Players.LocalPlayer
if not player then
    return
end

local playerGui = player:WaitForChild("PlayerGui")
local parentGui = playerGui
if typeof(gethui) == "function" then
    local ok, result = pcall(gethui)
    if ok and result then
        parentGui = result
    end
end

for _, oldName in ipairs({"EdgeHubUI", "AmbientPremiumUI"}) do
    local oldGui = parentGui:FindFirstChild(oldName)
    if oldGui then
        pcall(function() oldGui:Destroy() end)
    end
end

local C = {
    Background = Color3.fromRGB(16, 16, 18),
    Panel = Color3.fromRGB(30, 30, 34),
    Panel2 = Color3.fromRGB(40, 40, 45),
    Selected = Color3.fromRGB(70, 70, 77),
    Border = Color3.fromRGB(78, 80, 87),
    Divider = Color3.fromRGB(58, 60, 66),
    Text = Color3.fromRGB(232, 233, 237),
    Muted = Color3.fromRGB(160, 162, 168),
    Dim = Color3.fromRGB(112, 114, 120),
    White = Color3.fromRGB(245, 246, 248),
    Track = Color3.fromRGB(58, 60, 67),
    Knob = Color3.fromRGB(218, 220, 225)
}

local T = {Window = 0.26, Card = 0.52, Field = 0.38, Select = 0.42, Popup = 0.06, Logo = 0.4}
local GLASS_LINE = Color3.fromRGB(255, 255, 255)

local globalConnections = {}
local function trackConnection(connection)
    table.insert(globalConnections, connection)
    return connection
end

local function make(className, properties, parent)
    local object = Instance.new(className)
    for property, value in pairs(properties or {}) do
        object[property] = value
    end
    object.Parent = parent
    return object
end

local iconFallback = {
    box = "◇", zap = "ϟ", ["person-standing"] = "♟", ["map-pin"] = "●",
    monitor = "▣", crosshair = "⊕", settings = "⚙", ["user-round"] = "♙",
    sun = "☼", palette = "◉", ["file-text"] = "▤", info = "ⓘ", users = "♟",
    save = "▣", ["chevron-down"] = "⌄", search = "⌕", ["chevron-right"] = "›",
    ["panel-left-open"] = "☰", ["panel-left-close"] = "☰", x = "×", check = "✓", refresh = "↻", trash = "⌫",
    skull = "☠", eye = "◉", ["folder-open"] = "▤", ["trash-2"] = "⌫", ["refresh-cw"] = "↻", power = "⏻", ["rotate-ccw"] = "↺",
    copy = "⧉", ["log-in"] = "→", shuffle = "⇄"
}

local function lucideIcon(parent, iconName, size, position, color, anchorPoint)
    local icon
    local iconProperties = {
        Name = "Lucide_" .. iconName,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = position or UDim2.new(),
        AnchorPoint = anchorPoint or Vector2.zero,
        Size = UDim2.fromOffset(size, size),
        ImageColor3 = color or C.White,
        ScaleType = Enum.ScaleType.Fit,
        ZIndex = parent:IsA("GuiObject") and parent.ZIndex + 2 or 2,
        Parent = parent
    }

    if Lucide and type(Lucide.ImageLabel) == "function" then
        local ok, result = pcall(function()
            return Lucide.ImageLabel(iconName, size, iconProperties)
        end)
        if ok and typeof(result) == "Instance" and result:IsA("ImageLabel") then
            icon = result
            icon.Parent = parent
            icon.Position = position or UDim2.new()
            icon.AnchorPoint = anchorPoint or Vector2.zero
            icon.Size = UDim2.fromOffset(size, size)
            icon.ImageColor3 = color or C.White
            icon.ZIndex = parent:IsA("GuiObject") and parent.ZIndex + 2 or 2
            task.spawn(function()
                pcall(function()
                    game:GetService("ContentProvider"):PreloadAsync({icon})
                end)
            end)
        end
    end

    if not icon and Lucide and type(Lucide.GetAsset) == "function" then
        local ok, asset = pcall(function()
            return Lucide.GetAsset(iconName, 48)
        end)
        if ok and asset then
            local assetUrl, rectSize, rectOffset
            pcall(function()
                assetUrl = asset.Url
                rectSize = asset.ImageRectSize
                rectOffset = asset.ImageRectOffset
            end)
            if type(assetUrl) == "string" and assetUrl ~= "" then
                icon = make("ImageLabel", {
                    Name = "Lucide_" .. iconName,
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Position = position or UDim2.new(),
                    AnchorPoint = anchorPoint or Vector2.zero,
                    Size = UDim2.fromOffset(size, size),
                    Image = assetUrl,
                    ImageRectSize = rectSize or Vector2.zero,
                    ImageRectOffset = rectOffset or Vector2.zero,
                    ImageColor3 = color or C.White,
                    ScaleType = Enum.ScaleType.Fit,
                    ZIndex = parent:IsA("GuiObject") and parent.ZIndex + 2 or 2
                }, parent)
            end
        end
    end

    if icon then
        return icon
    end

    return make("TextLabel", {
        Name = "IconFallback_" .. iconName,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = position or UDim2.new(),
        AnchorPoint = anchorPoint or Vector2.zero,
        Size = UDim2.fromOffset(size, size),
        Text = iconFallback[iconName] or "•",
        Font = Enum.Font.GothamBold,
        TextSize = math.max(14, size - 2),
        TextColor3 = color or C.White,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextYAlignment = Enum.TextYAlignment.Center,
        ZIndex = parent:IsA("GuiObject") and parent.ZIndex + 2 or 2
    }, parent)
end

local function corner(parent, radius)
    return make("UICorner", {CornerRadius = UDim.new(0, radius or 10)}, parent)
end

local function stroke(parent, color, thickness, transparency)
    return make("UIStroke", {
        Color = color or C.Border,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    }, parent)
end

local function label(parent, text, size, position, dimensions, font, color, alignment)
    return make("TextLabel", {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = text or "",
        Font = font or Enum.Font.Gotham,
        TextSize = size or 16,
        TextColor3 = color or C.Text,
        TextXAlignment = alignment or Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        Position = position or UDim2.new(),
        Size = dimensions or UDim2.new(1, 0, 0, 24),
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = parent:IsA("GuiObject") and parent.ZIndex or 1
    }, parent)
end

local gui = make("ScreenGui", {
    Name = "EdgeHubUI",
    IgnoreGuiInset = true,
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 1000
}, parentGui)

local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local DESIGN_W, DESIGN_H = 980, 720

local main = make("Frame", {
    Name = "Main",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(DESIGN_W, DESIGN_H),
    BackgroundColor3 = C.Background,
    BackgroundTransparency = T.Window,
    BorderSizePixel = 0,
    ClipsDescendants = true
}, gui)
corner(main, 16)
stroke(main, GLASS_LINE, 1.2, 0.82)

local scale = make("UIScale", {Scale = 1}, main)
local camera = workspace.CurrentCamera
local function resizeToViewport()
    camera = workspace.CurrentCamera
    if not camera then
        return
    end
    local viewport = camera.ViewportSize
    if isMobile then

        local fitW = math.max(0.35, (viewport.X - 16) / DESIGN_W)
        local fit = math.min(fitW, math.clamp(viewport.Y / 720, 0.5, 0.8))
        local height = math.clamp((viewport.Y * 0.86) / fit, 460, DESIGN_H)
        scale.Scale = math.min(fit, (viewport.Y - 16) / height)
        main.Size = UDim2.fromOffset(DESIGN_W, height)
    else
        local fitX = math.max(0.35, (viewport.X - 20) / DESIGN_W)
        local fitY = math.max(0.35, (viewport.Y - 20) / DESIGN_H)
        scale.Scale = math.min(1, fitX, fitY)
    end
end
resizeToViewport()
if camera then
    trackConnection(camera:GetPropertyChangedSignal("ViewportSize"):Connect(resizeToViewport))
end

local floatingButton = make("ImageButton", {
    Name = "AmbientFloatingToggle",
    AnchorPoint = Vector2.new(0, 0.5),
    Position = UDim2.new(0, 12, 0.5, 0),
    Size = UDim2.fromOffset(50, 50),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Image = LOGO_IMAGE,
    ImageColor3 = C.White,
    ImageTransparency = 0,
    ScaleType = Enum.ScaleType.Fit,
    AutoButtonColor = false,
    ZIndex = 120
}, gui)
floatingButton.Active = true

local autoParryFloatingButton = make("TextButton", {
    Name = "AutoParryFloatingShortcut",
    Position = UDim2.new(1, -184, 0.45, 0),
    Size = UDim2.fromOffset(164, 40),
    BackgroundColor3 = C.Background,
    BackgroundTransparency = 0.3,
    BorderSizePixel = 0,
    Text = "",
    AutoButtonColor = false,
    Active = true,
    Visible = false,
    ZIndex = 119
}, gui)
corner(autoParryFloatingButton, 12)
local autoParryFloatingOutline = stroke(autoParryFloatingButton, GLASS_LINE, 1.2, 0.82)
local autoParryFloatingDot = make("Frame", {
    AnchorPoint = Vector2.new(0, 0.5),
    Position = UDim2.new(0, 14, 0.5, 0),
    Size = UDim2.fromOffset(9, 9),
    BackgroundColor3 = C.Dim,
    BorderSizePixel = 0,
    ZIndex = 120
}, autoParryFloatingButton)
corner(autoParryFloatingDot, 5)
label(autoParryFloatingButton, "Auto Parry", 14, UDim2.fromOffset(32, 0), UDim2.new(1, -90, 1, 0), Enum.Font.GothamMedium, C.Text)
local autoParryFloatingState = label(autoParryFloatingButton, "OFF", 12,
    UDim2.new(1, -52, 0, 0), UDim2.fromOffset(38, 40), Enum.Font.GothamBold, C.Dim, Enum.TextXAlignment.Right)

local autoParryFloatingDrag = {active = false, inputType = nil, activeInput = nil, startPoint = nil, startPosition = nil, moved = false}
local onAutoParryFloatingClick = nil

local function clampAutoParryFloatingToScreen()
    local guiSize = gui.AbsoluteSize
    local size = autoParryFloatingButton.AbsoluteSize
    if guiSize.X <= 0 or guiSize.Y <= 0 then return end
    local current = autoParryFloatingButton.AbsolutePosition - gui.AbsolutePosition
    autoParryFloatingButton.Position = UDim2.fromOffset(
        math.clamp(current.X, 0, math.max(0, guiSize.X - size.X)),
        math.clamp(current.Y, 0, math.max(0, guiSize.Y - size.Y))
    )
end

trackConnection(gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(clampAutoParryFloatingToScreen))
autoParryFloatingButton.InputBegan:Connect(function(input)
    local inputType = input.UserInputType
    if inputType ~= Enum.UserInputType.MouseButton1 and inputType ~= Enum.UserInputType.Touch then return end
    autoParryFloatingDrag.active = true
    autoParryFloatingDrag.inputType = inputType
    autoParryFloatingDrag.activeInput = input
    autoParryFloatingDrag.startPoint = Vector2.new(input.Position.X, input.Position.Y)
    autoParryFloatingDrag.startPosition = autoParryFloatingButton.AbsolutePosition - gui.AbsolutePosition
    autoParryFloatingDrag.moved = false
end)

trackConnection(UserInputService.InputChanged:Connect(function(input)
    if not autoParryFloatingDrag.active then return end
    local isMove = (autoParryFloatingDrag.inputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)
        or (autoParryFloatingDrag.inputType == Enum.UserInputType.Touch
            and input.UserInputType == Enum.UserInputType.Touch and input == autoParryFloatingDrag.activeInput)
    if not isMove then return end
    local delta = Vector2.new(input.Position.X, input.Position.Y) - autoParryFloatingDrag.startPoint
    if not autoParryFloatingDrag.moved and delta.Magnitude < 8 then return end
    autoParryFloatingDrag.moved = true
    local guiSize, size = gui.AbsoluteSize, autoParryFloatingButton.AbsoluteSize
    autoParryFloatingButton.Position = UDim2.fromOffset(
        math.clamp(autoParryFloatingDrag.startPosition.X + delta.X, 0, math.max(0, guiSize.X - size.X)),
        math.clamp(autoParryFloatingDrag.startPosition.Y + delta.Y, 0, math.max(0, guiSize.Y - size.Y))
    )
end))

trackConnection(UserInputService.InputEnded:Connect(function(input)
    if not autoParryFloatingDrag.active then return end
    local endedMouse = autoParryFloatingDrag.inputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseButton1
    local endedTouch = autoParryFloatingDrag.inputType == Enum.UserInputType.Touch
        and input.UserInputType == Enum.UserInputType.Touch and input == autoParryFloatingDrag.activeInput
    if not endedMouse and not endedTouch then return end
    local wasDragged = autoParryFloatingDrag.moved
    autoParryFloatingDrag.active = false
    autoParryFloatingDrag.inputType = nil
    autoParryFloatingDrag.activeInput = nil
    autoParryFloatingDrag.startPoint = nil
    autoParryFloatingDrag.startPosition = nil
    autoParryFloatingDrag.moved = false
    if not wasDragged and onAutoParryFloatingClick then onAutoParryFloatingClick() end
end))

local floatingDrag = {
    active = false,
    inputType = nil,
    activeInput = nil,
    startPoint = nil,
    startPosition = nil,
    moved = false
}

local function toggleMainFromFloating()
    main.Visible = not main.Visible
end

local function clampFloatingToScreen()
    local guiSize = gui.AbsoluteSize
    local size = floatingButton.AbsoluteSize
    if guiSize.X <= 0 or guiSize.Y <= 0 then
        return
    end
    local current = floatingButton.AbsolutePosition - gui.AbsolutePosition
    floatingButton.AnchorPoint = Vector2.zero
    floatingButton.Position = UDim2.fromOffset(
        math.clamp(current.X, 0, math.max(0, guiSize.X - size.X)),
        math.clamp(current.Y, 0, math.max(0, guiSize.Y - size.Y))
    )
end

floatingButton.InputBegan:Connect(function(input)
    local inputType = input.UserInputType
    if inputType ~= Enum.UserInputType.MouseButton1 and inputType ~= Enum.UserInputType.Touch then
        return
    end

    floatingDrag.active = true
    floatingDrag.inputType = inputType
    floatingDrag.activeInput = input
    floatingDrag.startPoint = Vector2.new(input.Position.X, input.Position.Y)
    floatingDrag.startPosition = floatingButton.AbsolutePosition - gui.AbsolutePosition
    floatingDrag.moved = false
end)

trackConnection(UserInputService.InputChanged:Connect(function(input)
    if not floatingDrag.active then
        return
    end

    local isPointerMove =
        (floatingDrag.inputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)
        or (floatingDrag.inputType == Enum.UserInputType.Touch and input.UserInputType == Enum.UserInputType.Touch
            and input == floatingDrag.activeInput)

    if not isPointerMove then
        return
    end

    local pointer = Vector2.new(input.Position.X, input.Position.Y)
    local delta = pointer - floatingDrag.startPoint
    if not floatingDrag.moved and delta.Magnitude < 8 then
        return
    end
    floatingDrag.moved = true

    local guiSize = gui.AbsoluteSize
    local buttonSize = floatingButton.AbsoluteSize
    local targetX = math.clamp(floatingDrag.startPosition.X + delta.X, 0, math.max(0, guiSize.X - buttonSize.X))
    local targetY = math.clamp(floatingDrag.startPosition.Y + delta.Y, 0, math.max(0, guiSize.Y - buttonSize.Y))

    floatingButton.AnchorPoint = Vector2.zero
    floatingButton.Position = UDim2.fromOffset(targetX, targetY)
end))

trackConnection(gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(clampFloatingToScreen))

trackConnection(UserInputService.InputEnded:Connect(function(input)
    if not floatingDrag.active then
        return
    end

    local endedMouse = floatingDrag.inputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseButton1
    local endedTouch = floatingDrag.inputType == Enum.UserInputType.Touch
        and input.UserInputType == Enum.UserInputType.Touch
        and input == floatingDrag.activeInput

    if not endedMouse and not endedTouch then
        return
    end

    local wasDragged = floatingDrag.moved
    floatingDrag.active = false
    floatingDrag.inputType = nil
    floatingDrag.activeInput = nil
    floatingDrag.startPoint = nil
    floatingDrag.startPosition = nil
    floatingDrag.moved = false

    if not wasDragged then
        toggleMainFromFloating()
    end
end))

local header = make("Frame", {
    Name = "Header",
    Position = UDim2.fromOffset(0, 0),
    Size = UDim2.new(1, 0, 0, 92),
    BackgroundColor3 = C.Background,
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Active = true
}, main)

local dragHandle = make("Frame", {
    Name = "DragHandle",
    Position = UDim2.fromOffset(0, 0),
    Size = UDim2.new(1, 0, 0, 82),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Active = true,
    ZIndex = 1
}, header)

local logo = make("ImageLabel", {
    Name = "Logo",
    Position = UDim2.fromOffset(18, 21),
    Size = UDim2.fromOffset(48, 48),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Image = LOGO_IMAGE,
    ImageColor3 = C.White,
    ImageTransparency = 0,
    ScaleType = Enum.ScaleType.Fit,
    ZIndex = 3
}, header)

label(header, "Edge Hub", 28, UDim2.fromOffset(86, 27), UDim2.fromOffset(220, 36), Enum.Font.GothamBold, C.White)

local selectedConfig = nil
local configName = "ambient_patch"
local updateFileLabel = function() end
local openSearch, closeSearch

local HEADER_CY = 45
local searchButton = make("TextButton", {
    Name = "SearchButton",
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -20, 0, HEADER_CY),
    Size = UDim2.fromOffset(46, 46),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Text = "",
    AutoButtonColor = false,
    ZIndex = 6
}, header)
lucideIcon(searchButton, "search", 26, UDim2.new(0.5, 0, 0.5, 0), C.White, Vector2.new(0.5, 0.5))

local searchField = make("Frame", {
    Name = "SearchField",
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -18, 0, HEADER_CY),
    Size = UDim2.fromOffset(340, 46),
    BackgroundColor3 = C.Panel2,
    BackgroundTransparency = T.Field,
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 205
}, header)
corner(searchField, 12)
stroke(searchField, GLASS_LINE, 1.1, 0.8)
lucideIcon(searchField, "search", 21, UDim2.new(0, 15, 0.5, 0), C.Muted, Vector2.new(0, 0.5))
local searchBox = make("TextBox", {
    Name = "SearchBox",
    Position = UDim2.fromOffset(46, 0),
    Size = UDim2.new(1, -88, 1, 0),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Text = "",
    PlaceholderText = "Search controls or tabs...",
    PlaceholderColor3 = C.Dim,
    TextColor3 = C.Text,
    Font = Enum.Font.Gotham,
    TextSize = 16,
    ClearTextOnFocus = false,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 206
}, searchField)
local searchClose = make("TextButton", {
    Name = "SearchClose",
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -8, 0.5, 0),
    Size = UDim2.fromOffset(30, 30),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Text = "",
    AutoButtonColor = false,
    ZIndex = 208
}, searchField)
lucideIcon(searchClose, "x", 17, UDim2.new(0.5, 0, 0.5, 0), C.Muted, Vector2.new(0.5, 0.5))

local sidebar = make("Frame", {
    Name = "Sidebar",
    Position = UDim2.fromOffset(0, 92),
    Size = UDim2.new(0, 250, 1, -92),
    BackgroundColor3 = C.Background,
    BackgroundTransparency = 1,
    BorderSizePixel = 0
}, main)
make("Frame", {
    Position = UDim2.new(1, -1, 0, 14),
    Size = UDim2.new(0, 1, 1, -28),
    BackgroundColor3 = GLASS_LINE,
    BackgroundTransparency = 0.88,
    BorderSizePixel = 0
}, sidebar)
label(sidebar, "GENERAL", 13, UDim2.fromOffset(18, 15), UDim2.fromOffset(180, 25), Enum.Font.GothamBold, C.Muted)

local navScroll = make("ScrollingFrame", {
    Name = "Navigation",
    Position = UDim2.fromOffset(8, 49),
    Size = UDim2.new(1, -17, 1, -128),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 0,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y
}, sidebar)
make("UIListLayout", {
    Padding = UDim.new(0, 4),
    SortOrder = Enum.SortOrder.LayoutOrder
}, navScroll)

local navItems = {
    {"Information", "info"},
    {"Survivor", "person-standing"},
    {"Killer", "skull"},
    {"Visual", "eye"},
    {"Config", "settings"}
}

local activeTab = "Information"
local navButtons = {}
local function refreshNav()
    for tabName, tabButton in pairs(navButtons) do
        tabButton.BackgroundColor3 = C.Selected
        tabButton.BackgroundTransparency = tabName == activeTab and T.Select or 1
    end
end
local controlState = {}
local activePopup = nil
local searchQuery = ""
local renderPage
local liveLabels = {}
local unloading = false
controlState["Config|PREFERENCES & TOOLS|Auto Save"] = false

for index, item in ipairs(navItems) do
    local name, iconName = item[1], item[2]
    local button = make("TextButton", {
        Name = name:gsub("%W", "") .. "Tab",
        Size = UDim2.new(1, 0, 0, 49),
        BackgroundColor3 = C.Selected,
        BackgroundTransparency = name == activeTab and T.Select or 1,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = index
    }, navScroll)
    corner(button, 10)
    lucideIcon(button, iconName, 22, UDim2.new(0, 17, 0.5, 0), C.Text, Vector2.new(0, 0.5))
    label(button, name, 17, UDim2.fromOffset(55, 0), UDim2.new(1, -65, 1, 0), Enum.Font.Gotham, C.Text)
    navButtons[name] = button
    button.MouseButton1Click:Connect(function()
        activeTab = name
        refreshNav()
        if renderPage then
            renderPage()
        end
    end)
end

label(sidebar, "v2.1.0", 12, UDim2.new(1, -80, 0, 15), UDim2.fromOffset(60, 25), Enum.Font.Gotham, C.Dim, Enum.TextXAlignment.Right)

local HIDDEN_TEXT = "********"
local nameHidden = false

local profile = make("Frame", {
    Name = "Profile",
    AnchorPoint = Vector2.new(0, 1),
    Position = UDim2.new(0, 10, 1, -12),
    Size = UDim2.new(1, -30, 0, 56),
    BackgroundColor3 = C.Panel2,
    BackgroundTransparency = T.Field,
    BorderSizePixel = 0
}, sidebar)
corner(profile, 14)
stroke(profile, GLASS_LINE, 1, 0.85)

local avatar = make("ImageLabel", {
    Name = "Avatar",
    Position = UDim2.fromOffset(10, 10),
    Size = UDim2.fromOffset(36, 36),
    BackgroundColor3 = C.Selected,
    BackgroundTransparency = 0.3,
    BorderSizePixel = 0,
    Image = "",
    ScaleType = Enum.ScaleType.Crop,
    ZIndex = 3
}, profile)
corner(avatar, 18)
task.spawn(function()
    local ok, url = pcall(function()
        return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
    end)
    if ok and url and avatar.Parent then
        avatar.Image = url
    end
end)

local nameLabel = label(profile, "", 14, UDim2.fromOffset(56, 9), UDim2.new(1, -100, 0, 20), Enum.Font.GothamBold, C.White)
local userLabel = label(profile, "", 11, UDim2.fromOffset(56, 29), UDim2.new(1, -100, 0, 18), Enum.Font.Gotham, C.Muted)
local eyeButton = make("TextButton", {
    Name = "HideName",
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -8, 0.5, 0),
    Size = UDim2.fromOffset(32, 32),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Text = "",
    AutoButtonColor = false,
    ZIndex = 4
}, profile)
local eyeIcon
local function refreshProfile()
    nameLabel.Text = nameHidden and HIDDEN_TEXT or player.DisplayName
    userLabel.Text = nameHidden and ("@" .. HIDDEN_TEXT) or ("@" .. player.Name)
    if eyeIcon then eyeIcon:Destroy() end
    eyeIcon = lucideIcon(eyeButton, nameHidden and "eye-off" or "eye", 18, UDim2.new(0.5, 0, 0.5, 0), C.Muted, Vector2.new(0.5, 0.5))
end
refreshProfile()
eyeButton.MouseButton1Click:Connect(function()
    nameHidden = not nameHidden
    refreshProfile()
    if renderPage then renderPage() end
end)

local content = make("Frame", {
    Name = "Content",
    Position = UDim2.fromOffset(250, 92),
    Size = UDim2.new(1, -250, 1, -92),
    BackgroundTransparency = 1,
    BorderSizePixel = 0
}, main)

local leftScroll = make("ScrollingFrame", {
    Name = "LeftColumn",
    Position = UDim2.fromOffset(8, 12),
    Size = UDim2.new(0.5, -12, 1, -23),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 4,
    ScrollBarImageColor3 = Color3.fromRGB(72, 73, 78),
    ScrollBarImageTransparency = 0.2,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y
}, content)
local rightScroll = make("ScrollingFrame", {
    Name = "RightColumn",
    Position = UDim2.new(0.5, 4, 0, 12),
    Size = UDim2.new(0.5, -12, 1, -23),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 4,
    ScrollBarImageColor3 = Color3.fromRGB(72, 73, 78),
    ScrollBarImageTransparency = 0.2,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y
}, content)

for _, column in ipairs({leftScroll, rightScroll}) do
    make("UIListLayout", {
        Padding = UDim.new(0, 7),
        SortOrder = Enum.SortOrder.LayoutOrder
    }, column)
    make("UIPadding", {
        PaddingTop = UDim.new(0, 3),
        PaddingLeft = UDim.new(0, 3),
        PaddingRight = UDim.new(0, 5),
        PaddingBottom = UDim.new(0, 8)
    }, column)
end

local function item(labelText, kind, value, minimum, maximum, options)
    return {
        label = labelText,
        type = kind,
        value = value,
        min = minimum,
        max = maximum,
        options = options
    }
end

local function actionGroup(labelText, list, columns)
    return {label = labelText, type = "actions", actions = list, columns = columns or 2}
end

local function tileGroup(labelText, sourceName, columns)
    return {label = labelText, type = "tiles", source = sourceName, columns = columns or 2}
end

local tileSources = {}
local actionHandlers = {}
local configHelpers = {}

local configNameItem = item("Config Name", "input", "ambient_patch")
configNameItem.wide = true

local function onOff(enabled)
    return enabled and "On" or "Off"
end

local executedAt = os.clock()

local function formatClock(seconds)
    seconds = math.max(0, math.floor(seconds))
    return string.format("%02d:%02d:%02d", math.floor(seconds / 3600), math.floor(seconds / 60) % 60, seconds % 60)
end

local function getExecutorName()
    local name, version
    if type(identifyexecutor) == "function" then
        local ok, n, v = pcall(identifyexecutor)
        if ok then name, version = n, v end
    elseif type(getexecutorname) == "function" then
        local ok, n = pcall(getexecutorname)
        if ok then name = n end
    end
    if not name or name == "" then return "Unknown" end
    if version and version ~= "" then return tostring(name) .. " " .. tostring(version) end
    return tostring(name)
end

local function getDeviceName()
    local ok, tenFoot = pcall(function() return GuiService:IsTenFootInterface() end)
    if ok and tenFoot then return "Console" end
    if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
        return "Mobile"
    end
    return "PC / Laptop"
end

local liveFps = "--"
do
    local frames, last = 0, os.clock()
    trackConnection(RunService.RenderStepped:Connect(function()
        frames += 1
        local now = os.clock()
        local elapsed = now - last
        if elapsed < 0.5 then return end
        liveFps = tostring(math.floor(frames / elapsed + 0.5))
        frames, last = 0, now
    end))
end

local function getPing()
    local ping
    pcall(function()
        ping = math.floor(StatsService.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5)
    end)
    if not ping then
        pcall(function() ping = math.floor(player:GetNetworkPing() * 1000 + 0.5) end)
    end
    return ping and (ping .. " ms") or "-- ms"
end

local gameName = "..."
task.spawn(function()
    local ok, data = pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId) end)
    if ok and type(data) == "table" and data.Name then gameName = data.Name end
end)

local joinServerId = ""
local joinInputItem = item("Server ID", "input", "")
joinInputItem.wide = true
joinInputItem.placeholder = "Paste server ID"
joinInputItem.transient = true
joinInputItem.get = function() return joinServerId end
joinInputItem.set = function(v) joinServerId = v end

local STATS_BASE = "https://statistik-live-default-rtdb.asia-southeast1.firebasedatabase.app/kinon_hub"
local TOTAL_EXECUTIONS_URL = "https://statistik-8f1ed-default-rtdb.asia-southeast1.firebasedatabase.app/executions.json"
local STATS_PATH = "/stats"
local REPORT_STATS = true
local httpReq = (syn and syn.request) or (http and http.request) or http_request or request or (fluxus and fluxus.request)
local statsHttp = game:GetService("HttpService")
local statsSession = statsHttp:GenerateGUID(false)

local Live = {
    range = "7d", busy = false, lastFetch = 0,
    total = "--", online = "--", topExecutor = "-", topExecutorN = "--", updated = "--:--",
    chartValues = {}, chartLabels = {}
}

local function statsReq(method, path, body, query)
    if not httpReq then return nil, "executor tidak punya request()" end
    local url = STATS_BASE .. path .. ".json" .. (query and ("?" .. query) or "")
    local ok, res = pcall(httpReq, {
        Url = url, Method = method,
        Headers = {["Content-Type"] = "application/json"},
        Body = body ~= nil and statsHttp:JSONEncode(body) or nil
    })
    if not ok or type(res) ~= "table" then return nil, tostring(res) end
    local code = tonumber(res.StatusCode or res.Status) or 0
    if code < 200 or code >= 300 then return nil, "HTTP " .. tostring(code) end
    local raw = res.Body
    if raw == nil or raw == "" or raw == "null" then return nil, nil end
    local okj, data = pcall(statsHttp.JSONDecode, statsHttp, raw)
    if not okj then return nil, "respon rusak" end
    return data, nil
end

local function totalExecutionsRequest(method, body)
    if not httpReq then return nil, "executor tidak punya request()" end
    local ok, res = pcall(httpReq, {
        Url = TOTAL_EXECUTIONS_URL,
        Method = method,
        Headers = { ["Content-Type"] = "application/json" },
        Body = body ~= nil and statsHttp:JSONEncode(body) or nil
    })
    if not ok or type(res) ~= "table" then return nil, tostring(res) end
    local code = tonumber(res.StatusCode or res.Status) or 0
    if code < 200 or code >= 300 then return nil, "HTTP " .. tostring(code) end
    local raw = res.Body
    if raw == nil or raw == "" or raw == "null" then return 0, nil end
    local decodedOk, data = pcall(statsHttp.JSONDecode, statsHttp, raw)
    if not decodedOk then data = tonumber(raw) end
    return tonumber(data) or 0, nil
end

local function utcDate(t) return os.date("!%Y-%m-%d", t) end
local function utcHour(t) return os.date("!%H", t) end
local function fmtNum(v)
    local n = math.max(0, math.floor(tonumber(v) or 0))
    local s = tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse()
    if s:sub(1, 1) == "," then s = s:sub(2) end
    return s
end
local function incrStat(path) statsReq("PUT", STATS_PATH .. path, {[".sv"] = {increment = 1}}) end

local function sanitizedExecutor()
    local name = "Unknown"
    pcall(function()
        if identifyexecutor then
            local e = identifyexecutor()
            if type(e) == "string" and e ~= "" then
                name = (e:gsub("[^%w%._%-%s]", "")):sub(1, 32)
            end
        end
    end)
    return name
end

if REPORT_STATS and httpReq then
    task.spawn(function()
        local now = os.time()
        local day, hour = utcDate(now), utcHour(now)
        totalExecutionsRequest("PUT", { [".sv"] = { increment = 1 } })
        incrStat("/daily/" .. day)
        incrStat("/hourly/" .. day .. "/" .. hour)
        incrStat("/users/" .. player.UserId .. "/count")
        statsReq("PATCH", STATS_PATH .. "/users/" .. player.UserId, {n = player.Name, t = now})
    end)
    task.spawn(function()
        local path = STATS_PATH .. "/live/" .. statsSession
        local executor = sanitizedExecutor()
        while not unloading do
            statsReq("PUT", path, {last_seen = os.time(), executor = executor})
            task.wait(15)
        end
        statsReq("DELETE", path)
    end)
end

function Live.setRangeUI()
    for key, b in pairs(Live.rangeBtns or {}) do
        if b.Parent then
            local on = key == Live.range
            b.BackgroundTransparency = on and T.Select or 1
            b.TextColor3 = on and C.White or C.Muted
        end
    end
end

function Live.drawChart()
    if not (Live.bars and Live.bars.Parent and Live.axis and Live.axis.Parent) then return end
    for _, ch in ipairs(Live.bars:GetChildren()) do if ch:IsA("GuiObject") then ch:Destroy() end end
    for _, ch in ipairs(Live.axis:GetChildren()) do if ch:IsA("GuiObject") then ch:Destroy() end end
    local values, labels = Live.chartValues, Live.chartLabels
    local maxV, sum = 1, 0
    for _, v in ipairs(values) do
        v = math.max(0, tonumber(v) or 0)
        maxV, sum = math.max(maxV, v), sum + v
    end
    Live.chartMeta.Text = Live.range == "24h" and "per 2 jam" or "per hari"
    Live.chartSum.Text = fmtNum(sum) .. " total"
    local n = math.max(1, #values)
    for i, v in ipairs(values) do
        local slot = make("Frame", {LayoutOrder = i, Size = UDim2.new(1 / n, -3, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0}, Live.bars)
        local h = math.max(3, math.floor((math.max(0, tonumber(v) or 0) / maxV) * 86))
        local bar = make("Frame", {
            AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0),
            Size = UDim2.new(0.56, 0, 0, h), BackgroundColor3 = C.Knob, BorderSizePixel = 0
        }, slot)
        corner(bar, 3)
        local ax = make("Frame", {LayoutOrder = i, Size = UDim2.new(1 / n, -3, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0}, Live.axis)
        label(ax, tostring(labels[i] or ""), n > 14 and 10 or 11, UDim2.new(), UDim2.fromScale(1, 1), Enum.Font.Gotham, C.Muted, Enum.TextXAlignment.Center)
    end
end

function Live.redraw()
    Live.drawChart()
end

local function refreshStats()
    if Live.busy then return end
    Live.busy = true
    pcall(function()
        local now, anyOk = os.time(), false
        local totalValue, totalErr = totalExecutionsRequest("GET")
        if not totalErr then
            Live.total = fmtNum(totalValue)
            anyOk = true
        end
        local function get(path, q)
            local d, e = statsReq("GET", STATS_PATH .. path, nil, q)
            if not e then anyOk = true end
            return d
        end
        local liveData = get("/live")
        local daily = get("/daily")
        if type(daily) ~= "table" then daily = {} end
        local liveCount, execCount = 0, {}
        if type(liveData) == "table" then
            for _, en in pairs(liveData) do
                if type(en) == "table" and now - (tonumber(en.last_seen) or 0) <= 45 then
                    liveCount += 1
                    local ex = tostring(en.executor or "Unknown")
                    execCount[ex] = (execCount[ex] or 0) + 1
                end
            end
        end
        local topName, topN = "-", 0
        for name, count in pairs(execCount) do
            if count > topN then topName, topN = name, count end
        end

        local range = Live.range
        local chart, labels = {}, {}
        if range == "24h" then
            local curH = math.floor(now / 3600)
            local first = curH - 23
            local byDay = {}
            for h = first, curH do
                local dayKey = utcDate(h * 3600)
                if byDay[dayKey] == nil then
                    local d = get("/hourly/" .. dayKey)
                    byDay[dayKey] = type(d) == "table" and d or {}
                end
            end
            for g = 0, 11 do
                local h1 = first + g * 2
                local s1, s2 = h1 * 3600, (h1 + 1) * 3600
                local d1, d2 = byDay[utcDate(s1)] or {}, byDay[utcDate(s2)] or {}
                chart[#chart + 1] = (tonumber(d1[utcHour(s1)]) or 0) + (tonumber(d2[utcHour(s2)]) or 0)
                labels[#labels + 1] = utcHour(s1)
            end
        elseif range == "30d" then
            for g = 14, 0, -1 do
                local a = now - (g * 2 + 1) * 86400
                local b = a + 86400
                chart[#chart + 1] = (tonumber(daily[utcDate(a)]) or 0) + (tonumber(daily[utcDate(b)]) or 0)
                labels[#labels + 1] = os.date("!%d", b)
            end
        else
            for off = 6, 0, -1 do
                local stamp = now - off * 86400
                chart[#chart + 1] = tonumber(daily[utcDate(stamp)]) or 0
                labels[#labels + 1] = os.date("!%a", stamp)
            end
        end

        if not anyOk then
            Live.updated, Live.online = "Firebase tidak tersedia", "OFFLINE"
            Live.topExecutor, Live.topExecutorN = "-", "--"
            return
        end
        Live.updated = "Updated " .. os.date("%H:%M")
        Live.online = fmtNum(liveCount)
        Live.topExecutor, Live.topExecutorN = topName, fmtNum(topN)
        Live.chartValues, Live.chartLabels = chart, labels
    end)
    Live.busy = false
    Live.lastFetch = os.clock()
    Live.redraw()
end

function Live.requestRefresh()
    if Live.busy or unloading then return end
    task.spawn(refreshStats)
end

local function buildChartBlock(row)
    local panel = make("Frame", {
        Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -32, 1, -20),
        BackgroundColor3 = C.Panel2, BackgroundTransparency = T.Field, BorderSizePixel = 0
    }, row)
    corner(panel, 10)
    stroke(panel, GLASS_LINE, 1, 0.85)

    Live.rangeBtns = {}
    for i, key in ipairs({"24h", "7d", "30d"}) do
        local b = make("TextButton", {
            AutoButtonColor = false, BorderSizePixel = 0, Text = key,
            Font = Enum.Font.GothamMedium, TextSize = 14,
            Position = UDim2.new((i - 1) / 3, 6, 0, 8), Size = UDim2.new(1 / 3, -9, 0, 28),
            BackgroundColor3 = C.Selected, BackgroundTransparency = 1, TextColor3 = C.Muted, ZIndex = 4
        }, panel)
        corner(b, 8)
        Live.rangeBtns[key] = b
        b.MouseButton1Click:Connect(function()
            Live.range = key
            Live.setRangeUI()
            Live.lastFetch = 0
            Live.requestRefresh()
        end)
    end
    Live.setRangeUI()

    label(panel, "Executions", 14, UDim2.fromOffset(14, 44), UDim2.new(0.5, -14, 0, 20), Enum.Font.GothamBold, C.Text)
    Live.chartMeta = label(panel, "per day", 12, UDim2.new(0.5, 0, 0, 44), UDim2.new(0.5, -14, 0, 20), Enum.Font.Gotham, C.Muted, Enum.TextXAlignment.Right)

    local plot = make("Frame", {Position = UDim2.fromOffset(14, 70), Size = UDim2.new(1, -28, 0, 90), BackgroundTransparency = 1, BorderSizePixel = 0}, panel)
    for i = 0, 3 do
        make("Frame", {
            Position = UDim2.new(0, 0, i / 3, 0), Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = GLASS_LINE, BackgroundTransparency = 0.92, BorderSizePixel = 0
        }, plot)
    end
    Live.bars = make("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0}, plot)
    make("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 3),
        HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder
    }, Live.bars)
    Live.axis = make("Frame", {Position = UDim2.fromOffset(14, 164), Size = UDim2.new(1, -28, 0, 16), BackgroundTransparency = 1, BorderSizePixel = 0}, panel)
    make("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 3),
        HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder
    }, Live.axis)
    Live.chartSum = label(panel, "0 total", 12, UDim2.fromOffset(14, 184), UDim2.new(1, -28, 0, 18), Enum.Font.Gotham, C.Muted)

    Live.drawChart()
    if os.clock() - Live.lastFetch > 8 then Live.requestRefresh() end
end

local liveChartItem = item("Executions", "custom")
liveChartItem.height = 232
liveChartItem.build = buildChartBlock

task.spawn(function()
    task.wait(2)
    while not unloading do
        local chartShown = Live.bars and Live.bars.Parent
        if chartShown then refreshStats() end
        for _ = 1, 25 do
            if unloading then return end
            task.wait(1)
        end
    end
end)

local function colorToHex(color)
    return string.format("%02X%02X%02X",
        math.floor(color.R * 255 + 0.5), math.floor(color.G * 255 + 0.5), math.floor(color.B * 255 + 0.5))
end

local function hexToColor(hex, fallback)
    if type(hex) == "string" then
        local r, g, b = string.match(hex, "^#?(%x%x)(%x%x)(%x%x)$")
        if r then
            return Color3.fromRGB(tonumber(r, 16), tonumber(g, 16), tonumber(b, 16))
        end
    end
    return fallback or Color3.new(1, 1, 1)
end

local AutoParry = (function()
    local LP = player
    local KEYS = {
        enabled = "Survivor|AUTO PARRY|Auto Parry",
        trigger = "Survivor|AUTO PARRY|Parry Trigger",
        legit = "Survivor|AUTO PARRY|Legit Parry",
        face = "Survivor|AUTO PARRY|Face Sensitivity",
        skip = "Survivor|AUTO PARRY|Skip Parry",
        show = "Survivor|AUTO PARRY|Show Range",
        color = "Survivor|AUTO PARRY|Range Color",
        range = "Survivor|AUTO PARRY|Range",
    }
    local function getRoot()
        local character = LP.Character
        return character and character:FindFirstChild("HumanoidRootPart")
    end
    local function getHumanoid()
        local character = LP.Character
        return character and character:FindFirstChildOfClass("Humanoid")
    end

	local Parry = {
		Enabled = false,
		Range = 14,
		ReachBonus = 2,
		FaceSensitivity = 6,
		AggressiveMode = true,
		SafetyParry = false,
		Distance = 15,
		FaceBias = 10,
		CircleVisible = false,
		RangeColor = Color3.fromRGB(255, 255, 255),
        Generation = 0,
	}
	local function EDGE_ShouldPassFaceCheck(killerRoot, playerRoot)
		if Parry.AggressiveMode then return true end
		if not killerRoot or not playerRoot then return false end
		local offset = playerRoot.Position - killerRoot.Position
		offset = Vector3.new(offset.X, 0, offset.Z)
		local look = killerRoot.CFrame.LookVector
		look = Vector3.new(look.X, 0, look.Z)
		if offset.Magnitude < 0.05 or look.Magnitude < 0.05 then return true end
		local sensitivity = math.clamp(tonumber(Parry.FaceSensitivity) or 10, 0, 10) / 10
		local maxAngle = 20 + sensitivity * 100
		local dist = offset.Magnitude
		if dist <= 2.5 then return true end
		if dist <= 7 then maxAngle = math.min(maxAngle + 45, 160) end
		return look.Unit:Dot(offset.Unit) >= math.cos(math.rad(maxAngle))
	end
	Parry.ShouldPassFaceCheck = EDGE_ShouldPassFaceCheck
	local EDGE_ParryEngine = {
		LastAttempt = 0,
		LastSuccess = 0,
		SeenAnimators = setmetatable({}, { __mode = "k" }),
		SeenTools = setmetatable({}, { __mode = "k" }),
		SeenModels = setmetatable({}, { __mode = "k" }),
		ActiveClient = nil,
		ClientModule = nil,
		ClientHooked = false,
		WarnedFallback = false,
		WarnedMissingTool = false,
	}

	local EDGE_KillerAttackIds = {
		["127417297154354"] = true, ["83333467665074"] = true, ["135002183282873"] = true, ["121216847022485"] = true,
		["105374834496520"] = true, ["111920872708571"] = true, ["129626174716003"] = true, ["113691709436161"] = true,
		["81963230963908"] = true, ["84926129581106"] = true, ["101636125032002"] = true, ["125430111937587"] = true,
		["100014992013740"] = true, ["88848807662765"] = true, ["123809268724645"] = true, ["74968262036854"] = true,
		["113255068724446"] = true, ["93902163029544"] = true, ["75618342544502"] = true, ["104540716539347"] = true,
		["79310600168078"] = true, ["117042998468241"] = true, ["133963973694098"] = true, ["106871536134254"] = true,
		["138720291317243"] = true, ["71008020992570"] = true, ["72742711718023"] = true, ["72908958549833"] = true,
		["73923929500477"] = true, ["75857500533792"] = true, ["76385865186777"] = true, ["76503974441748"] = true,
		["77081789642514"] = true, ["78432063483146"] = true, ["78935059863801"] = true, ["79935565590141"] = true,
		["79965656177566"] = true, ["80411309607666"] = true, ["82666958311998"] = true, ["83873880822918"] = true,
		["84525330720658"] = true, ["85030641905220"] = true, ["89185525343404"] = true, ["92125118598365"] = true,
		["92362656727126"] = true, ["92554564590253"] = true, ["96839438835309"] = true, ["99472251587670"] = true,
		["102055678391920"] = true, ["104689417033027"] = true, ["109402730355822"] = true, ["112166042383605"] = true,
		["112633191985365"] = true, ["112840768179724"] = true, ["115244153053858"] = true, ["117207742458428"] = true,
		["118907603246885"] = true, ["119752564209631"] = true, ["121571390309073"] = true, ["122812055447896"] = true,
		["123047897844134"] = true, ["123812278891591"] = true, ["124706657239027"] = true, ["124735239320776"] = true,
		["125224839697689"] = true, ["126081405469607"] = true, ["126497551689502"] = true, ["126527634689050"] = true,
		["126626340093785"] = true, ["126751859125353"] = true, ["128241974219045"] = true, ["129784271201071"] = true,
		["130012819736632"] = true, ["130585295123651"] = true, ["130593238885843"] = true, ["132817836308238"] = true,
		["133002120549396"] = true, ["133881825716964"] = true, ["134838390519433"] = true, ["135403091566760"] = true,
		["135727476735024"] = true, ["136365031119137"] = true, ["137504605181913"] = true, ["137688077908355"] = true,
		["137795837089724"] = true, ["137846825408335"] = true, ["138045669415653"] = true, ["117187218825161"] = true,
		["105221485497534"] = true, ["86868198964957"] = true, ["134758728973154"] = true, ["132636403911470"] = true,
		["125350153877085"] = true, ["2874840706"] = true, ["110850539331763"] = true, ["72042024"] = true,
		["139369275981139"] = true, ["117070354890871"] = true, ["73681849513551"] = true,
	}

	_G.EdgeKillerAttackIds = EDGE_KillerAttackIds

	local VD_NO_PARRY_ANIMS = {
		["101443662521580"] = "Veil Spear Throw 1",
		["127622545856523"] = "Veil Spear Throw 2",
		["76744850905644"]  = "Myers Grab",
		["71001061734896"]  = "Take Out Spear",
		["129669521834246"] = "Put Away Spear",
	}

	local VD_OPTIONAL_ATTACK_ANIMS = {
		["106871536134254"] = { Name = "Masked Alex Attack", Default = true },
		["117070354890871"] = { Name = "Masked Alex Lunge", Default = true },
		["73681849513551"]  = { Name = "Hidden Dash", Default = true },
		["100014992013740"] = { Name = "Abyswalker Slash", Default = true },
	}

	_G.EdgeOptionalAttackAnims = VD_OPTIONAL_ATTACK_ANIMS

	local VD_SkipParryOptions = {}
	local EDGE_SKIP_PARRY_RANGE = 10000
	local EDGE_LungeAnimationIds = {
		["117070354890871"] = true,
		["73681849513551"] = true,
	}

	local EDGE_IgnoredParryAnimationIds = {
		["86266790353635"] = true, ["84093948968516"] = true,
		["102746205979822"] = true, ["99210996402874"] = true,
		["121108316060822"] = true, ["109928123357793"] = true,
		["110466971021611"] = true, ["110355011987939"] = true,
		["135181748009911"] = true, ["77210283630654"] = true,
		["108211560927158"] = true, ["104192089592095"] = true,
		["109257644640676"] = true, ["98163597193511"] = true,
		["111223305405046"] = true, ["75258958842388"] = true,
		["93136435416899"] = true, ["92098503722633"] = true,
		["117886494230451"] = true,
	}

	local function EDGE_AnimationId(animTrack)
		local id = ""
		pcall(function() id = tostring(animTrack.Animation.AnimationId):match("%d+") or "" end)
		return id
	end

	local function EDGE_IsKillerModel(model)
		if not model or not model:IsA("Model") or model == LP.Character then return false end
		if not model:FindFirstChildOfClass("Humanoid") or not model:FindFirstChild("HumanoidRootPart") then return false end
		local player = Players:GetPlayerFromCharacter(model)
		if player == LP then return false end

		local function flagged(instance)
			return instance and (instance:GetAttribute("Role") == "Killer"
				or instance:GetAttribute("IsKiller") == true)
		end
		if flagged(model) or flagged(player) then return true end

		if player and player.Team then
			local teamName = player.Team.Name:lower()
			if teamName:find("killer") or teamName:find("slasher")
				or teamName:find("hunter") or teamName:find("monster") then return true end
			if not teamName:find("survivor") and not teamName:find("lobby")
				and not teamName:find("spectat") then return true end
		end

		local killersFolder = workspace:FindFirstChild("Killers")
		if killersFolder and model:IsDescendantOf(killersFolder) then return true end

		local name = model.Name:lower()
		for _, word in ipairs({"zombie","slasher","monster","killer","veil","stalker","masked","abysswalker","hunter"}) do
			if name:find(word, 1, true) then return true end
		end
		return false
	end

	local function EDGE_ScanKillerModels()
		local result, seen = {}, {}
		local function add(model)
			if model and not seen[model] and EDGE_IsKillerModel(model) then
				seen[model] = true
				table.insert(result, model)
			end
		end
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LP then add(player.Character) end
		end
		local killersFolder = workspace:FindFirstChild("Killers")
		if killersFolder then
			for _, obj in ipairs(killersFolder:GetDescendants()) do
				if obj:IsA("Model") then add(obj) end
			end
		end
		for _, obj in ipairs(workspace:GetChildren()) do
			if obj:IsA("Model") then add(obj) end
		end
		return result
	end

	local EDGE_KillerCache = {}
	local EDGE_KillerSet = setmetatable({}, { __mode = "k" })
	local EDGE_KillerCacheReady = false
	EDGE_ParryEngine.KillerCacheConnections = EDGE_ParryEngine.KillerCacheConnections or {}
	local function EDGE_AddKillerModel(model)
		if not model or not model.Parent or EDGE_KillerSet[model] then return end
		if EDGE_IsKillerModel(model) then
			EDGE_KillerSet[model] = true
			EDGE_KillerCache[#EDGE_KillerCache + 1] = model
		end
	end
	local function EDGE_RemoveKillerModel(model)
		if not model or not EDGE_KillerSet[model] then return end
		EDGE_KillerSet[model] = nil
		for index = #EDGE_KillerCache, 1, -1 do
			if EDGE_KillerCache[index] == model then table.remove(EDGE_KillerCache, index); break end
		end
	end
	local function EDGE_ModelForInstance(instance)
		if not instance then return nil end
		if instance:IsA("Model") then return instance end
		return instance:FindFirstAncestorOfClass("Model")
	end
	local function EDGE_WatchKillerPlayer(targetPlayer)
		if targetPlayer == LP then return end
		local function refreshCharacter()
			local character = targetPlayer.Character
			if character then
				task.defer(function()
					if EDGE_IsKillerModel(character) then EDGE_AddKillerModel(character)
					else EDGE_RemoveKillerModel(character) end
				end)
			end
		end
		table.insert(EDGE_ParryEngine.KillerCacheConnections, targetPlayer.CharacterAdded:Connect(function(character)
			task.defer(EDGE_AddKillerModel, character)
		end))
		table.insert(EDGE_ParryEngine.KillerCacheConnections, targetPlayer:GetPropertyChangedSignal("Team"):Connect(refreshCharacter))
		refreshCharacter()
	end
	table.insert(EDGE_ParryEngine.KillerCacheConnections, Players.PlayerAdded:Connect(EDGE_WatchKillerPlayer))
	table.insert(EDGE_ParryEngine.KillerCacheConnections, Players.PlayerRemoving:Connect(function(targetPlayer)
		if targetPlayer.Character then EDGE_RemoveKillerModel(targetPlayer.Character) end
	end))
	for _, targetPlayer in ipairs(Players:GetPlayers()) do EDGE_WatchKillerPlayer(targetPlayer) end
	table.insert(EDGE_ParryEngine.KillerCacheConnections, workspace.DescendantAdded:Connect(function(instance)
		if instance:IsA("Model") or instance:IsA("Humanoid") or instance.Name == "HumanoidRootPart" then
			local model = EDGE_ModelForInstance(instance)
			if model then task.defer(EDGE_AddKillerModel, model) end
		end
	end))
	table.insert(EDGE_ParryEngine.KillerCacheConnections, workspace.DescendantRemoving:Connect(function(instance)
		if instance:IsA("Model") then
			EDGE_RemoveKillerModel(instance)
		elseif instance:IsA("Humanoid") or instance.Name == "HumanoidRootPart" then
			local model = EDGE_ModelForInstance(instance)
			if model then EDGE_RemoveKillerModel(model) end
		end
	end))
	task.spawn(function()
		local count = 0
		pcall(function()
			for _, targetPlayer in ipairs(Players:GetPlayers()) do
				if targetPlayer.Character then EDGE_AddKillerModel(targetPlayer.Character) end
			end
			local killersFolder = workspace:FindFirstChild("Killers")
			if killersFolder then
				for _, object in ipairs(killersFolder:GetDescendants()) do
					if object:IsA("Model") then EDGE_AddKillerModel(object) end
					count += 1
					if count % 1400 == 0 then task.wait() end
				end
			end
			for _, object in ipairs(workspace:GetChildren()) do
				if object:IsA("Model") then EDGE_AddKillerModel(object) end
			end
		end)
		EDGE_KillerCacheReady = true
	end)
	local function EDGE_GetKillerModels()
		local alive = {}
		for index = #EDGE_KillerCache, 1, -1 do
			local model = EDGE_KillerCache[index]
			if not model or not model.Parent then
				if model then EDGE_RemoveKillerModel(model) else table.remove(EDGE_KillerCache, index) end
			else
				alive[#alive + 1] = model
			end
		end
		return alive
	end

	local function EDGE_GetParryTool()
		local character = LP.Character
		local backpack = LP:FindFirstChildOfClass("Backpack")
		local equipped = tostring(LP:GetAttribute("EquippedItem") or ""):lower()
		if equipped:find("parry", 1, true) or equipped:find("dagger", 1, true) then
			if character then
				local tool = character:FindFirstChild("Parrying Dagger") or character:FindFirstChild("Parry Dagger")
				if tool then return tool end
			end
			if backpack then
				local tool = backpack:FindFirstChild("Parrying Dagger") or backpack:FindFirstChild("Parry Dagger")
				if tool then return tool end
			end
			return true
		end
		local containers = {}
		if character then table.insert(containers, character) end
		if backpack then table.insert(containers, backpack) end
		for _, container in ipairs(containers) do
			for _, child in ipairs(container:GetChildren()) do
				local name = child.Name:lower()
				if name:find("parry", 1, true) or name:find("dagger", 1, true) then return child end
			end
		end
		return nil
	end

	function EDGE_ParryEngine.IsReadyToScanClient()
		local E = EDGE_ParryEngine
		if unloading or not Parry.Enabled then return false end
		if tick() < (E.CDUntil or 0) then return false end

		local tool = EDGE_GetParryTool()
		if typeof(tool) ~= "Instance" or not tool.Parent then return false end
		if tool:IsA("Tool") and not tool.Enabled then return false end

		local client = E.ActiveClient or _G.EDGE_ActiveParryClient or _G.VD_ActiveParryClient
		if type(client) == "table" then
			if client.isParryOnCooldown or client.isParryResolving then return false end
			if type(client.CanUse) == "function" then
				local okUse, canUse = pcall(client.CanUse, client)
				if okUse and canUse == false then return false end
			end
		end
		return true
	end

	function EDGE_ParryEngine.CanScanNow()
		return EDGE_ParryEngine.IsReadyToScanClient()
	end

	local function EDGE_FindParryClient(noScan)
		local function usable(value)
			return type(value) == "table" and type(value.Parry) == "function"
				and value.tool and value.tool.Parent
		end
		if usable(EDGE_ParryEngine.ActiveClient) then return EDGE_ParryEngine.ActiveClient end
		if usable(_G.EDGE_ActiveParryClient) then
			EDGE_ParryEngine.ActiveClient = _G.EDGE_ActiveParryClient
			return EDGE_ParryEngine.ActiveClient
		end
		if usable(_G.VD_ActiveParryClient) then
			EDGE_ParryEngine.ActiveClient = _G.VD_ActiveParryClient
			return EDGE_ParryEngine.ActiveClient
		end

		if not EDGE_ParryEngine.ClientModule then
			pcall(function()
				local replicated = game:GetService("ReplicatedStorage")
				local modules = replicated:FindFirstChild("Modules")
				local items = modules and modules:FindFirstChild("Items")
				local dagger = items and items:FindFirstChild("ParryingDagger")
				local moduleScript = dagger and dagger:FindFirstChild("ParryClient")
				if moduleScript then EDGE_ParryEngine.ClientModule = require(moduleScript) end
			end)
		end

		local moduleTable = EDGE_ParryEngine.ClientModule
		if type(moduleTable) == "table" and not EDGE_ParryEngine.ClientHooked then
			EDGE_ParryEngine.ClientHooked = true
			pcall(function()
				local originalNew = moduleTable.new
				if type(originalNew) == "function" then
					moduleTable.new = function(...)
						local client = originalNew(...)
						EDGE_ParryEngine.ActiveClient = client
						_G.EDGE_ActiveParryClient = client
						_G.VD_ActiveParryClient = client
						return client
					end
				end
			end)
		end

		if not noScan and typeof(getgc) == "function"
			and tick() - (EDGE_ParryEngine.LastGcScan or 0) > (EDGE_ParryEngine.ForceScan and 0 or 3) then
			EDGE_ParryEngine.ForceScan = false
			EDGE_ParryEngine.LastGcScan = tick()
			local ok, objects = pcall(function() return getgc(true) end)
			if ok and type(objects) == "table" then
				for index, object in ipairs(objects) do

					if type(object) == "table" then
						local meta = getmetatable(object)
						if (moduleTable ~= nil and meta == moduleTable) or rawget(object, "parryEvent")
							or rawget(object, "daggerFolder") or rawget(object, "tool") then
							if usable(object) then
								EDGE_ParryEngine.ActiveClient = object
								_G.EDGE_ActiveParryClient = object
								_G.VD_ActiveParryClient = object
								return object
							end
						end
					end
					if index % 15000 == 0 then task.wait() end
				end
			end
		end
		return nil
	end

	function EDGE_ParryEngine.RescanAfterParry()
		local E = EDGE_ParryEngine
		if E.Rescanning or unloading then return end
		E.Rescanning = true
		task.spawn(function()
			local deadline = tick() + 12
			while not unloading and Parry.Enabled and tick() < deadline do
				if E.CanScanNow() then
					pcall(EDGE_FindParryClient, true)
					break
				end
				task.wait(0.15)
			end
			E.Rescanning = false
		end)
	end

	task.spawn(function()
		while not unloading do
			if Parry.Enabled then pcall(EDGE_FindParryClient) end
			task.wait(1)
		end
	end)

	local EDGE_ParryButtonNames = { "Gui-mob", "action", "Parry", "parry", "Dagger", "dagger" }
	local function EDGE_FindParryButton()
		local playerGui = LP:FindFirstChildOfClass("PlayerGui")
		if not playerGui then return nil end
		for _, guiName in ipairs({ "Survivor-mob", "Survivor" }) do
			local gui = playerGui:FindFirstChild(guiName)
			local controls = gui and gui:FindFirstChild("Controls")
			if controls then
				for _, n in ipairs(EDGE_ParryButtonNames) do
					local b = controls:FindFirstChild(n)
					if b and b:IsA("GuiObject") then return b end
				end
			end
		end
		return nil
	end

	local function EDGE_PressButton(btn)
		local E = EDGE_ParryEngine
		if unloading or controlState[KEYS.enabled] ~= true or not Parry.Enabled then return false end
		if E.PressActive and tick() - (E.PressAt or 0) < 0.5 then return false end
		if tick() - (E.PressAt or 0) < 0.03 then return false end
		E.PressAt = tick()
		E.PressActive = true

		local downDone, usedTouch = false, false
		local touchId, tx, ty = 9100 + math.random(1, 800), 0, 0

		if typeof(firesignal) == "function" then
			downDone = pcall(function() firesignal(btn.MouseButton1Down) end)
		end

		if not downDone and typeof(getconnections) == "function" then
			local ok, links = pcall(function() return getconnections(btn.MouseButton1Down) end)
			if ok and type(links) == "table" then
				for _, link in ipairs(links) do
					if pcall(function() link:Fire() end) then downDone = true end
				end
			end
		end

		if not downDone then
			local ok = pcall(function()
				local vim = game:GetService("VirtualInputManager")
				local ap, as = btn.AbsolutePosition, btn.AbsoluteSize
				local ix, iy = 0, 0
				local sg = btn:FindFirstAncestorWhichIsA("ScreenGui")
				if not (sg and sg.IgnoreGuiInset) then
					local inset = game:GetService("GuiService"):GetGuiInset()
					ix, iy = inset.X, inset.Y
				end
				tx, ty = ap.X + as.X * 0.5 + ix, ap.Y + as.Y * 0.5 + iy
				vim:SendTouchEvent(touchId, 0, tx, ty)
			end)
			if ok then downDone, usedTouch = true, true end
		end

		local released = false
		local function release()
			if released then return end
			released = true
			if usedTouch then
				pcall(function() game:GetService("VirtualInputManager"):SendTouchEvent(touchId, 2, tx, ty) end)
			else
				if typeof(firesignal) == "function" then
					pcall(function() firesignal(btn.MouseButton1Up) end)
				end
				if typeof(getconnections) == "function" and not (typeof(firesignal) == "function") then
					local ok, links = pcall(function() return getconnections(btn.MouseButton1Up) end)
					if ok and type(links) == "table" then
						for _, link in ipairs(links) do pcall(function() link:Fire() end) end
					end
				end
			end
			E.PressActive = false
		end
		task.defer(release)

		task.delay(0.3, function() if not released then release() end E.PressActive = false end)
		return downDone
	end

	local function EDGE_TryFallbackParry()
		local fired = false
		if unloading or controlState[KEYS.enabled] ~= true or not Parry.Enabled then return false end
		if tick() < (EDGE_ParryEngine.CDUntil or 0) then return false end
		local btn = EDGE_FindParryButton()
		if btn then
			local ok, res = pcall(EDGE_PressButton, btn)
			if ok and res then fired = true end
		end

		if not fired then
			local tool = EDGE_GetParryTool()
			if typeof(tool) == "Instance" and tool:IsA("Tool") then
				if pcall(function() tool:Activate() end) then fired = true end
			end
		end
		return fired
	end

	local EDGE_Busy = { HoldingPrompt = false, HoldSince = 0, UntilTime = 0, VaultUntil = 0 }
	do
		local PPS = game:GetService("ProximityPromptService")
		local function isVaultPrompt(prompt)
			local text = ""
			pcall(function()
				text = string.lower(tostring(prompt.Name) .. " " .. tostring(prompt.ActionText) .. " " .. tostring(prompt.ObjectText))
				local p = prompt.Parent
				for _ = 1, 3 do
					if not p then break end
					text = text .. " " .. string.lower(tostring(p.Name))
					p = p.Parent
				end
			end)
			for _, w in ipairs({ "vault", "window", "slide", "mantle", "jump" }) do
				if text:find(w, 1, true) then return true end
			end
			return false
		end
		trackConnection(PPS.PromptButtonHoldBegan:Connect(function(prompt, player)
			if player == LP then
				EDGE_Busy.HoldingPrompt = true
				EDGE_Busy.HoldSince = tick()
				if isVaultPrompt(prompt) then EDGE_Busy.VaultUntil = tick() + 1.2 end
			end
		end))
		trackConnection(PPS.PromptButtonHoldEnded:Connect(function(prompt, player)
			if player == LP then
				EDGE_Busy.HoldingPrompt = false
				EDGE_Busy.UntilTime = math.max(EDGE_Busy.UntilTime, tick() + 0.35)
				if isVaultPrompt(prompt) then EDGE_Busy.VaultUntil = math.max(EDGE_Busy.VaultUntil, tick() + 0.9) end
			end
		end))
		trackConnection(PPS.PromptTriggered:Connect(function(prompt, player)
			if player == LP then
				EDGE_Busy.HoldingPrompt = false
				EDGE_Busy.UntilTime = tick() + 1.2
				if isVaultPrompt(prompt) then EDGE_Busy.VaultUntil = tick() + 1.2 end
			end
		end))
	end

	local EDGE_BusyAttrPatterns = {
		"repair","generator","unhook","hooking","rescu","gate","vault","slid","mantle","pallet","dropping","interact","opening",
	}
	local EDGE_BusyAnimKeywords = {
		"repair","generator","unhook","rescue","hook","gate","exit","vault","window","pallet","drop",
	}
	local EDGE_VaultAnimKeywords = { "vault", "window", "slide", "sliding", "mantle" }

	local EDGE_NearWords = { "near", "range", "close", "prompt", "target", "avail", "able", "hover", "focus", "detect", "touch", "inside", "within", "seen", "visible", "nearby" }
	local function EDGE_IsActionFlagName(n)
		if n:find("^can") or n:find("^has") or n:find("^allow") then return false end
		for _, w in ipairs(EDGE_NearWords) do
			if n:find(w, 1, true) then return false end
		end
		return n:find("^is") ~= nil or n:find("^doing") ~= nil or n:find("^current") ~= nil or n:find("ing$") ~= nil
	end

	local function EDGE_AttrBusy(instance)
		local ok, attrs = pcall(function() return instance:GetAttributes() end)
		if not ok or type(attrs) ~= "table" then return false end
		for name, value in pairs(attrs) do
			if value == true then
				local n = string.lower(tostring(name))
				if EDGE_IsActionFlagName(n) then
					for _, pattern in ipairs(EDGE_BusyAttrPatterns) do
						if n:find(pattern, 1, true) then return true end
					end
				end
			end
		end
		return false
	end

	local function EDGE_ParryDeny(why)
		local E = EDGE_ParryEngine
		E.LastDeny = why
		return false
	end

	local EDGE_ActionBusyWords = {
		"repair", "generator", "vault", "window", "slid", "mantle", "heal", "unhook", "rescu",
		"hook", "gate", "exit", "open", "drop", "pallet", "interact", "sabotage", "pickup", "carry",
	}
	local EDGE_ActionAttrNames = { "action", "Action", "CurrentAction", "currentAction" }
	local function EDGE_ActionBusy(character)
		local interactable = character and character:FindFirstChild("CheckInterractable")
		if not interactable then return false end
		for _, name in ipairs(EDGE_ActionAttrNames) do
			local value = interactable:GetAttribute(name)
			if type(value) == "string" and value ~= "" then
				local text = string.lower(value)
				if not text:find("parry", 1, true) and text ~= "none" and text ~= "idle" then
					for _, word in ipairs(EDGE_ActionBusyWords) do
						if text:find(word, 1, true) then return true end
					end
				end
			end
		end
		return false
	end

	local EDGE_SafetyAttrs = { "isVaulting", "isSliding", "isRepairing", "isUnhooking", "isHealing" }

	local EDGE_SafetyCap = { isVaulting = 0.3, isSliding = 0.3, isRepairing = 6, isUnhooking = 6, isHealing = 6 }

	local EDGE_SafetyStill = { isRepairing = true, isUnhooking = true, isHealing = true }
	local EDGE_SafetySince = {}
	local EDGE_SafetyBound = setmetatable({}, { __mode = "k" })
	local function EDGE_BindSafety(ci)
		if EDGE_SafetyBound[ci] then return end
		EDGE_SafetyBound[ci] = true
		for _, attr in ipairs(EDGE_SafetyAttrs) do
			local function upd(initial)
				if ci:GetAttribute(attr) == true then

					EDGE_SafetySince[attr] = EDGE_SafetySince[attr] or (initial and -1e9 or os.clock())
				else
					EDGE_SafetySince[attr] = nil
				end
			end
			upd(true)
			trackConnection(ci:GetAttributeChangedSignal(attr):Connect(function() upd(false) end))
		end
	end
	local function EDGE_IsSafeToParry(char)
		local on = Parry.Enabled and Parry.SafetyParry ~= false
		if not on then return true end
		if not char then return false end
		local ci = char:FindFirstChild("CheckInterractable")
		if not ci then return true end
		EDGE_BindSafety(ci)
		local now = os.clock()
		local root = char:FindFirstChild("HumanoidRootPart")
		local v = root and root.AssemblyLinearVelocity or Vector3.zero
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude
		for _, attr in ipairs(EDGE_SafetyAttrs) do
			if ci:GetAttribute(attr) == true then
				local since = EDGE_SafetySince[attr] or -1e9
				local cap = EDGE_SafetyCap[attr] or 1
				if now - since < cap then
					if EDGE_SafetyStill[attr] then
						if speed < 3 then return false end
					elseif speed >= 4 then
						return false
					end
				end
			end
		end
		return true
	end

	do
	local EDGE_StunWords = { "stun", "immobile", "dizzy", "paraly", "frozen", "freeze" }
	local EDGE_StunCache = setmetatable({}, { __mode = "k" })
	function EDGE_ParryEngine.IsImmobile(model)
		if not model then return false end
		local now = os.clock()
		local c = EDGE_StunCache[model]
		if c and now - c.t < 0.08 then return c.v end
		local result = false
		local function scan(inst)
			if not inst then return false end
			local ok, attrs = pcall(function() return inst:GetAttributes() end)
			if not ok or type(attrs) ~= "table" then return false end
			for name, value in pairs(attrs) do
				if value == true then
					local n = string.lower(tostring(name))
					if not n:find("^can") and not n:find("^has") and not n:find("immune", 1, true) and not n:find("resist", 1, true) then
						for _, w in ipairs(EDGE_StunWords) do
							if n:find(w, 1, true) then return true end
						end
					end
				end
			end
			return false
		end
		result = scan(model)
		if not result then
			local plr = Players:GetPlayerFromCharacter(model)
			result = scan(plr)
		end
		if not result then
			local hum = model:FindFirstChildOfClass("Humanoid")
			if hum and hum.PlatformStand == true then result = true end
		end
		if not result then
			local hum = model:FindFirstChildOfClass("Humanoid")
			local animator = hum and hum:FindFirstChildOfClass("Animator")
			if animator then
				local okT, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
				if okT and tracks then
					for _, playing in ipairs(tracks) do
						local label = ""
						pcall(function()
							label = string.lower(tostring(playing.Name or "") .. " " .. tostring(playing.Animation and playing.Animation.Name or ""))
						end)
						if label:find("stun", 1, true) or label:find("dizzy", 1, true) then result = true break end
					end
				end
			end
		end
		EDGE_StunCache[model] = { t = now, v = result }
		return result
	end
	end

	local EDGE_RemoteLearner = { Installed = false }

	local function EDGE_InstallRemoteLearner()
		local L = EDGE_RemoteLearner
		if L.Installed then return true end
		if typeof(hookmetamethod) ~= "function" or typeof(getnamecallmethod) ~= "function" then return false end
		local wrap = typeof(newcclosure) == "function" and newcclosure or function(fn) return fn end
		local old
		local ok = pcall(function()
			old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
				local method = getnamecallmethod()
				if (method == "FireServer" or method == "InvokeServer") and not unloading then
					local ours = false
					if typeof(checkcaller) == "function" then
						local okCaller, result = pcall(checkcaller)
						ours = okCaller and result == true
					end
					if not ours then
						local packed = table.pack(...)
						pcall(function()
							if typeof(self) ~= "Instance" then return end
							if string.lower(self.Name) ~= "parry" then return end
							if self.ClassName ~= "RemoteEvent" and self.ClassName ~= "RemoteFunction" then return end
							local E = EDGE_ParryEngine
							E.LearnedRemote = self
							E.LearnedArgs = packed
							E.LearnedAt = {
								tick = tick(),
								clock = os.time(),
								server = workspace:GetServerTimeNow(),
								character = LP.Character,
							}
						end)
					end
				end
				if typeof(setnamecallmethod) == "function" then pcall(setnamecallmethod, method) end
				return old(self, ...)
			end))
		end)
		L.Installed = ok and old ~= nil
		return L.Installed
	end

	local function EDGE_SubstituteRemoteValue(value, cap, depth)
		local kind = typeof(value)
		if kind == "Instance" then
			if cap.character and value == cap.character then return LP.Character or value end
			return value
		elseif kind == "number" then
			if math.abs(value - cap.server) < 5 then return workspace:GetServerTimeNow() end
			if math.abs(value - cap.tick) < 5 then return tick() end
			if math.abs(value - cap.clock) < 5 then return os.time() end
			return value
		elseif kind == "table" and depth < 2 then
			local copy = {}
			for key, inner in pairs(value) do
				copy[key] = EDGE_SubstituteRemoteValue(inner, cap, depth + 1)
			end
			return copy
		end
		return value
	end

	local function EDGE_FireLearnedRemote()
		local E = EDGE_ParryEngine
		local remote, packed, cap = E.LearnedRemote, E.LearnedArgs, E.LearnedAt
		if not (remote and packed and cap) or not remote.Parent then return false end
		local args = {}
		for index = 1, packed.n do
			args[index] = EDGE_SubstituteRemoteValue(packed[index], cap, 0)
		end
		local count = packed.n
		return pcall(function()
			if remote.ClassName == "RemoteFunction" then
				task.spawn(function()
					pcall(function() remote:InvokeServer(table.unpack(args, 1, count)) end)
				end)
			else
				remote:FireServer(table.unpack(args, 1, count))
			end
		end)
	end

	local function EDGE_TryParry(reason, killerRoot, fast)
        if unloading or controlState[KEYS.enabled] ~= true or not Parry.Enabled then return false end
		if killerRoot and EDGE_ParryEngine.IsImmobile(killerRoot.Parent) then return EDGE_ParryDeny("killer stun/immobile") end
		local closeNow, veryClose, pointBlank = false, false, false
		if killerRoot then
			local myRoot = getRoot()
			if myRoot then
				local d = (killerRoot.Position - myRoot.Position).Magnitude
				closeNow = d <= 6
				veryClose = d <= 3
				pointBlank = d <= 5
			end
		end
		if Parry.Enabled and Parry.AggressiveMode then fast = true end
		if not fast and tick() - EDGE_ParryEngine.LastAttempt < 0.002 then return false end
		local parryTool = EDGE_GetParryTool()
		if not parryTool then return EDGE_ParryDeny("parry dagger tidak ditemukan") end
		local character = LP.Character
		if character and typeof(parryTool) == "Instance" and parryTool:IsA("Tool") and parryTool.Parent ~= character then
			local holdingOther = false
			for _, c in ipairs(character:GetChildren()) do
				if c:IsA("Tool") and c ~= parryTool then holdingOther = true break end
			end
			local hum = character:FindFirstChildOfClass("Humanoid")
			if hum and not holdingOther then
				EDGE_ParryEngine.LastEquip = tick()
				pcall(function() hum:EquipTool(parryTool) end)
			end
		end
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not character or not humanoid or humanoid.Health <= 0 then return false end
		if not EDGE_IsSafeToParry(character) then return EDGE_ParryDeny("Safety Parry") end
		if character:GetAttribute("Knocked") == true or LP:GetAttribute("Knocked") == true
			or character:GetAttribute("IsHooked") == true or LP:GetAttribute("IsHooked") == true
			or character:GetAttribute("IsCarried") == true or LP:GetAttribute("IsCarried") == true
			or character:GetAttribute("IsDead") == true or LP:GetAttribute("IsDead") == true then
			return false
		end

		local client = EDGE_FindParryClient(true)
		if not client then
			EDGE_ParryEngine.ForceScan = true
			if tick() - (EDGE_ParryEngine.LastGcScan or 0) > 3 then
				task.defer(function() pcall(EDGE_FindParryClient) end)
			end
		end
		if client and client.isParryOnCooldown then
			local now = tick()
			local E0 = EDGE_ParryEngine

			if E0.LastCooldownSeen and now - E0.LastCooldownSeen > 1 then E0.CooldownStuckSince = nil end
			E0.LastCooldownSeen = now
			EDGE_ParryEngine.CooldownStuckSince = EDGE_ParryEngine.CooldownStuckSince or now
			if now - EDGE_ParryEngine.CooldownStuckSince > 2.5 then
				EDGE_ParryEngine.CooldownStuckSince = now
				EDGE_ParryEngine.ActiveClient = nil
				_G.EDGE_ActiveParryClient, _G.VD_ActiveParryClient = nil, nil
				EDGE_ParryEngine.ForceScan = true
				task.defer(function() pcall(EDGE_FindParryClient) end)
				pcall(function()
					if type(client._bindCharacter) == "function" and character then
						client:_bindCharacter(character)
					end
				end)
			end
			return EDGE_ParryDeny("parry cooldown")
		else
			EDGE_ParryEngine.CooldownStuckSince = nil
		end
		if tick() < (EDGE_ParryEngine.CDUntil or 0) then return EDGE_ParryDeny("cooldown (timer sendiri)") end
		if client and client.isParryResolving then return EDGE_ParryDeny("parry sedang resolving") end

		if client and type(client.CanUse) == "function" then
			local okUse, canUse = pcall(client.CanUse, client)
			if okUse and canUse == false then return EDGE_ParryDeny("dagger belum siap (CanUse=false)") end
		end

		if not client and typeof(parryTool) == "Instance" and parryTool:IsA("Tool") and parryTool.Enabled == false then
			return EDGE_ParryDeny("dagger cooldown (tool nonaktif)")
		end
		if tick() - (EDGE_ParryEngine.LastSuccess or 0) < (pointBlank and 0.03 or 0.1) then return false end

		EDGE_ParryEngine.LastAttempt = tick()

		local remoteMode = controlState[KEYS.trigger] == "Remote"
		if remoteMode then
			EDGE_InstallRemoteLearner()
			if EDGE_FireLearnedRemote() then
				EDGE_ParryEngine.LastSuccess = tick()
				EDGE_ParryEngine.RescanAfterParry()
				EDGE_ParryEngine.CDUntil = tick() + math.clamp(EDGE_ParryEngine.GetCD(client), 0.3, 2.0)
				return true
			end
		end

		if client then
			local ok, result = pcall(function()
				if client.character ~= character and type(client._bindCharacter) == "function" then
					pcall(function() client:_bindCharacter(character) end)
				end
				return client:Parry()
			end)
			if ok and result ~= false then
				EDGE_ParryEngine.LastSuccess = tick()
				EDGE_ParryEngine.RescanAfterParry()

				EDGE_ParryEngine.CDUntil = tick() + 0.3
				return true
			end

		end

		local fallbackOk, fallbackFired = pcall(EDGE_TryFallbackParry)
		if fallbackOk and fallbackFired then
			EDGE_ParryEngine.LastSuccess = tick()
			EDGE_ParryEngine.RescanAfterParry()
			EDGE_ParryEngine.CDUntil = tick() + math.clamp(EDGE_ParryEngine.GetCD(nil), 1.0, 2.0)
			return true
		end
		return false
	end

	local function EDGE_InRangeAndFacing(killerRoot, playerRoot, positionOverride, isLunge, isOptional)
		if not killerRoot or not playerRoot then return false end
		local distance = ((positionOverride or killerRoot.Position) - playerRoot.Position).Magnitude
		local range = math.clamp(tonumber(Parry.Range) or 14, 5, 35)
		if distance > range then return false end
		if not EDGE_ShouldPassFaceCheck(killerRoot, playerRoot) then return false end
		return true
	end

	local EDGE_KillerLabelWords = {
		"pallet", "break", "vault", "window", "generator", "destroy", "hook", "carry",
		"pickup", "interact", "repair", "sabotage", "idle", "stun",
	}
	local EDGE_KillerObjectWords = {
		"pallet", "break", "vault", "window", "generator", "kick", "destroy", "hook",
		"pickup", "interact", "repair", "sabotage",
	}
	local EDGE_KillerAttrWords = {
		"break", "destroy", "kick", "pallet", "generator", "repair", "vault", "window",
		"hook", "pickup", "interact", "sabotage", "stun",
	}

	local function EDGE_TrackLabel(animTrack)
		local label = ""
		pcall(function()
			label = string.lower(tostring(animTrack.Name or "") .. " "
				.. tostring(animTrack.Animation and animTrack.Animation.Name or ""))
		end)
		return label
	end

	local function EDGE_LabelIsNonAttack(label)
		for _, word in ipairs(EDGE_KillerLabelWords) do
			if label:find(word, 1, true) then return true end
		end
		return false
	end

	do
		local E = EDGE_ParryEngine
		E.Objects = {}
		for _, w in ipairs({ "climb", "hurdle", "smash", "mantle", "slide" }) do
			table.insert(EDGE_KillerObjectWords, w)
			table.insert(EDGE_KillerAttrWords, w)
		end
		local function matchName(inst)
			local n = string.lower(inst.Name)
			return n:find("pallet", 1, true) or n:find("vault", 1, true) or n:find("window", 1, true)
		end
		local objectSet = setmetatable({}, { __mode = "k" })
		local objectScanInitialized, objectScanBusy = false, false
		local function refreshObjectPositions()
			local positions = {}
			for index = #E.Objects, 1, -1 do
				local inst = E.Objects[index]
				if not inst or not inst.Parent then
					objectSet[inst] = nil
					table.remove(E.Objects, index)
				else
					local okp, position = pcall(function()
						return inst:IsA("Model") and inst:GetPivot().Position or inst.Position
					end)
					if okp and position then positions[#positions + 1] = position end
				end
			end
			E.ObjPos = positions
		end
		local function addObject(inst)
			if not inst or objectSet[inst] then return end
			if not (inst:IsA("Model") or inst:IsA("BasePart")) or not matchName(inst) then return end
			local parent = inst.Parent
			if parent and parent:IsA("Model") and matchName(parent) then return end
			objectSet[inst] = true
			E.Objects[#E.Objects + 1] = inst
			if not objectScanBusy then refreshObjectPositions() end
		end
		local function removeObject(inst)
			if not objectSet[inst] then return end
			objectSet[inst] = nil
			for index = #E.Objects, 1, -1 do
				if E.Objects[index] == inst then table.remove(E.Objects, index); break end
			end
			if not objectScanBusy then refreshObjectPositions() end
		end
		local objectAddedConnection = workspace.DescendantAdded:Connect(addObject)
		local objectRemovingConnection = workspace.DescendantRemoving:Connect(removeObject)
		E.ObjectConnections = {objectAddedConnection, objectRemovingConnection}
		local function scanOnce()
			if objectScanInitialized or objectScanBusy then return end
			objectScanBusy = true
			task.spawn(function()
				local count = 0
				pcall(function()
					for _, inst in ipairs(workspace:GetDescendants()) do
						addObject(inst)
						count += 1
						if count % 1800 == 0 then task.wait() end
					end
				end)
				refreshObjectPositions()
				objectScanInitialized = true
				objectScanBusy = false
			end)
		end
		task.spawn(function()
			while not unloading do
				if E.UseObjectGuard and Parry.Enabled then
					scanOnce()
					if objectScanInitialized then break end
				end
				task.wait(1)
			end
		end)
		local function flat(v) return Vector3.new(v.X, 0, v.Z) end

		E.NearCache = setmetatable({}, { __mode = "k" })
		function E.NearObjectAction(model, playerRoot, strict)
			local now = tick()
			local c = E.NearCache[model]
			if c and c.strict == (strict == true) and now - c.t < 0.1 then return c.v end
			local result = false
			local kr = model and model:FindFirstChild("HumanoidRootPart")
			local poss = E.ObjPos
			if kr and playerRoot and poss and #poss > 0 then
				local look = flat(kr.CFrame.LookVector)
				if look.Magnitude >= 0.05 then
					look = look.Unit
					local kp = kr.Position
					local toMe = flat(playerRoot.Position - kp)
					local meDist = toMe.Magnitude
					local meDot = meDist > 0.1 and look:Dot(toMe.Unit) or 1
					if strict or meDist > 5 then
						for i = 1, #poss do
							local pos = poss[i]
							local dx, dz = pos.X - kp.X, pos.Z - kp.Z
							local d2 = dx * dx + dz * dz
							if d2 <= 36 and d2 > 0.01 then
								local d = math.sqrt(d2)
								local objDot = (look.X * dx + look.Z * dz) / d
								if objDot > 0.75 and (meDot < 0.6 or (d <= 4 and meDist > d + 1.5)) then
									result = true
									break
								end
							end
						end
					end
				end
			end
			E.NearCache[model] = { t = now, v = result, strict = strict == true }
			return result
		end

		function E.ReadCD(client)
			local function scan(t)
				for k, v in pairs(t) do
					if type(k) == "string" and type(v) == "number" and v >= 0.2 and v <= 30 then
						local n = string.lower(k)
						if n:find("cool", 1, true) and not n:find("until", 1, true)
							and not n:find("last", 1, true) and not n:find("tick", 1, true)
							and not n:find("time", 1, true) then return v end
					end
				end
			end
			if type(client) == "table" then
				local ok, v = pcall(scan, client)
				if ok and v then return v end
				local mt = getmetatable(client)
				if type(mt) == "table" and type(mt.__index) == "table" then
					ok, v = pcall(scan, mt.__index)
					if ok and v then return v end
				end
			end
			local tool = EDGE_GetParryTool()
			if typeof(tool) == "Instance" then
				local ok, attrs = pcall(function() return tool:GetAttributes() end)
				if ok and type(attrs) == "table" then
					local v = scan(attrs)
					if v then return v end
				end
			end
			return nil
		end
		function E.GetCD(client)
			if E.LearnedCD then return E.LearnedCD end
			return E.ReadCD(client) or 0.8
		end
		function E.Observe()
			local c = EDGE_FindParryClient(true)
			if not c then return end
			local on = c.isParryOnCooldown and true or false
			if on and not E.ObsOn then
				E.ObsOn, E.ObsT0, E.FlagWorks = true, tick(), true
			elseif not on and E.ObsOn then
				E.ObsOn = false
				local d = tick() - (E.ObsT0 or tick())
				if d > 0.1 and d < 30 then E.LearnedCD = d * 0.9 end
			end
		end

		function E.ParryReady()
			if tick() < (E.CDUntil or 0) then return false end
			local client = EDGE_FindParryClient(true)
			if not client then return false end
			if client.isParryOnCooldown or client.isParryResolving then return false end
			return true
		end

		function E.Gate()
			local now = tick()
			if now < (E.CDUntil or 0) then return false end
			if now - (E.LastSuccess or 0) < 0.03 then return false end
			local client = EDGE_FindParryClient(true)
			if client and (client.isParryOnCooldown or client.isParryResolving) then
				return false
			end
			return true
		end
	end

	local function EDGE_KillerDoingObjectAction(model, currentTrack)
		local okAttrs, attrs = pcall(function() return model:GetAttributes() end)
		if okAttrs and type(attrs) == "table" then
			for name, value in pairs(attrs) do
				if value == true then
					local n = string.lower(tostring(name))
					if EDGE_IsActionFlagName(n) or n:find("^is") then
						for _, word in ipairs(EDGE_KillerAttrWords) do
							if n:find(word, 1, true) then return true end
						end
					end
				end
			end
		end
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
		if animator then
			local okTracks, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
			if okTracks and tracks then
				for _, playing in ipairs(tracks) do
					if playing ~= currentTrack then
						local priority
						pcall(function() priority = playing.Priority end)
						if priority == Enum.AnimationPriority.Action or priority == Enum.AnimationPriority.Action2
							or priority == Enum.AnimationPriority.Action3 or priority == Enum.AnimationPriority.Action4 then
							local label = EDGE_TrackLabel(playing)
							for _, word in ipairs(EDGE_KillerObjectWords) do
								if label:find(word, 1, true) then return true end
							end
						end
					end
				end
			end
		end
		return false
	end

	EDGE_ParryEngine.ObjCache = setmetatable({}, { __mode = "k" })
	function EDGE_ParryEngine.ObjectActionCached(model, track)
		local now = tick()
		local c = EDGE_ParryEngine.ObjCache[model]
		if c and now - c.t < 0.1 then return c.v end
		local v = EDGE_KillerDoingObjectAction(model, track) and true or false
		EDGE_ParryEngine.ObjCache[model] = { t = now, v = v }
		return v
	end

	local function EDGE_KillerStunned(model)
		if not model then return false end
		local function stunAttr(inst)
			if not inst then return false end
			local ok, attrs = pcall(function() return inst:GetAttributes() end)
			if not ok or type(attrs) ~= "table" then return false end
			for name, value in pairs(attrs) do
				local n = string.lower(tostring(name))
				if n:find("stun", 1, true) or n:find("dizzy", 1, true) or n:find("paralyz", 1, true) then
					if value == true or (type(value) == "number" and value > 0) then return true end
				end
			end
			return false
		end
		if stunAttr(model) then return true end
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if stunAttr(humanoid) or stunAttr(model:FindFirstChild("CheckInterractable")) then return true end
		local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
		if animator then
			local ok, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
			if ok and tracks then
				for _, playing in ipairs(tracks) do
					local label = EDGE_TrackLabel(playing)
					if label:find("stun", 1, true) or label:find("dizzy", 1, true) then return true end
				end
			end
		end
		return false
	end

	EDGE_ParryEngine.VelTrack = setmetatable({}, { __mode = "k" })
	function EDGE_ParryEngine.SampleVel(model, root)
		if not model or not root then return end
		local now = tick()
		local e = EDGE_ParryEngine.VelTrack[model]
		if e and now > e.t then
			local v = (root.Position - e.pos) / (now - e.t)
			e.vel = e.vel and (e.vel * 0.4 + v * 0.6) or v
			e.pos, e.t = root.Position, now
		elseif not e then
			EDGE_ParryEngine.VelTrack[model] = { pos = root.Position, t = now, vel = Vector3.zero }
		end
	end
	function EDGE_ParryEngine.BestVel(model, root)
		local assembly = root and root.AssemblyLinearVelocity or Vector3.zero
		local e = EDGE_ParryEngine.VelTrack[model]
		if e and e.vel and tick() - e.t < 0.3 and e.vel.Magnitude > assembly.Magnitude then return e.vel end
		return assembly
	end

	local function EDGE_ParryInRange(killerRoot, playerRoot, vel, isLunge, isOptional)

		if not killerRoot or not playerRoot then return false end
		if not Parry.Enabled then return false end
		return EDGE_InRangeAndFacing(killerRoot, playerRoot, nil, isLunge, isOptional)
	end

	function EDGE_ParryEngine.FakeHitBlockedV2() return false end

	local function EDGE_HandleAttackTrack(animTrack, model)
        if controlState[KEYS.enabled] ~= true or not Parry.Enabled or not animTrack or not model or not model.Parent then return end
		local animationId = EDGE_AnimationId(animTrack)
		if animationId == "" or EDGE_IgnoredParryAnimationIds[animationId] then return end
		if VD_NO_PARRY_ANIMS[animationId] then return end

		local modelName = string.lower(tostring(model.Name or ""))
		if modelName:find("veil", 1, true) then
			local trackName = ""
			pcall(function() trackName = string.lower(tostring(animTrack.Name or "")) end)
			local animationName = ""
			pcall(function() animationName = string.lower(tostring(animTrack.Animation and animTrack.Animation.Name or "")) end)
			local label = trackName .. " " .. animationName
			if label:find("spear", 1, true) or label:find("throw", 1, true)
				or label:find("charge", 1, true) then return end
		end

		local optionalAttack = VD_OPTIONAL_ATTACK_ANIMS[animationId]
		local skipFlag = optionalAttack ~= nil and VD_SkipParryOptions[animationId] == true
		local knownAttack = EDGE_KillerAttackIds[animationId] == true
			or (optionalAttack ~= nil and optionalAttack.Default == true)
		if not knownAttack then return end

		local function timeLimit(killerRootX)
			return 0.55
		end
		local okTime, timePosition = pcall(function() return animTrack.TimePosition or 0 end)
		if okTime and timePosition > timeLimit(model:FindFirstChild("HumanoidRootPart")) then return end

		do
			local playerRoot0 = getRoot()
			local killerRoot0 = model:FindFirstChild("HumanoidRootPart")
			if skipFlag and playerRoot0 and killerRoot0 and (killerRoot0.Position - playerRoot0.Position).Magnitude <= EDGE_SKIP_PARRY_RANGE then return end
			if playerRoot0 and killerRoot0 then
				local vel0 = EDGE_ParryEngine.BestVel(model, killerRoot0)
				local pass0 = EDGE_ParryInRange(killerRoot0, playerRoot0, vel0, EDGE_LungeAnimationIds[animationId] == true, optionalAttack ~= nil)
				if pass0 and not EDGE_ParryEngine.FakeHitBlockedV2(animTrack, killerRoot0, playerRoot0, vel0)
					and EDGE_TryParry("Instant " .. animationId, killerRoot0, true) then return end
			end
		end

		local parryGeneration = Parry.Generation
		task.spawn(function()
			local startTime = tick()
			local lastPos, lastT, vel
			do
				local r0 = model:FindFirstChild("HumanoidRootPart")
				local v0 = r0 and EDGE_ParryEngine.BestVel(model, r0)
				if v0 and v0.Magnitude > 0.5 then vel = v0 end
			end
			local firstPass = true
			repeat
                if unloading or controlState[KEYS.enabled] ~= true or not Parry.Enabled or parryGeneration ~= Parry.Generation or not animTrack.IsPlaying then break end
				local currentTime = 0
				pcall(function() currentTime = animTrack.TimePosition or 0 end)
				local playerRoot = getRoot()
				local killerRoot = model:FindFirstChild("HumanoidRootPart")
				if currentTime > timeLimit(killerRoot) then break end
				if killerRoot then
					local nowT = tick()
					local pos = killerRoot.Position
					if lastPos and nowT > lastT then
						local v = (pos - lastPos) / (nowT - lastT)
						vel = vel and (vel * 0.5 + v * 0.5) or v
					end
					lastPos, lastT = pos, nowT
				end
				if skipFlag and playerRoot and killerRoot and (killerRoot.Position - playerRoot.Position).Magnitude <= EDGE_SKIP_PARRY_RANGE then break end
				if playerRoot and killerRoot and (firstPass or EDGE_ParryEngine.Gate()) then
					local pass = EDGE_ParryInRange(killerRoot, playerRoot, vel, EDGE_LungeAnimationIds[animationId] == true, optionalAttack ~= nil)
					if pass and not EDGE_ParryEngine.FakeHitBlockedV2(animTrack, killerRoot, playerRoot, vel) then
						local wasFirst = firstPass
						firstPass = false
						if EDGE_TryParry("Animation " .. animationId, killerRoot, wasFirst) then return end
					end
				end
				RunService.PreSimulation:Wait()
			until tick() - startTime >= 0.55
		end)
	end

	local function EDGE_HookAnimator(animator, model)
		if not animator or EDGE_ParryEngine.SeenAnimators[animator] then return end
		EDGE_ParryEngine.SeenAnimators[animator] = true
		local ok, connection = pcall(function()
			return animator.AnimationPlayed:Connect(function(animTrack)
				pcall(EDGE_HandleAttackTrack, animTrack, model)
			end)
		end)
		if ok and connection then trackConnection(connection) end
		pcall(function()
			for _, playingTrack in ipairs(animator:GetPlayingAnimationTracks()) do
				task.spawn(EDGE_HandleAttackTrack, playingTrack, model)
			end
		end)
	end

	local function EDGE_HookKillerModel(model)
		if not model or EDGE_ParryEngine.SeenModels[model] then return end
		EDGE_ParryEngine.SeenModels[model] = true
		local function hookChild(child)
			if child:IsA("Humanoid") then
				local animator = child:FindFirstChildOfClass("Animator")
				if animator then EDGE_HookAnimator(animator, model) end
				trackConnection(child.ChildAdded:Connect(function(newChild)
					if newChild:IsA("Animator") then EDGE_HookAnimator(newChild, model) end
				end))
			end
		end
		for _, child in ipairs(model:GetChildren()) do pcall(hookChild, child) end
		trackConnection(model.ChildAdded:Connect(function(child) pcall(hookChild, child) end))
	end

	trackConnection(Players.PlayerAdded:Connect(function(player)
		if player == LP then return end
		trackConnection(player.CharacterAdded:Connect(function(character)
			task.defer(function()
				if character and EDGE_IsKillerModel(character) then EDGE_HookKillerModel(character) end
			end)
		end))
	end))
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LP then
			trackConnection(player.CharacterAdded:Connect(function(character)
				task.defer(function()
					if character and EDGE_IsKillerModel(character) then EDGE_HookKillerModel(character) end
				end)
			end))
		end
	end

	task.spawn(function()
		while not unloading do
			if Parry.Enabled then
				local tool = EDGE_GetParryTool()
				if LP.Character and not tool and not EDGE_ParryEngine.WarnedMissingTool then
					EDGE_ParryEngine.WarnedMissingTool = true
				elseif tool then
					EDGE_ParryEngine.WarnedMissingTool = false
					if not EDGE_ParryEngine.ActiveClient then pcall(EDGE_FindParryClient) end
				end
				local playerRoot = getRoot()
				for _, model in ipairs(EDGE_GetKillerModels()) do
					pcall(EDGE_HookKillerModel, model)
					local killerRoot = model:FindFirstChild("HumanoidRootPart")
					pcall(EDGE_ParryEngine.SampleVel, model, killerRoot)
					if playerRoot and killerRoot and (killerRoot.Position - playerRoot.Position).Magnitude <= 100 then
						if typeof(tool) == "Instance" and tool:IsA("Tool") and tool.Parent ~= LP.Character
							and tick() - (EDGE_ParryEngine.LastEquip or 0) > 0.3 then
							local holdingOther = false
							local ownChar = LP.Character
							if ownChar then
								for _, c in ipairs(ownChar:GetChildren()) do
									if c:IsA("Tool") and c ~= tool then holdingOther = true break end
								end
							end
							if not holdingOther then
								EDGE_ParryEngine.LastEquip = tick()
								local humanoid = getHumanoid()
								if humanoid then pcall(function() humanoid:EquipTool(tool) end) end
							end
						end
						local killerHumanoid = model:FindFirstChildOfClass("Humanoid")
						local animator = killerHumanoid and killerHumanoid:FindFirstChildOfClass("Animator")
						if animator then EDGE_HookAnimator(animator, model) end
					end
				end
				pcall(EDGE_ParryEngine.Observe)
				task.wait(0.02)
			else
				task.wait(0.35)
			end
		end
	end)

    local circlePart, ringAdorn
    local function destroyCircle()
        if ringAdorn then
            pcall(function() ringAdorn:Destroy() end)
            ringAdorn = nil
        end
        if circlePart then
            pcall(function() circlePart:Destroy() end)
            circlePart = nil
        end
    end
    local function updateCircle()
        if not Parry.CircleVisible or not Parry.Enabled then
            destroyCircle()
            return
        end
        local root = getRoot()
        if not root then
            destroyCircle()
            return
        end
        local parent = workspace.CurrentCamera or workspace
        if not circlePart or not circlePart.Parent then
            circlePart = Instance.new("Part")
            circlePart.Name = "EdgeHubRangeCircle"
            circlePart.Size = Vector3.new(0.2, 0.2, 0.2)
            circlePart.Anchored = true
            circlePart.CanCollide = false
            circlePart.CanQuery = false
            circlePart.CanTouch = false
            circlePart.CastShadow = false
            circlePart.Transparency = 1
            ringAdorn = nil
        end
        if circlePart.Parent ~= parent then circlePart.Parent = parent end
        if not ringAdorn or not ringAdorn.Parent then
            ringAdorn = Instance.new("CylinderHandleAdornment")
            ringAdorn.Name = "EdgeHubRangeRing"
            ringAdorn.Adornee = circlePart
            ringAdorn.Height = 0.08
            ringAdorn.CFrame = CFrame.Angles(math.rad(90), 0, 0)
            ringAdorn.AlwaysOnTop = false
            ringAdorn.ZIndex = 1
            ringAdorn.Transparency = 0.15
            ringAdorn.Parent = circlePart
        end
        local humanoid = getHumanoid()
        local drop = math.max(3, (humanoid and humanoid.HipHeight or 2) + root.Size.Y / 2)

        local radius = math.clamp(tonumber(Parry.Range) or 14, 5, 35)
        ringAdorn.Radius = radius
        ringAdorn.InnerRadius = math.max(0, radius - 0.08)
        ringAdorn.Color3 = Parry.RangeColor
        circlePart.CFrame = CFrame.new(root.Position - Vector3.new(0, drop - 0.05, 0))
    end
    trackConnection(RunService.RenderStepped:Connect(function()
        if unloading then return end
        pcall(updateCircle)
    end))

    local listeners = {}
    local function sync()
        local function get(key, default)
            local value = controlState[key]
            if value == nil then return default end
            return value
        end
        local nextEnabled = get(KEYS.enabled, false) == true
        if not nextEnabled then Parry.Generation += 1 end
        Parry.Enabled = nextEnabled
        if nextEnabled and get(KEYS.trigger, "Tap Button") == "Remote" then
            pcall(EDGE_InstallRemoteLearner)
        end
        local showFloating = get("Survivor|AUTO PARRY|Show Floating Shortcut", false) == true
        if autoParryFloatingButton and autoParryFloatingButton.Parent then
            autoParryFloatingButton.Visible = showFloating
            autoParryFloatingDot.BackgroundColor3 = nextEnabled and Color3.fromRGB(235, 237, 241) or C.Dim
            autoParryFloatingState.Text = nextEnabled and "ON" or "OFF"
            autoParryFloatingState.TextColor3 = nextEnabled and C.White or C.Dim
            autoParryFloatingOutline.Transparency = nextEnabled and 0.45 or 0.82
            autoParryFloatingButton.BackgroundTransparency = nextEnabled and 0.22 or 0.3
        end
        Parry.AggressiveMode = get(KEYS.legit, false) == true
        Parry.FaceSensitivity = math.clamp(tonumber(get(KEYS.face, 6)) or 6, 0, 10)
        Parry.CircleVisible = get(KEYS.show, false) == true
        Parry.Range = math.clamp(tonumber(get(KEYS.range, 14)) or 14, 5, 35)
        Parry.RangeColor = hexToColor(get(KEYS.color, "FFFFFF"))
        local skipSet = get(KEYS.skip, {})
        if type(skipSet) ~= "table" then skipSet = {} end
        for id, info in pairs(VD_OPTIONAL_ATTACK_ANIMS) do
            VD_SkipParryOptions[id] = skipSet[info.Name] == true
        end
        for _, listener in ipairs(listeners) do
            pcall(listener)
        end
    end

    local skipOptions = {}
    for _, info in pairs(VD_OPTIONAL_ATTACK_ANIMS) do
        table.insert(skipOptions, info.Name)
    end
    table.sort(skipOptions)

    local function destroy()
        Parry.Generation += 1
        Parry.Enabled = false
        Parry.CircleVisible = false
        destroyCircle()
        local objectConnections = EDGE_ParryEngine.ObjectConnections
        if type(objectConnections) == "table" then
            for _, connection in ipairs(objectConnections) do
                pcall(function() connection:Disconnect() end)
            end
            EDGE_ParryEngine.ObjectConnections = nil
        end
        local killerConnections = EDGE_ParryEngine.KillerCacheConnections
        if type(killerConnections) == "table" then
            for _, connection in ipairs(killerConnections) do pcall(function() connection:Disconnect() end) end
            table.clear(killerConnections)
        end
    end

    sync()
    return {
        Parry = Parry,
        Sync = sync,
        Destroy = destroy,
        SkipOptions = skipOptions,
        OnSync = function(listener) table.insert(listeners, listener) end,
        ParryEngine = EDGE_ParryEngine
    }
end)()

local PlayerESP = (function()
    local LocalPlayer = player
    local KEYS = {
        showPlayer = "Visual|PLAYER ESP|Show Survivors",
        playerColor = "Visual|PLAYER ESP|Survivor Color",
        showKiller = "Visual|PLAYER ESP|Show Killer",
        killerColor = "Visual|PLAYER ESP|Killer Color",
        showName = "Visual|PLAYER ESP|Show Name",
        showDist = "Visual|PLAYER ESP|Show Distance",
        showStatus = "Visual|PLAYER ESP|Show Status",
        showItem = "Visual|PLAYER ESP|Show Item",
        hookCount = "Visual|PLAYER ESP|Hook Counter",
        hlFill = "Visual|PLAYER ESP|Highlight",
        hlOutline = "Visual|PLAYER ESP|Outline",
    }
    local Defaults = {
        showPlayer = true, showKiller = true,
        showName = true, showDist = true, showStatus = true, showItem = false, hookCount = false,
        hlFill = true, hlOutline = true,
        playerColor = "39FF14", killerColor = "FF2828",
    }
    local Config = {}
    local Colors = {
        Player = Color3.fromRGB(57, 255, 20),
        Killer = Color3.fromRGB(255, 40, 40),
        Injured = Color3.fromRGB(255, 140, 0),
        Downed = Color3.fromRGB(255, 40, 40),
        Hooked = Color3.fromRGB(240, 240, 255),
        Carried = Color3.fromRGB(255, 220, 100),
    }
    local tracked = {}
    local hookCounts = setmetatable({}, {__mode = "k"})

    local function watchHooks(target, character)
        local record = {char = character, count = 0, last = character:GetAttribute("IsHooked") == true, at = 0}
        if record.last then record.count = 1 end
        hookCounts[target] = record
        trackConnection(character:GetAttributeChangedSignal("IsHooked"):Connect(function()
            local now = character:GetAttribute("IsHooked") == true
            if now and not record.last and os.clock() - record.at > 1 then
                record.at = os.clock()
                record.count += 1
            end
            record.last = now
        end))
    end

    local function hookCountOf(target)
        local character = target.Character
        if not character then return 0 end
        local value = character:GetAttribute("HookCount")
        if value == nil then value = target:GetAttribute("HookCount") end
        if type(value) == "number" then return math.max(0, math.floor(value)) end
        local record = hookCounts[target]
        if not record or record.char ~= character then
            watchHooks(target, character)
            record = hookCounts[target]
        end
        return record.count
    end

    local iconCache, itemIndex, indexAt = {}, nil, 0
    local ICON_PROPS = {"Texture", "TextureId", "Image", "ImageId", "Icon", "Thumbnail", "ThumbnailImage"}
    local function toThumb(id)
        if id == nil then return nil end
        id = tostring(id)
        if id == "" then return nil end
        if string.find(id, "rbxthumb://", 1, true) then return id end
        local n = id:match("%d+")
        if n then return string.format("rbxthumb://type=Asset&id=%s&w=420&h=420", n) end
        return nil
    end
    local function readIcon(inst)
        for _, prop in ipairs(ICON_PROPS) do
            local ok, v = pcall(function() return inst[prop] end)
            if ok and type(v) == "string" then
                local r = toThumb(v)
                if r then return r end
            end
            local av = inst:GetAttribute(prop)
            if type(av) == "string" or type(av) == "number" then
                local r = toThumb(av)
                if r then return r end
            end
        end
        for _, d in ipairs(inst:GetDescendants()) do
            if d:IsA("ImageLabel") or d:IsA("ImageButton") then
                local r = toThumb(d.Image)
                if r then return r end
            elseif d:IsA("Decal") or d:IsA("Texture") then
                local r = toThumb(d.Texture)
                if r then return r end
            end
        end
        return nil
    end
    local function findItemInstance(name)
        local storage = game:GetService("ReplicatedStorage")
        local items = storage:FindFirstChild("Items")
        local found = items and items:FindFirstChild(name)
        if found then return found end
        if not itemIndex or os.clock() - indexAt > 120 then
            itemIndex, indexAt = {}, os.clock()
            for _, d in ipairs(storage:GetDescendants()) do
                if d:IsA("Tool") or d:IsA("Folder") or d:IsA("Model") or d:IsA("Configuration") or d:IsA("StringValue") then
                    if not itemIndex[d.Name] then itemIndex[d.Name] = d end
                end
            end
        end
        return itemIndex[name]
    end
    local function itemIconFor(itemName, plr)
        local cached = iconCache[itemName]
        if cached then return cached end
        local missAt = iconCache["miss:" .. itemName]
        if missAt and os.clock() - missAt < 20 then return nil end
        local icon
        local found = findItemInstance(itemName)
        if found then icon = readIcon(found) end
        if not icon and plr then
            for _, holder in ipairs({plr.Character, plr:FindFirstChildOfClass("Backpack")}) do
                local tool = holder and holder:FindFirstChild(itemName)
                if tool then
                    icon = readIcon(tool)
                    if icon then break end
                end
            end
        end
        if icon then iconCache[itemName] = icon else iconCache["miss:" .. itemName] = os.clock() end
        return icon
    end

    local function roleOf(target)
        local team = target.Team
        if team and team.Name == "Killer" then return "Killer" end
        if team and team.Name == "Survivors" then return "Player" end
        if target:GetAttribute("Role") == "Killer" then return "Killer" end
        return "Player"
    end

    local function statusOf(character, baseColor)
        local hum = character:FindFirstChildOfClass("Humanoid")
        if character:GetAttribute("IsHooked") == true then return "HOOKED", Colors.Hooked end
        if character:GetAttribute("IsCarried") == true then return "CARRIED", Colors.Carried end
        if character:GetAttribute("Knocked") == true then return "DOWN", Colors.Downed end
        if hum and hum.Health > 0 and hum.Health < hum.MaxHealth - 0.01 then return "INJURED", Colors.Injured end
        return "- -", baseColor
    end

    local function clearPlayer(target)
        local entry = tracked[target]
        if not entry then return end
        if entry.gui then pcall(function() entry.gui:Destroy() end) end
        if entry.highlight then pcall(function() entry.highlight:Destroy() end) end
        tracked[target] = nil
    end
    local function clearAll()
        for target in pairs(tracked) do clearPlayer(target) end
    end

    local function updatePlayer(target)
        if target == LocalPlayer then return end
        local character = target.Character
        if not character then clearPlayer(target) return end
        local root = character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Head")
        if not root then return end
        local role = roleOf(target)
        if (role == "Killer" and not Config.showKiller) or (role ~= "Killer" and not Config.showPlayer) then
            clearPlayer(target)
            return
        end
        local baseColor = role == "Killer" and Colors.Killer or Colors.Player
        local status, color = statusOf(character, baseColor)
        local entry = tracked[target]
        if not entry or entry.character ~= character then
            clearPlayer(target)
            entry = {character = character}
            tracked[target] = entry
        end

        if Config.hlFill or Config.hlOutline then
            if not entry.highlight then
                entry.highlight = make("Highlight", {
                    Name = "EdgeHubPlayerESP",
                    Adornee = character,
                    DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                }, character)
            end
            entry.highlight.FillColor = color
            entry.highlight.OutlineColor = color
            entry.highlight.FillTransparency = Config.hlFill and 0.78 or 1
            entry.highlight.OutlineTransparency = Config.hlOutline and 0.08 or 1
        elseif entry.highlight then
            entry.highlight:Destroy()
            entry.highlight = nil
        end

        if Config.showName or Config.showDist or Config.showStatus or Config.showItem or Config.hookCount then
            if not entry.gui then
                entry.gui = make("BillboardGui", {
                    Name = "EdgeHubPlayerESP_Info",
                    Adornee = root,
                    AlwaysOnTop = true,
                    Size = UDim2.fromOffset(220, 72),
                    StudsOffset = Vector3.new(0, 3.2, 0),
                    MaxDistance = 3000
                }, character)
                entry.row = make("Frame", {
                    Size = UDim2.new(1, 0, 0, 20),
                    BackgroundTransparency = 1
                }, entry.gui)
                make("UIListLayout", {
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 4),
                    SortOrder = Enum.SortOrder.LayoutOrder
                }, entry.row)
                entry.icon = make("ImageLabel", {
                    LayoutOrder = 1,
                    Size = UDim2.fromOffset(18, 18),
                    BackgroundTransparency = 1,
                    ScaleType = Enum.ScaleType.Fit,
                    Visible = false
                }, entry.row)
                entry.nameLabel = make("TextLabel", {
                    LayoutOrder = 2,
                    AutomaticSize = Enum.AutomaticSize.X,
                    Size = UDim2.fromOffset(0, 20),
                    BackgroundTransparency = 1,
                    TextColor3 = color,
                    TextStrokeTransparency = 0.25,
                    TextStrokeColor3 = Color3.new(0, 0, 0),
                    Font = Enum.Font.GothamBold,
                    TextSize = 12
                }, entry.row)
                entry.label = make("TextLabel", {
                    Position = UDim2.fromOffset(0, 20),
                    Size = UDim2.new(1, 0, 1, -20),
                    BackgroundTransparency = 1,
                    TextColor3 = color,
                    TextStrokeTransparency = 0.25,
                    TextStrokeColor3 = Color3.new(0, 0, 0),
                    Font = Enum.Font.GothamBold,
                    TextSize = 12,
                    TextWrapped = true,
                    TextYAlignment = Enum.TextYAlignment.Top
                }, entry.gui)
            end
            local lines = {}
            entry.nameLabel.Text = Config.showName and (target.DisplayName ~= "" and target.DisplayName or target.Name) or ""
            entry.nameLabel.Visible = Config.showName
            entry.nameLabel.TextColor3 = color
            if Config.showDist then
                local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if myRoot then
                    table.insert(lines, string.format("%dm", math.floor((root.Position - myRoot.Position).Magnitude)))
                end
            end
            if Config.showStatus then table.insert(lines, status) end
            if Config.hookCount and role ~= "Killer" then
                table.insert(lines, "Hook " .. tostring(hookCountOf(target)))
            end
            local showIcon = false
            if Config.showItem then
                local equipped = target:GetAttribute("EquippedItem")
                if not equipped or equipped == "" then
                    local tool = character:FindFirstChildOfClass("Tool")
                    equipped = tool and tool.Name or nil
                end
                if equipped and equipped ~= "" then
                    local texture = itemIconFor(tostring(equipped), target)
                    if texture then
                        entry.icon.Image = texture
                        entry.icon.ImageColor3 = Color3.new(1, 1, 1)
                        showIcon = true
                    end
                end
            end
            entry.icon.Visible = showIcon
            entry.label.Text = table.concat(lines, "\n")
            entry.label.TextColor3 = color
            entry.row.Visible = Config.showName or showIcon
            entry.gui.Enabled = #lines > 0 or entry.row.Visible
        elseif entry.gui then
            entry.gui:Destroy()
            entry.gui, entry.label, entry.row, entry.icon, entry.nameLabel = nil, nil, nil, nil, nil
        end
    end

    local function sync()
        for name, key in pairs(KEYS) do
            local value = controlState[key]
            if value == nil then value = Defaults[name] end
            Config[name] = value
        end
        Colors.Player = hexToColor(Config.playerColor, Color3.fromRGB(57, 255, 20))
        Colors.Killer = hexToColor(Config.killerColor, Color3.fromRGB(255, 40, 40))
    end

    local function bind(target)
        trackConnection(target.CharacterAdded:Connect(function(character)
            pcall(watchHooks, target, character)
            task.wait(0.5)
            if target.Parent and not unloading then pcall(updatePlayer, target) end
        end))
    end
    for _, target in ipairs(Players:GetPlayers()) do
        bind(target)
        if target.Character then pcall(watchHooks, target, target.Character) end
    end
    trackConnection(Players.PlayerAdded:Connect(bind))
    trackConnection(Players.PlayerRemoving:Connect(clearPlayer))

    local elapsed = 0
    trackConnection(RunService.Heartbeat:Connect(function(dt)
        if unloading then return end
        elapsed += dt
        if elapsed < 0.2 then return end
        elapsed = 0
        for _, target in ipairs(Players:GetPlayers()) do
            pcall(updatePlayer, target)
        end
    end))

    sync()
    return {Sync = sync, Destroy = clearAll, Defaults = Defaults}
end)()


local LP = player
local function track(connection)
    return trackConnection(connection)
end

local WorldESP = (function()
	local CollectionService = game:GetService("CollectionService")
	local DEFAULT_CFG = {
		Generator = false, Pallet = false, Window = false,
		Hook = false, Gate = false, SCP = false,
		BearTrap = false, BearTrapDistance = false, BearTrapNoText = false,
		GeneratorName = false,
		HLFill = true, HLOutline = true,
		SCPOnlySlow = false,
		ScanInterval = 40,
		TickInterval = 1.8,
	}
	local DEFAULT_COLORS = {
		Generator = Color3.fromRGB(255, 255, 0),
		GeneratorDone = Color3.fromRGB(0, 255, 0),
		Pallet = Color3.fromRGB(255, 128, 0),
		Window = Color3.fromRGB(0, 200, 255),
		Hook = Color3.fromRGB(255, 105, 180),
		Gate = Color3.fromRGB(0, 255, 255),
		SCP = Color3.fromRGB(255, 0, 255),
		Pumpkin = Color3.fromRGB(255, 140, 0),
		BearTrap = Color3.fromRGB(255, 255, 255),
	}

	-- trap yang dibawa/dipegang killer (di dalam karakter pemain mana pun) bukan trap di map: jangan ditampilkan
	local function isCarriedTrap(d)
		local p = d.Parent
		while p and p ~= workspace do
			if p:IsA("Model") and (Players:GetPlayerFromCharacter(p) or p:FindFirstChildOfClass("Humanoid")) then return true end
			if p:IsA("Tool") or p:IsA("Accessory") then return true end
			p = p.Parent
		end
		return false
	end

	local function trapPart(obj)
		if not obj then return nil end
		if obj:IsA("BasePart") then return obj end
		if obj:IsA("Model") and obj.PrimaryPart then return obj.PrimaryPart end
		return obj:FindFirstChildWhichIsA("BasePart", true)
	end

	local function billboard(parent, name, opts)
		if not parent then return end
		local bb = parent:FindFirstChild(name)

		local parts = {}
		if opts.name and opts.name ~= "" then table.insert(parts, opts.name) end
		if opts.sub and opts.sub ~= "" then table.insert(parts, opts.sub) end
		local text = table.concat(parts, " \194\183 ")

		if not bb then
			bb = Instance.new("BillboardGui")
			bb.Name = name
			bb.AlwaysOnTop = true
			bb.Size = UDim2.new(0, 120, 0, 20)
			bb.StudsOffset = Vector3.new(0, opts.offsetY or 4.5, 0)
			local adornee = parent:IsA("BasePart") and parent
				or (parent:IsA("Model") and (parent.PrimaryPart or parent:FindFirstChildWhichIsA("BasePart", true)))
			if adornee then bb.Adornee = adornee end
			bb.MaxDistance = 3000
			bb.Parent = parent

			local lbl = Instance.new("TextLabel", bb)
			lbl.Name = "Text"
			lbl.Size = UDim2.new(1, 0, 1, 0)
			lbl.BackgroundTransparency = 1
			lbl.AutomaticSize = Enum.AutomaticSize.XY
			lbl.Font = Enum.Font.GothamBold
			lbl.TextSize = 12
			lbl.TextWrapped = false
			lbl.TextStrokeTransparency = 0
			lbl.TextStrokeColor3 = Color3.new(0, 0, 0)
		end

		local txt = bb:FindFirstChild("Text")
		if txt then
			txt.Text = text
			txt.TextColor3 = opts.color or Color3.new(1, 1, 1)
		end
	end

	local Class = {}
	Class.__index = Class

	function Class.new()
		local self = setmetatable({}, Class)
		self.Settings = table.clone(DEFAULT_CFG)
		self.Palette = table.clone(DEFAULT_COLORS)
		self.Cache = {
			Generators = {}, Pallets = {}, Windows = {},
			Hooks = {}, Gates = {}, SCPs = {}, Pumpkins = {}, BearTraps = {},
		}
		self._lastScan = 0
		self._tickThread = nil

		self.Traps = {}
		local function addTrap(d)
			if not d or not (d:IsA("Model") or d:IsA("BasePart")) or (not tostring(d.Name):lower():find("beartrap", 1, true) and not CollectionService:HasTag(d, "BearTrap")) then return end
			if isCarriedTrap(d) then return end
			local p = d.Parent
			while p and p ~= workspace do
				if self.Traps[p] then return end
				p = p.Parent
			end
			self.Traps[d] = true
		end
		pcall(function()
			for _, d in ipairs(CollectionService:GetTagged("BearTrap")) do pcall(addTrap, d) end
		end)
		track(CollectionService:GetInstanceAddedSignal("BearTrap"):Connect(function(d) pcall(addTrap, d) end))
		track(workspace.DescendantAdded:Connect(function(d)
			if (d:IsA("Model") or d:IsA("BasePart")) and d.Name:lower():find("beartrap", 1, true) then pcall(addTrap, d) end
		end))
		task.spawn(function()
			local ok, all = pcall(function() return workspace:GetDescendants() end)
			if not ok then return end
			for i, d in ipairs(all) do
				if i % 500 == 0 then task.wait() end
				if (d:IsA("Model") or d:IsA("BasePart")) and d.Name:lower():find("beartrap", 1, true) then pcall(addTrap, d) end
			end
		end)

		track(workspace.ChildAdded:Connect(function(ch)
			if ch.Name == "Map" then
				task.wait(1.5)
				self:_scan(true)
				self:Refresh()
			end
		end))
		track(LP.CharacterAdded:Connect(function()
			task.wait(1.5)
			self:_scan(true)
			self:Refresh()
		end))
		return self
	end

	function Class:_scan(force)
		if self._scanBusy then return end
		self._scanBusy = true
		pcall(self._scanInner, self, force)
		self._scanBusy = false
	end

	function Class:_scanInner(force)
		local now = tick()
		if not force and (now - self._lastScan) < self.Settings.ScanInterval then return end
		self._lastScan = now

		self:Clear()
		for k in pairs(self.Cache) do self.Cache[k] = {} end

		local map = workspace:FindFirstChild("Map") or workspace
		local desc = map:GetDescendants()
		local trapSet = {}
		local palletSet = {}

		for i, d in ipairs(desc) do
			if i % 200 == 0 then task.wait() end

			if (d:IsA("Model") or d:IsA("BasePart")) and (tostring(d.Name):lower():find("beartrap", 1, true) or CollectionService:HasTag(d, "BearTrap")) and not trapSet[d.Parent] and not isCarriedTrap(d) then
				trapSet[d] = true
				table.insert(self.Cache.BearTraps, d)
			end

			if (d.Name == "Pallet" or d.Name == "Palletwrong") and (d:IsA("Model") or d:IsA("BasePart"))
				and not palletSet[d.Parent] and not palletSet[d] then
				palletSet[d] = true
				table.insert(self.Cache.Pallets, d)
			end

			if d:IsA("Model") then
				local lower = string.lower(d.Name)
				if lower == "generator" then
					local part = d:FindFirstChildWhichIsA("BasePart")
					if part then table.insert(self.Cache.Generators, { model = d, part = part }) end
				elseif lower == "hook" and d:FindFirstChild("HookPoint") then
					table.insert(self.Cache.Hooks, d)
				elseif lower == "gate" and d:FindFirstChild("ExitLever") then
					table.insert(self.Cache.Gates, d)
				elseif lower == "window" then
					table.insert(self.Cache.Windows, d)
				elseif string.match(lower, "^scp") then
					table.insert(self.Cache.SCPs, d)
				elseif lower:find("pumpkin", 1, true) or (d.Parent and d.Parent.Name == "Pumpkins") then
					table.insert(self.Cache.Pumpkins, d)
				end
			elseif d:IsA("BasePart") and d.Name == "PrimaryPartPallet" then
				local par = d.Parent
				if par and not palletSet[par] and not palletSet[par.Parent] then
					palletSet[par] = true
					table.insert(self.Cache.Pallets, par)
				end
			elseif d:IsA("BasePart") and (string.lower(d.Name):find("pumpkin", 1, true) or (d.Parent and d.Parent.Name == "Pumpkins")) then
				table.insert(self.Cache.Pumpkins, d)
			end
		end

		local seenPallet = {}
		for _, pl in ipairs(self.Cache.Pallets) do seenPallet[pl] = true end
		local mapRoot = workspace:FindFirstChild("Map")
		local playerChars = {}
		for _, pl in ipairs(Players:GetPlayers()) do
			if pl.Character then playerChars[pl.Character] = true end
		end
		for _, top in ipairs(workspace:GetChildren()) do
			if top ~= mapRoot and not playerChars[top] and top.ClassName ~= "Terrain" and top ~= workspace.CurrentCamera then
				local nodes = top:GetDescendants()
				nodes[#nodes + 1] = top
				for i, dd in ipairs(nodes) do
					if i % 400 == 0 then task.wait() end
					if (dd.Name == "Pallet" or dd.Name == "Palletwrong") and (dd:IsA("Model") or dd:IsA("BasePart"))
						and not seenPallet[dd] and not seenPallet[dd.Parent] then
						seenPallet[dd] = true
						table.insert(self.Cache.Pallets, dd)
					end
				end
			end
		end
	end

	function Class:_clearOne(cat)
		local names
		if cat == "Generators" then names = { "GEH", "GE_Text" }
		elseif cat == "Pallets" then names = { "PalletEH" }
		elseif cat == "Windows" then names = { "WindowEH" }
		elseif cat == "Hooks" then names = { "HookEH" }
		elseif cat == "Gates" then names = { "GateEH" }
		elseif cat == "SCPs" then names = { "SCPEH" }
		elseif cat == "Pumpkins" then names = { "PumpkinEH", "Pumpkin_Text" }
		elseif cat == "BearTraps" then names = { "BearTrapEH" }
		end
		if not names then return end

		for _, obj in ipairs(self.Cache[cat] or {}) do
			local target = obj
			if cat == "Generators" then target = obj.model end
			if target and target.Parent then
				for _, n in ipairs(names) do
					local o = target:FindFirstChild(n)
					if o then o:Destroy() end
				end
				if cat == "BearTraps" then
					local p = trapPart(target)
					local t = p and p:FindFirstChild("BearTrap_Text")
					if t then t:Destroy() end
				end
			end
		end
	end

	function Class:Clear()
		for _, cat in ipairs({ "Generators", "Pallets", "Windows", "Hooks", "Gates", "SCPs", "Pumpkins", "BearTraps" }) do
			self:_clearOne(cat)
		end
	end

	function Class:_highlightAll(cat, setting, hlName, color, adornee)
		if not self.Settings[setting] then
			self:_clearOne(cat)
			return
		end
		local S = self.Settings
		for _, obj in ipairs(self.Cache[cat]) do
			if obj and obj.Parent then
				local hl = obj:FindFirstChild(hlName)
				if not hl then
					hl = Instance.new("Highlight")
					hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					hl.Name = hlName
					hl.Parent = obj
				end
				if adornee then hl.Adornee = obj end
				hl.FillColor = color
				hl.OutlineColor = color
				hl.FillTransparency = S.HLFill and 0.7 or 1
				hl.OutlineTransparency = (S.HLOutline or S.HLFill) and 0 or 1
			end
		end
	end

	function Class:_updateGenerators()
		if not self.Settings.Generator then
			self:_clearOne("Generators")
			return
		end
		local S, P = self.Settings, self.Palette

		for _, gen in ipairs(self.Cache.Generators) do
			local model = gen.model
			if model and model.Parent then
				local prog = math.floor(model:GetAttribute("RepairProgress") or 0)
				local done = prog >= 100
				local col = P.Generator

				if done then
					local oldHl = model:FindFirstChild("GEH")
					if oldHl then oldHl:Destroy() end
					local oldTxt = model:FindFirstChild("GE_Text")
					if oldTxt then oldTxt:Destroy() end
				else

				local hl = model:FindFirstChild("GEH")
				if not hl then
					hl = Instance.new("Highlight")
					hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					hl.Name = "GEH"
					hl.Parent = model
				end
				hl.FillColor = col
				hl.OutlineColor = col
				hl.FillTransparency = S.HLFill and 0.7 or 1
				hl.OutlineTransparency = (S.HLOutline or S.HLFill) and 0 or 1

				if S.GeneratorName then
					billboard(model, "GE_Text", {
						name = "GEN",
						sub = string.format("%d%%", prog),
						color = col, offsetY = 4.5,
					})
				else
					local e = model:FindFirstChild("GE_Text")
					if e then e:Destroy() end
				end
				end
			end
		end
	end

	function Class:_updateWindows()
		if not self.Settings.Window then
			self:_clearOne("Windows")
			return
		end
		local S, P = self.Settings, self.Palette

		for _, win in ipairs(self.Cache.Windows) do
			if win and win.Parent then
				local base = win:FindFirstChild("Bottom") or win:FindFirstChildWhichIsA("BasePart")
				if base then
					local ad = win:FindFirstChild("WindowEH")
					if not ad then
						ad = Instance.new("BoxHandleAdornment")
						ad.Name = "WindowEH"
						ad.Parent = win
						ad.AlwaysOnTop = true
						ad.ZIndex = 5
					end
					ad.Adornee = base
					ad.Size = base.Size
					ad.Color3 = P.Window
					ad.Transparency = S.HLFill and 0.7 or (S.HLOutline and 0.1 or 1)
				end
			end
		end
	end

	function Class:_updateSCPs()
		if not self.Settings.SCP then
			self:_clearOne("SCPs")
			return
		end
		local S, P = self.Settings, self.Palette

		for _, scp in ipairs(self.Cache.SCPs) do
			if scp and scp.Parent then
				local hum = scp:FindFirstChildOfClass("Humanoid")
				local body = scp:FindFirstChild("HumanoidRootPart") or scp:FindFirstChild("Torso") or scp.PrimaryPart
				local valid = hum and body and hum.Health > 0
				if valid and S.SCPOnlySlow then
					valid = math.floor(hum.WalkSpeed) == 9
				end

				if valid then
					local hl = scp:FindFirstChild("SCPEH")
					if not hl then
						hl = Instance.new("Highlight")
						hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
						hl.Name = "SCPEH"
						hl.Parent = scp
					end
					hl.FillColor = P.SCP
					hl.OutlineColor = P.SCP
					hl.FillTransparency = S.HLFill and 0.7 or 1
					hl.OutlineTransparency = (S.HLOutline or S.HLFill) and 0 or 1
				else
					local e = scp:FindFirstChild("SCPEH")
					if e then e:Destroy() end
				end
			end
		end
	end

	function Class:_updatePumpkins()
		self:_clearOne("Pumpkins")
	end

	function Class:_updateBearTraps()
		local S, P = self.Settings, self.Palette
		do
			local list = {}
			for obj in pairs(self.Traps or {}) do
				if obj.Parent then list[#list + 1] = obj else self.Traps[obj] = nil end
			end
			self.Cache.BearTraps = list
		end
		if not S.BearTrap then
			self:_clearOne("BearTraps")
			return
		end
		local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
		for _, obj in ipairs(self.Cache.BearTraps) do
			if obj and obj.Parent then
				local part = trapPart(obj)
				local hl = obj:FindFirstChild("BearTrapEH")
				if S.HLFill or S.HLOutline then
					if not hl then
						hl = Instance.new("Highlight")
						hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
						hl.Name = "BearTrapEH"
						hl.Parent = obj
					end
					hl.FillColor = P.BearTrap
					hl.OutlineColor = P.BearTrap
					hl.FillTransparency = S.HLFill and 0.7 or 1
					hl.OutlineTransparency = (S.HLOutline or S.HLFill) and 0 or 1
				elseif hl then
					hl:Destroy()
				end

				if part then
					local base = S.BearTrapNoText and "" or "Bear Trap"
					local text = base
					if S.BearTrapDistance then
						local d = hrp and math.floor((part.Position - hrp.Position).Magnitude) or 0
						text = (base == "") and string.format("[%dm]", d) or string.format("Bear Trap [%dm]", d)
					end
					if text == "" then
						local old = part:FindFirstChild("BearTrap_Text")
						if old then old:Destroy() end
					else
						billboard(part, "BearTrap_Text", { name = text, color = P.BearTrap, offsetY = 2.5 })
					end
				end
			end
		end
	end

	function Class:Refresh()
		if (tick() - self._lastScan) > self.Settings.ScanInterval then
			self:_scan()
		end

		local P = self.Palette
		self:_updateGenerators()
		self:_highlightAll("Pallets", "Pallet", "PalletEH", P.Pallet, true)
		self:_updateWindows()
		self:_highlightAll("Hooks", "Hook", "HookEH", P.Hook, false)
		self:_highlightAll("Gates", "Gate", "GateEH", P.Gate, true)
		self:_updateSCPs()
		self:_updatePumpkins()
		self:_updateBearTraps()
	end

	function Class:Start()
		self._running = true
		self._gen = (self._gen or 0) + 1
		local gen = self._gen
		task.spawn(function()
			pcall(function() self:_scan(true) end)
			while self._running and self._gen == gen and not unloading do
				pcall(function() self:Refresh() end)
				task.wait(math.max(tonumber(self.Settings.TickInterval) or 0.5, 0.1))
			end
		end)
	end

	function Class:Stop()
		self._running = false
		self._gen = (self._gen or 0) + 1
		pcall(function() self:Clear() end)
	end

	function Class:Rescan()
		self:_scan(true)
		self:Refresh()
	end

	function Class:SetColor(key, color)
		if self.Palette[key] ~= nil then
			self.Palette[key] = color
			self:Refresh()
		end
	end

	return Class.new()
end)()


local WorldESPDefaults = {
    Generator = false,
    GeneratorName = false,
    Pallet = false,
    Window = false,
    Hook = false,
    Gate = false,
    SCP = false,
    SCPOnlySlow = false,
    BearTrap = false,
    BearTrapDistance = false,
    BearTrapNoText = false,
    HLFill = true,
    HLOutline = true,
}
local function syncWorldESP()
    local prefix = "Visual|WORLD ESP|"
    local function get(label, fallback)
        local value = controlState[prefix .. label]
        if value == nil then return fallback end
        return value
    end

    local settings = WorldESP.Settings

    settings.Generator = get("Generator", WorldESPDefaults.Generator) == true
    settings.GeneratorName = get("Generator Info", WorldESPDefaults.GeneratorName) == true
    settings.Pallet = get("Pallet", WorldESPDefaults.Pallet) == true
    settings.Window = get("Window", WorldESPDefaults.Window) == true
    settings.Hook = get("Hook", WorldESPDefaults.Hook) == true
    settings.Gate = get("Gate", WorldESPDefaults.Gate) == true
    settings.SCP = get("SCP", WorldESPDefaults.SCP) == true
    settings.SCPOnlySlow = get("SCP Slow Only", WorldESPDefaults.SCPOnlySlow) == true
    settings.BearTrap = get("Bear Trap", WorldESPDefaults.BearTrap) == true
    settings.BearTrapDistance = get("Bear Trap Distance", WorldESPDefaults.BearTrapDistance) == true
    settings.BearTrapNoText = get("Hide Trap Text", WorldESPDefaults.BearTrapNoText) == true
    settings.HLFill = get("Highlight ESP", WorldESPDefaults.HLFill) == true
    settings.HLOutline = get("Outline ESP", WorldESPDefaults.HLOutline) == true

    WorldESP.Palette.Generator = hexToColor(get("Generator Color", "FFFF00"), Color3.fromRGB(255, 255, 0))
    WorldESP.Palette.Pallet = hexToColor(get("Pallet Color", "FF8000"), Color3.fromRGB(255, 128, 0))
    WorldESP.Palette.Window = hexToColor(get("Window Color", "00C8FF"), Color3.fromRGB(0, 200, 255))
    WorldESP.Palette.Hook = hexToColor(get("Hook Color", "FF69B4"), Color3.fromRGB(255, 105, 180))
    WorldESP.Palette.Gate = hexToColor(get("Gate Color", "00FFFF"), Color3.fromRGB(0, 255, 255))
    WorldESP.Palette.SCP = hexToColor(get("SCP Color", "FF00FF"), Color3.fromRGB(255, 0, 255))
    WorldESP.Palette.BearTrap = hexToColor(get("Bear Trap Color", "FFFFFF"), Color3.fromRGB(255, 255, 255))

    if WorldESP._running then WorldESP:Refresh() end
end

WorldESP.Sync = syncWorldESP
WorldESP.Defaults = WorldESPDefaults
WorldESP.Sync()
WorldESP:Start()


local SkillBot = (function()
    local LP = player
    local VIM = game:GetService("VirtualInputManager")
    local KEYS = {
        gen = "Survivor|AUTO SKILL CHECK|Auto Skill Check Generator",
        mode = "Survivor|AUTO SKILL CHECK|Generator Mode",
        trap = "Survivor|AUTO SKILL CHECK|Auto Skill Check Beartrap",
        trapMode = "Survivor|AUTO SKILL CHECK|Beartrap Mode",
    }
    local Cfg = {gen = false, mode = "Legit", trap = false, trapMode = "Legit"}
    local GUI_NAMES = {"SkillCheckPromptGui", "SkillCheckPromptGui-con"}
    local busy = false
    local genConn, trapConn
    local activeLine, activeRot
    local hookDone = false
    local genCache = {}
    local genCacheSet = setmetatable({}, {__mode = "k"})
    local genCacheInitialized, genCacheBusy = false, false
    local genCacheConnections = {}
    local method = 1
    local failCount = 0
    local promptAt, promptTarget

    local function installHook()
        if hookDone then return end
        hookDone = true
        pcall(function()
            if hookmetamethod then
                local orig
                orig = hookmetamethod(game, "__index", newcclosure(function(self, key)
                    if key == "Rotation" and activeLine and self == activeLine and activeRot
                        and not (checkcaller and checkcaller()) then
                        return activeRot
                    end
                    return orig(self, key)
                end))
            end
        end)
    end

    local function playerGui()
        return LP:FindFirstChildOfClass("PlayerGui")
    end

    local function activeCheck()
        local pg = playerGui()
        if not pg then return nil end
        for _, name in ipairs(GUI_NAMES) do
            local gui = pg:FindFirstChild(name)
            if gui and gui.Enabled ~= false then
                local check = gui:FindFirstChild("Check")
                if check and check.Visible then return check end
            end
        end
        return nil
    end

    local function actionButton()
        local pg = playerGui()
        local mob = pg and pg:FindFirstChild("Survivor-mob")
        local controls = mob and mob:FindFirstChild("Controls")
        if not controls then return nil end
        local action = controls:FindFirstChild("action")
        if action and action:IsA("GuiObject") then return action end
        return controls:FindFirstChild("check", true)
    end

    local function buttonCenter(button)
        local pos, size = button.AbsolutePosition, button.AbsoluteSize
        local ix, iy = 0, 0
        local screen = button:FindFirstAncestorWhichIsA("ScreenGui")
        if not (screen and screen.IgnoreGuiInset) then
            local inset = GuiService:GetGuiInset()
            ix, iy = inset.X, inset.Y
        end
        return pos.X + size.X * 0.5 + ix, pos.Y + size.Y * 0.5 + iy
    end

    local function press()
        local button = actionButton()
        local visible = button and button:IsA("GuiObject") and button.Visible
        if visible and type(firesignal) == "function" then
            local ok = pcall(function()
                firesignal(button.MouseButton1Down)
                task.wait(0.005)
                firesignal(button.MouseButton1Up)
            end)
            if ok then return true end
        end
        if visible then
            local ok = pcall(function()
                local x, y = buttonCenter(button)
                local id = 8822 + math.random(1, 9999)
                VIM:SendTouchEvent(id, 0, x, y)
                task.wait(0.005)
                VIM:SendTouchEvent(id, 2, x, y)
            end)
            if ok then return true end
        end
        pcall(function()
            VIM:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
            task.wait(0.005)
            VIM:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
        end)
        return true
    end

    local function inRange(lineRot, goalRot, minOff, maxOff)
        local minA = (goalRot + minOff) % 360
        local maxA = (goalRot + maxOff) % 360
        if maxA < minA then return minA <= lineRot or lineRot <= maxA end
        return minA <= lineRot and lineRot <= maxA
    end

    local function ping()
        local value = 0.06
        pcall(function()
            local p = LP:GetNetworkPing()
            if type(p) == "number" and p > 0 then value = p end
        end)
        return value
    end

    local function addGenerator(instance)
        if not instance or not instance:IsA("Model") or string.lower(instance.Name) ~= "generator"
            or instance:GetAttribute("RepairProgress") == nil or genCacheSet[instance] then return end
        genCacheSet[instance] = true
        genCache[#genCache + 1] = instance
    end

    local function removeGenerator(instance)
        if not genCacheSet[instance] then return end
        genCacheSet[instance] = nil
        for index = #genCache, 1, -1 do
            if genCache[index] == instance then table.remove(genCache, index); break end
        end
    end

    genCacheConnections[#genCacheConnections + 1] = workspace.DescendantAdded:Connect(addGenerator)
    genCacheConnections[#genCacheConnections + 1] = workspace.DescendantRemoving:Connect(removeGenerator)

    local function ensureGeneratorCache()
        if genCacheInitialized or genCacheBusy then return end
        genCacheBusy = true
        task.spawn(function()
            local count = 0
            pcall(function()
                for _, instance in ipairs(workspace:GetDescendants()) do
                    addGenerator(instance)
                    count += 1
                    if count % 2000 == 0 then task.wait() end
                end
            end)
            genCacheInitialized = true
            genCacheBusy = false
        end)
    end

    local function nearestProgress()
        local character = LP.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not root then return nil end
        ensureGeneratorCache()
        local best, bestDist
        for index = #genCache, 1, -1 do
            local generator = genCache[index]
            if not generator or not generator.Parent then
                if generator then removeGenerator(generator) else table.remove(genCache, index) end
            else
                local ok, pivot = pcall(function() return generator:GetPivot().Position end)
                if ok and pivot then
                    local distance = (pivot - root.Position).Magnitude
                    if distance <= 25 and (not bestDist or distance < bestDist) then
                        best, bestDist = generator, distance
                    end
                end
            end
        end
        return best and tonumber(best:GetAttribute("RepairProgress")) or nil
    end

    local function trapVisible(check)
        local perfect = check:FindFirstChild("TrapPerfect")
        local goal = check:FindFirstChild("TrapGoal")
        return (perfect and perfect.Visible) or (goal and goal.Visible) or false
    end

    local function genStep()
        if unloading or not Cfg.gen or busy then return end
        local check = activeCheck()
        if not check then return end
        local line = check:FindFirstChild("Line")
        if not line then return end
        local character = LP.Character
        if trapVisible(check) or (character and (character:GetAttribute("Trapped") == true or character:GetAttribute("EscapingTrap") == true)) then return end
        local goal = check:FindFirstChild("Goal")
        if not goal then return end
        local mode = Cfg.mode
        if mode == "Instant" then
            installHook()
            if promptAt == nil or promptTarget ~= goal then
                promptAt = os.clock()
                promptTarget = goal
            end
            if os.clock() - promptAt < math.clamp(0.12 + ping() * 0.6, 0.14, 0.28) then return end
            busy = true
            local targetRot = (goal.Rotation + 109) % 360
            activeLine, activeRot = line, targetRot
            line.Rotation = targetRot
            task.spawn(function()
                local lock = true
                local conn = RunService.RenderStepped:Connect(function()
                    if lock and line and line.Parent then line.Rotation = targetRot end
                end)
                pcall(function()
                    for _ = 1, 2 do
                        line.Rotation = targetRot
                        RunService.Heartbeat:Wait()
                    end
                    press()
                end)
                task.wait(0.1)
                lock = false
                conn:Disconnect()
                task.wait(0.15)
                if activeLine == line then activeLine, activeRot = nil, nil end
                promptAt, promptTarget = nil, nil
                task.wait(0.12)
                busy = false
            end)
            return
        end
        local lineRot, goalRot = line.Rotation % 360, goal.Rotation % 360
        local minOff, maxOff = 102, 116
        if mode == "Normal" then minOff, maxOff = 116, 140 end
        if not inRange(lineRot, goalRot, minOff, maxOff) then return end
        busy = true
        task.spawn(function()
            press()
            task.wait(0.05)
            busy = false
        end)
    end

    local trapBusy = false
    local function trapStep()
        if unloading or not Cfg.trap or trapBusy then return end
        local check = activeCheck()
        if not check then return end
        local goal
        for _, name in ipairs({"TrapPerfect", "TrapGoal"}) do
            local obj = check:FindFirstChild(name)
            if obj and obj.Visible then goal = obj break end
        end
        local line = check:FindFirstChild("Line")
        if not goal or not line then return end
        if Cfg.trapMode == "Instant" then
            line.Rotation = goal.Rotation + 109
            trapBusy = true
            task.spawn(function() press() task.wait(0.4) trapBusy = false end)
        else
            local lineRot, goalRot = line.Rotation % 360, goal.Rotation % 360
            if inRange(lineRot, goalRot, 102, 116) then
                trapBusy = true
                task.spawn(function() press() task.wait(0.4) trapBusy = false end)
            end
        end
    end

    local function stop(which)
        if which == "gen" and genConn then genConn:Disconnect() genConn = nil end
        if which == "trap" and trapConn then trapConn:Disconnect() trapConn = nil end
    end

    local function sync()
        local function get(key, default)
            local value = controlState[key]
            if value == nil then return default end
            return value
        end
        Cfg.gen = get(KEYS.gen, false) == true
        Cfg.mode = tostring(get(KEYS.mode, "Legit"))
        Cfg.trap = get(KEYS.trap, false) == true
        Cfg.trapMode = tostring(get(KEYS.trapMode, "Legit"))
        if Cfg.gen and not genConn then
            genConn = RunService.Heartbeat:Connect(function() pcall(genStep) end)
        elseif not Cfg.gen then
            stop("gen")
            busy = false
        end
        if Cfg.trap and not trapConn then
            trapConn = RunService.RenderStepped:Connect(function() pcall(trapStep) end)
        elseif not Cfg.trap then
            stop("trap")
            trapBusy = false
        end
        if Cfg.mode == "Instant" or Cfg.trapMode == "Instant" then installHook() end
    end

    local function destroy()
        Cfg.gen, Cfg.trap = false, false
        stop("gen")
        stop("trap")
        activeLine, activeRot = nil, nil
        for _, connection in ipairs(genCacheConnections) do pcall(function() connection:Disconnect() end) end
        table.clear(genCacheConnections)
    end

    sync()
    return {Sync = sync, Destroy = destroy, Keys = KEYS}
end)()

local SilentSpear = (function()
    local previousSpear = runtimeEnvironment.EdgeHubSilentSpear
    if type(previousSpear) == "table" then
        pcall(function()
            if type(previousSpear.Settings) == "table" then previousSpear.Settings.Enabled = false end
            previousSpear.Enabled = false
            if previousSpear.RenderConn then previousSpear.RenderConn:Disconnect() end
            if previousSpear.Gui then previousSpear.Gui:Destroy() end
        end)
    end
    local V = {}
    local S = {
        Enabled = false,
        AimPart = "Auto",
        ShowFov = false,
        SpearSpeed = 180,
        Drop = 0.5,
        FovAim = true,
        FOV = 240,
        Tracer = true,
        TargetCircle = true,
        HighlightTarget = true,
        Predict = true,
        MaxRange = 320
    }
    V.Settings = S
    V.Enabled = false
    V.TargetChar, V.TargetPart, V.AimPart = nil, nil, nil
    V.TargetTracker = {char = nil, samples = {}}
    V.TargetScanAt = 0
    V.CachedTarget = nil
    runtimeEnvironment.EdgeHubSilentSpear = V

    local function isKillerCharacter(char)
        if not char then return false end
        local plr = Players:GetPlayerFromCharacter(char)
        if plr and plr.Team then
            local teamName = string.lower(tostring(plr.Team.Name))
            if teamName:find("killer", 1, true) then return true end
        end
        local role = string.lower(tostring(char:GetAttribute("Role") or ""))
        local killersFolder = workspace:FindFirstChild("Killers")
        return role:find("killer", 1, true) ~= nil
            or char:GetAttribute("IsKiller") == true
            or (killersFolder ~= nil and char:IsDescendantOf(killersFolder))
    end

    local function isLocalKiller()
        local char = player.Character
        if not char then return false end
        local team = player.Team and string.lower(tostring(player.Team.Name)) or ""
        local role = string.lower(tostring(char:GetAttribute("Role") or ""))
        local morph = char:GetAttribute("MorphedKiller")
        local selectedValue = player:FindFirstChild("SelectedKiller")
        local selectedKiller = string.lower(tostring(player:GetAttribute("SelectedKiller")
            or player:GetAttribute("EquippedKiller") or (selectedValue and selectedValue.Value)
            or char:GetAttribute("SelectedKiller") or ""))
        local morphName = string.lower(tostring(morph or ""))
        local hasMorph = morphName ~= "" and morphName ~= "none" and not morphName:find("survivor", 1, true)
        if team:find("survivor", 1, true) and not selectedKiller:find("veil", 1, true) then
            return false
        end
        return team:find("killer", 1, true) ~= nil
            or role:find("killer", 1, true) ~= nil
            or char:GetAttribute("IsKiller") == true
            or hasMorph
            or selectedKiller:find("veil", 1, true) ~= nil
            or isKillerCharacter(char)
    end

    local function isSpearActive(char)
        if not char then return false end
        local morph = char:GetAttribute("MorphedKiller")
        local selectedValue = player:FindFirstChild("SelectedKiller")
        local selected = player:GetAttribute("SelectedKiller") or player:GetAttribute("EquippedKiller")
            or (selectedValue and selectedValue.Value) or char:GetAttribute("SelectedKiller") or morph
        selected = string.lower(tostring(selected or ""))
        if morph == "Veil" or char:GetAttribute("Veil") == true or selected:find("veil", 1, true) then return true end
        if char:GetAttribute("spearmode") == true or char:GetAttribute("VeilSpearEquipped") == true then return true end
        local spear = char:FindFirstChild("Spear")
        if spear then
            local inner = spear:FindFirstChild("Spear")
            if inner and inner:IsA("BasePart") then return inner.Transparency < 0.5 end
            return true
        end
        return false
    end

    local function getAimPart(char, distance)
        local mode = tostring(S.AimPart or "Auto")
        if mode == "Head" or (mode == "Auto" and (tonumber(distance) or 0) > 100) then
            local head = char:FindFirstChild("Head")
            if head and head:IsA("BasePart") then return head end
        elseif mode == "UpperTorso" or mode == "Torso" then
            local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
            if torso and torso:IsA("BasePart") then return torso end
        end
        local root = char:FindFirstChild("HumanoidRootPart")
        return root and root:IsA("BasePart") and root or nil
    end

    local BAL = {
        MinChargeTime = 0.3,
        FullChargeTime = 1,
        SpawnOffset = 3,
        YVelClamp = 14,
        VelMagCap = 32,
    }

    local tracker = V.TargetTracker
    local function trackTarget(char, hrp)
        local now = os.clock()
        if tracker.char ~= char then
            tracker.char, tracker.samples = char, {}
        end
        local samples = tracker.samples
        samples[#samples + 1] = {t = now, p = hrp.Position}
        while #samples > 2 and now - samples[1].t > 0.9 do
            table.remove(samples, 1)
        end
    end

    local function windowVelocity(samples, window)
        local last = samples[#samples]
        local first = samples[1]
        for i = #samples, 1, -1 do
            if last.t - samples[i].t >= window then
                first = samples[i]
                break
            end
        end
        local dt = last.t - first.t
        if dt < 0.03 then return nil end
        return (last.p - first.p) / dt
    end

    local function getCandidates()
        local list = {}
        local camera = workspace.CurrentCamera
        local myChar = player.Character
        local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
        if not camera or not myRoot then return list end

        local center = camera.ViewportSize / 2
        local maxRange = math.clamp(tonumber(S.MaxRange) or 320, 50, 320)
        local fov = math.clamp(tonumber(S.FOV) or 240, 40, 600)

        for _, targetPlayer in ipairs(Players:GetPlayers()) do
            if targetPlayer ~= player and targetPlayer.Character and targetPlayer.Character ~= myChar then
                local char = targetPlayer.Character
                if not isKillerCharacter(char) then
                    local hum = char:FindFirstChildOfClass("Humanoid")
                    local root = char:FindFirstChild("HumanoidRootPart")
                    if hum and hum.Health > 0 and root
                        and not char:GetAttribute("Immobile")
                        and not char:GetAttribute("IsHooked")
                        and not char:GetAttribute("Knocked") then
                        local distance = (root.Position - myRoot.Position).Magnitude
                        if distance <= maxRange then
                            local screen, visible = camera:WorldToViewportPoint(root.Position)
                            if visible and screen.Z > 0 then
                                local px = (Vector2.new(screen.X, screen.Y) - center).Magnitude
                                if not S.FovAim or px <= fov then
                                    local aimPart = getAimPart(char, distance)
                                    if aimPart and aimPart:IsA("BasePart") then
                                        table.insert(list, {
                                            player = targetPlayer,
                                            char = char,
                                            hum = hum,
                                            root = root,
                                            part = aimPart,
                                            px = px,
                                            distance = distance,
                                            health = hum.Health,
                                        })
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        return list
    end

    local function pickTarget(list)
        if #list == 0 then return nil end
        table.sort(list, function(a, b) return a.px < b.px end)
        local current = V.TargetChar
        if current then
            for _, candidate in ipairs(list) do
                if candidate.char == current then
                    if candidate.px <= list[1].px + 18 then
                        return candidate
                    end
                    break
                end
            end
        end
        return list[1]
    end

    local INTERACT_ATTR = {
        "repair", "generator", "heal", "unhook", "rescu", "gate", "interact",
        "opening", "working", "search", "chest", "sabotage", "cleanse",
        "totem", "pickup"
    }
    local INTERACT_ANIM = {
        "repair", "generator", "heal", "unhook", "rescue", "gate", "search",
        "chest", "sabotage", "cleanse", "totem", "pickup"
    }

    local function isInteracting(char)
        local okAttributes, attributes = pcall(function()
            return char:GetAttributes()
        end)
        if okAttributes and type(attributes) == "table" then
            for name, value in pairs(attributes) do
                if value == true then
                    local attributeName = string.lower(tostring(name))
                    if not (attributeName:find("^can") or attributeName:find("^has") or attributeName:find("^allow")) then
                        for _, key in ipairs(INTERACT_ATTR) do
                            if attributeName:find(key, 1, true) then return true end
                        end
                    end
                end
            end
        end

        local hum = char:FindFirstChildOfClass("Humanoid")
        local animator = hum and hum:FindFirstChildOfClass("Animator")
        if animator then
            local okTracks, tracks = pcall(function()
                return animator:GetPlayingAnimationTracks()
            end)
            if okTracks and tracks then
                for _, track in ipairs(tracks) do
                    local label = ""
                    pcall(function()
                        label = string.lower(tostring(track.Name) .. " " .. tostring(track.Animation and track.Animation.Name or ""))
                    end)
                    if label ~= "" then
                        for _, key in ipairs(INTERACT_ANIM) do
                            if label:find(key, 1, true) then return true end
                        end
                    end
                end
            end
        end
        return false
    end

    local function stationaryByHistory(char)
        local samples = tracker.samples
        if tracker.char ~= char or #samples < 6 then return false end
        local last = samples[#samples]
        local first
        for i = #samples, 1, -1 do
            if last.t - samples[i].t >= 0.5 then
                first = samples[i]
                break
            end
        end
        if not first then return false end
        local delta = last.p - first.p
        return Vector3.new(delta.X, 0, delta.Z).Magnitude < 0.9
    end

    local function estimateVelocity(char, hrp)
        if isInteracting(char) or stationaryByHistory(char) then
            return Vector3.zero
        end

        local hum = char:FindFirstChildOfClass("Humanoid")
        local live = hrp.AssemblyLinearVelocity or Vector3.zero
        local liveY = math.clamp(live.Y, -BAL.YVelClamp, BAL.YVelClamp)
        local liveFlat = Vector3.new(live.X, 0, live.Z)

        if not hum then
            if liveFlat.Magnitude < 2.5 then return Vector3.new(0, liveY, 0) end
            if liveFlat.Magnitude > BAL.VelMagCap then
                liveFlat = liveFlat.Unit * BAL.VelMagCap
            end
            return Vector3.new(liveFlat.X, liveY, liveFlat.Z)
        end

        local move = hum.MoveDirection
        local moveFlat = Vector3.new(move.X, 0, move.Z)
        local desired
        local fitVelocity
        local samples = tracker.samples
        if tracker.char == char and #samples >= 5 and State.Motion and type(State.Motion.Regress) == "function" then
            fitVelocity = State.Motion.Regress(samples, samples[#samples].t, 0.18, 0.08)
        end
        local fitFlat = fitVelocity and Vector3.new(fitVelocity.X, 0, fitVelocity.Z) or nil

        if moveFlat.Magnitude >= 0.05 then
            local walkSpeed = math.max(0, tonumber(hum.WalkSpeed) or 16)
            local speedNow = walkSpeed
            if fitFlat then
                local along = fitFlat:Dot(moveFlat.Unit)
                if along > 1.5 then
                    speedNow = math.clamp(along * 1.1, walkSpeed * 0.5, walkSpeed)
                elseif along < -1 then
                    speedNow = walkSpeed * 0.8
                elseif fitFlat.Magnitude < 1.5 then
                    speedNow = walkSpeed * 0.5
                end
            end
            desired = moveFlat.Unit * speedNow
        else
            if fitFlat and fitFlat.Magnitude < 2.5 then return Vector3.new(0, liveY, 0) end
            if liveFlat.Magnitude < 2.5 then return Vector3.new(0, liveY, 0) end

            local history = #samples >= 4 and windowVelocity(samples, 0.14) or nil
            local historyFlat = history and Vector3.new(history.X, 0, history.Z) or nil
            if historyFlat and historyFlat.Magnitude < 2.5 then return Vector3.new(0, liveY, 0) end
            if historyFlat and historyFlat.Magnitude > 1
                and historyFlat.Unit:Dot(liveFlat.Unit) < 0.45 then
                return Vector3.new(0, liveY, 0)
            end
            desired = historyFlat and historyFlat.Magnitude > 1 and historyFlat or liveFlat
        end

        if desired.Magnitude > BAL.VelMagCap then
            desired = desired.Unit * BAL.VelMagCap
        end
        return Vector3.new(desired.X, liveY, desired.Z)
    end

    local function getPingHalf()
        local ok, ping = pcall(function() return player:GetNetworkPing() end)
        if ok and type(ping) == "number" and ping > 0 then
            return math.clamp(ping * 0.5, 0, 0.25)
        end
        return 0.035
    end

    local function solveThrow(targetChar, origin, chargeTime)
        local hrp = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
        if not hrp then return nil end

        local distance = (hrp.Position - origin).Magnitude
        local farFactor = math.clamp((distance - 45) / 35, 0, 1)
        local baseSpeed = math.clamp(tonumber(S.SpearSpeed) or 180, 60, 350)
        local speed = baseSpeed + (math.min(150, baseSpeed) - baseSpeed) * farFactor
        local launchSpeed = math.clamp((chargeTime or BAL.FullChargeTime) * speed, 1, speed)
        local gravityVector = Vector3.new(0, -math.max(0, tonumber(workspace.Gravity) or 196.2) * math.clamp(tonumber(S.Drop) or 0.5, 0, 1), 0)
        local gravityMagnitude = math.abs(gravityVector.Y)
        local farLead = math.clamp((distance - 40) / 120, 0, 1)
        local latency = getPingHalf() + 0.03 + 0.06 * math.clamp((distance - 40) / 160, 0, 1)

        local aimPoint = hrp.Position + Vector3.new(0, 0.2, 0)
        local mode = tostring(S.AimPart or "Auto")
        if mode == "Head" then
            local head = targetChar:FindFirstChild("Head")
            if head and head:IsA("BasePart") then aimPoint = head.Position end
        elseif mode == "UpperTorso" then
            local torso = targetChar:FindFirstChild("UpperTorso") or targetChar:FindFirstChild("Torso")
            if torso and torso:IsA("BasePart") then aimPoint = torso.Position end
        elseif mode ~= "HumanoidRootPart" and distance > 100 then
            local head = targetChar:FindFirstChild("Head")
            if head and head:IsA("BasePart") then aimPoint = head.Position end
        end

        local velocity = estimateVelocity(targetChar, hrp)
        if not S.Predict then velocity = Vector3.zero end
        velocity = Vector3.new(velocity.X, math.clamp(velocity.Y, -BAL.YVelClamp, BAL.YVelClamp), velocity.Z)

        local maxLead = math.clamp(distance * (0.6 - 0.25 * farLead), 3, 45 - 17 * farLead)
        local function leadOffset(timeValue)
            local offset = velocity * ((timeValue + latency) * (1.4 - 0.55 * farLead))
            if offset.Magnitude > maxLead then offset = offset.Unit * maxLead end
            return offset
        end

        local relative = aimPoint + leadOffset(0.3) - origin
        local flightTime = math.max(0.04, relative.Magnitude / launchSpeed)
        local ballisticOK = true

        for _ = 1, 5 do
            local toTarget = aimPoint + leadOffset(flightTime) - origin
            local horizontal = Vector3.new(toTarget.X, 0, toTarget.Z).Magnitude
            local vertical = toTarget.Y
            local a = 0.25 * gravityMagnitude * gravityMagnitude
            local b = vertical * gravityMagnitude - launchSpeed * launchSpeed
            local c = horizontal * horizontal + vertical * vertical
            local discriminant = b * b - 4 * a * c

            if gravityMagnitude < 0.001 then
                flightTime = math.max(0.04, toTarget.Magnitude / launchSpeed)
            elseif discriminant >= 0 then
                local result = (-b - math.sqrt(discriminant)) / (2 * a)
                if result > 0 then
                    flightTime = math.sqrt(result)
                else
                    flightTime = math.max(0.04, toTarget.Magnitude / launchSpeed)
                end
            else
                ballisticOK = false
                flightTime = math.max(0.04, toTarget.Magnitude / launchSpeed)
                break
            end
        end

        local finalAim = aimPoint + leadOffset(flightTime)
        local finalRelative = finalAim - origin

        if not ballisticOK and gravityMagnitude > 0.001 then
            local flat = Vector3.new(finalRelative.X, 0, finalRelative.Z)
            local flatDirection = flat.Magnitude > 0.001 and flat.Unit or Vector3.new(0, 0, -1)
            local numerator = launchSpeed * launchSpeed - 2 * gravityMagnitude * finalRelative.Y
            local angle = numerator > 0 and math.atan(launchSpeed / math.sqrt(numerator)) or math.rad(45)
            local direction = (flatDirection * math.cos(angle) + Vector3.new(0, math.sin(angle), 0)).Unit
            return direction, direction * launchSpeed, launchSpeed, finalAim
        end

        local directionVector = (finalRelative - 0.5 * gravityVector * flightTime * flightTime) / flightTime
        if directionVector.Magnitude < 0.001 then return nil end
        return directionVector.Unit, directionVector, launchSpeed, finalAim
    end

    local endAttackCache, endAttackAnims, endAttackSearched = nil, nil, false
    local viewDelayFn = nil

    local function ensureChargeFunction()
        local character = player.Character
        local animations = character and character:FindFirstChild("Animations")
        if not animations then return end
        if endAttackAnims ~= animations then
            endAttackAnims, endAttackCache, endAttackSearched = animations, nil, false
        end
        if endAttackCache or endAttackSearched then return end
        endAttackSearched = true
        if type(getupvalues) ~= "function" or type(getfenv) ~= "function" then return end
        local function matches(fn)
            local environment
            pcall(function() environment = getfenv(fn) end)
            return environment ~= nil and environment.script == animations
        end
        if type(filtergc) == "function" then
            local okFilter, result = pcall(filtergc, "function", {Name = "endAttack"}, false)
            if okFilter and type(result) == "table" then
                for _, fn in ipairs(result) do
                    if type(fn) == "function" and matches(fn) then
                        endAttackCache = fn
                        return
                    end
                end
            end
            return
        end
        if type(getgc) ~= "function" or not (debug and type(debug.info) == "function") then return end
        local okGc, list = pcall(getgc)
        if not okGc or type(list) ~= "table" then return end
        for index = 1, #list do
            local fn = list[index]
            if type(fn) == "function" then
                local okInfo, functionName = pcall(debug.info, fn, "n")
                if okInfo and functionName == "endAttack" and matches(fn) then
                    endAttackCache = fn
                    return
                end
            end
            if index % 4000 == 0 then
                task.wait()
                if unloading or not S.Enabled then return end
            end
        end
    end

    local function getThrowState()
        if not endAttackCache or type(getupvalues) ~= "function" then return false, 0 end
        local ok, upvalues = pcall(getupvalues, endAttackCache)
        if not ok or type(upvalues) ~= "table" then return false, 0 end
        local thrown = upvalues[2] == true
        local startTime = tonumber(upvalues[9]) or 0
        if thrown and startTime > 0 then
            local serverNow = workspace:GetServerTimeNow()
            return true, math.max(BAL.MinChargeTime, serverNow - startTime)
        end
        return thrown, 0
    end

    local function getChargeTime()
        local thrown, charge = getThrowState()
        if thrown and charge > 0 then return charge end
        return BAL.FullChargeTime
    end

    task.spawn(function()
        for _ = 1, 40 do
            if unloading or viewDelayFn then return end
            pcall(function()
                local modules = game:GetService("ReplicatedStorage"):FindFirstChild("Modules")
                local world = modules and modules:FindFirstChild("World")
                local visuals = world and world:FindFirstChild("ProjectileVisualsClient")
                if visuals and visuals:IsA("ModuleScript") then
                    local module = require(visuals)
                    if module and type(module.viewDelay) == "function" then viewDelayFn = module.viewDelay end
                end
            end)
            if viewDelayFn then return end
            task.wait(0.25)
        end
    end)

    task.spawn(function()
        while not unloading do
            if S.Enabled and isLocalKiller() then pcall(ensureChargeFunction) end
            task.wait(0.5)
        end
    end)

    local guiParent = parentGui
    local overlay = Instance.new("ScreenGui")
    overlay.Name = "EdgeHubSilentSpearOverlay"
    overlay.ResetOnSpawn = false
    overlay.IgnoreGuiInset = true
    overlay.DisplayOrder = 10000
    overlay.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    overlay.Parent = guiParent
    V.Gui = overlay

    local tracer = Instance.new("Frame")
    tracer.Name = "TargetTracer"
    tracer.AnchorPoint = Vector2.new(0.5, 0.5)
    tracer.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    tracer.BackgroundTransparency = 0.12
    tracer.BorderSizePixel = 0
    tracer.Size = UDim2.fromOffset(0, 1.5)
    tracer.Visible = false
    tracer.ZIndex = 5
    tracer.Parent = overlay

    local fovCircle = Instance.new("Frame")
    fovCircle.Name = "FovCircle"
    fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
    fovCircle.BackgroundTransparency = 1
    fovCircle.BorderSizePixel = 0
    fovCircle.Visible = false
    fovCircle.ZIndex = 4
    fovCircle.Parent = overlay
    Instance.new("UICorner", fovCircle).CornerRadius = UDim.new(1, 0)
    local fovStroke = Instance.new("UIStroke", fovCircle)
    fovStroke.Color = Color3.fromRGB(255, 255, 255)
    fovStroke.Thickness = 1.5
    fovStroke.Transparency = 0.32

    local targetDot = Instance.new("Frame")
    targetDot.Name = "TargetDot"
    targetDot.AnchorPoint = Vector2.new(0.5, 0.5)
    targetDot.Size = UDim2.fromOffset(4, 4)
    targetDot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    targetDot.BorderSizePixel = 0
    targetDot.Visible = false
    targetDot.ZIndex = 7
    targetDot.Parent = overlay
    Instance.new("UICorner", targetDot).CornerRadius = UDim.new(1, 0)
    local dotStroke = Instance.new("UIStroke", targetDot)
    dotStroke.Color = Color3.fromRGB(255, 255, 255)
    dotStroke.Thickness = 0.75

    local targetHighlight = Instance.new("Highlight")
    targetHighlight.Name = "EdgeHubSpearTargetHighlight"
    targetHighlight.FillColor = Color3.fromRGB(190, 50, 65)
    targetHighlight.OutlineColor = Color3.fromRGB(255, 65, 75)
    targetHighlight.FillTransparency = 0.6
    targetHighlight.OutlineTransparency = 0.05
    targetHighlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    targetHighlight.Enabled = false

    local function hideVisuals()
        tracer.Visible = false
        targetDot.Visible = false
        targetHighlight.Enabled = false
        targetHighlight.Adornee = nil
        targetHighlight.Parent = nil
        V.TargetChar, V.TargetPart, V.AimPart = nil, nil, nil
    end

    V.RenderConn = RunService.RenderStepped:Connect(function()
        local camera = workspace.CurrentCamera
        local currentCharacter = player.Character
        if currentCharacter and currentCharacter:GetAttribute("spearmode") == true then
            V.LastSpearMode = os.clock()
        end

        local localKiller = not unloading and isLocalKiller()
        -- Respect the user's Silent Aim toggle; spear state is checked by the throw hook.
        local aimEnabled = S.Enabled == true and localKiller
        V.Enabled = aimEnabled
        V.VisualEnabled = aimEnabled

        if not camera then
            fovCircle.Visible = false
            hideVisuals()
            return
        end

        local viewport = camera.ViewportSize
        local center = Vector2.new(viewport.X / 2, viewport.Y / 2)
        fovCircle.Position = UDim2.fromOffset(center.X, center.Y)
        local radius = math.clamp(tonumber(S.FOV) or 240, 40, 600)
        fovCircle.Size = UDim2.fromOffset(radius * 2, radius * 2)
        fovCircle.Visible = aimEnabled and S.ShowFov == true

        if not aimEnabled then
            V.CachedTarget = nil
            hideVisuals()
            tracker.char, tracker.samples = nil, {}
            return
        end

        local now = os.clock()
        if now - (V.TargetScanAt or 0) >= 0.075 then
            V.TargetScanAt = now
            V.CachedTarget = pickTarget(getCandidates())
        end

        local target = V.CachedTarget
        if not target or not target.char or not target.char.Parent
            or not target.root or not target.root.Parent
            or not target.hum or target.hum.Health <= 0 then
            hideVisuals()
            tracker.char, tracker.samples = nil, {}
            return
        end

        V.TargetChar = target.char
        V.TargetPart = target.root
        V.AimPart = target.part
        trackTarget(target.char, target.root)

        if S.HighlightTarget then
            if targetHighlight.Adornee ~= target.char or targetHighlight.Parent ~= target.char then
                targetHighlight.Parent = target.char
                targetHighlight.Adornee = target.char
            end
            targetHighlight.Enabled = true
        else
            targetHighlight.Enabled = false
            targetHighlight.Adornee = nil
            targetHighlight.Parent = nil
        end

        local screen, visible = camera:WorldToViewportPoint(target.root.Position)
        if visible and screen.Z > 0 then
            local targetScreen = Vector2.new(screen.X, screen.Y)
            if S.Tracer then
                local delta = targetScreen - center
                tracer.Size = UDim2.fromOffset(delta.Magnitude, 1.5)
                tracer.Position = UDim2.fromOffset((center.X + targetScreen.X) / 2, (center.Y + targetScreen.Y) / 2)
                tracer.Rotation = math.deg(math.atan2(delta.Y, delta.X))
                tracer.Visible = true
            else
                tracer.Visible = false
            end
            targetDot.Position = UDim2.fromOffset(screen.X, screen.Y)
            targetDot.Visible = S.TargetCircle == true
        else
            tracer.Visible = false
            targetDot.Visible = false
        end
    end)

    local function passthrough(old, self, method, ...)
        if type(setnamecallmethod) == "function" and method ~= "" then
            pcall(setnamecallmethod, method)
        end
        return old(self, ...)
    end

    local function silentSpearNamecallHandler(old, self, ...)
        local okMethod, method = pcall(getnamecallmethod)
        if not okMethod or type(method) ~= "string" then method = "" end
        if not S.Enabled or (method ~= "FireServer" and method ~= "fireServer") then
            return passthrough(old, self, method, ...)
        end

        local remoteName = ""
        if typeof(self) == "Instance" then
            pcall(function() remoteName = string.lower(tostring(self.Name)) end)
        end
        if remoteName ~= "spearthrow" then
            return passthrough(old, self, method, ...)
        end

        local fromCaller = false
        if type(checkcaller) == "function" then
            local okCaller, caller = pcall(checkcaller)
            fromCaller = okCaller and caller == true
        end
        if fromCaller or not isLocalKiller() then
            return passthrough(old, self, method, ...)
        end

        local args = table.pack(...)
        local char = player.Character
        if not char or not isSpearActive(char) then
            return passthrough(old, self, method, ...)
        end

        local now = os.clock()
        local chargingNow = char:GetAttribute("spearmode") == true
        local recentMode = now - (V.LastSpearMode or -math.huge) <= 0.9
        local equippedSpear = char:GetAttribute("VeilSpearEquipped") == true
        local spearObject = char:FindFirstChild("Spear")
        local thrown = false
        pcall(function() thrown = select(1, getThrowState()) == true end)
        if chargingNow then V.LastSpearMode = now end
        if not (chargingNow or recentMode or equippedSpear or spearObject or thrown) then
            return passthrough(old, self, method, ...)
        end

        local camera = workspace.CurrentCamera
        if not camera then return passthrough(old, self, method, ...) end

        local payload = type(args[1]) == "table" and args[1] or nil
        local origin
        if payload and typeof(payload.Origin) == "Vector3" then
            origin = payload.Origin
        elseif typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
            origin = args[1]
        elseif typeof(args[1]) == "Vector3" and type(args[2]) == "number" and typeof(args[3]) == "Vector3" then
            origin = args[3]
        else
            origin = camera.CFrame.Position + camera.CFrame.LookVector * BAL.SpawnOffset
        end

        local target = V.TargetChar
        if not target or not target.Parent then
            return passthrough(old, self, method, ...)
        end

        local speedForm = payload == nil and typeof(args[1]) == "Vector3" and type(args[2]) == "number"
        local chargeTime = speedForm and BAL.FullChargeTime or getChargeTime()
        local direction, _, speed = solveThrow(target, origin, chargeTime)
        if not direction or direction.Magnitude < 0.001 then
            return passthrough(old, self, method, ...)
        end

        local function applyPayload(payloadValue)
            payloadValue.Origin = origin
            payloadValue.Direction = direction
            if payloadValue.Velocity ~= nil then
                payloadValue.Velocity = direction * speed
            end
            if viewDelayFn then
                pcall(function() payloadValue.ViewDelay = viewDelayFn(origin, direction) end)
            end
        end

        local redirected = false
        if payload then
            local okPayload = pcall(applyPayload, payload)
            if okPayload then
                redirected = true
            else
                local payloadCopy
                pcall(function() payloadCopy = table.clone(payload) end)
                if payloadCopy and pcall(applyPayload, payloadCopy) then
                    args[1] = payloadCopy
                    redirected = true
                end
            end
        elseif typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
            args[1], args[2] = origin, direction
            redirected = true
        elseif speedForm then
            args[1], args[2] = direction, speed
            redirected = true
        elseif typeof(args[1]) == "Vector3" then
            args[1] = direction
            redirected = true
        end

        if redirected then
            return passthrough(old, self, method, table.unpack(args, 1, args.n))
        end
        return passthrough(old, self, method, ...)
    end

    local bridge = runtimeEnvironment.EdgeHubSpearNamecallBridge
    if type(bridge) ~= "table" or bridge.Installed ~= true then
        bridge = {Handler = nil, Installed = false}
        if type(hookmetamethod) == "function" and type(getnamecallmethod) == "function" then
            local originalNamecall
            local wrap = newcclosure or function(callback) return callback end
            local hookOK, hookedOriginal = pcall(function()
                return hookmetamethod(game, "__namecall", wrap(function(self, ...)
                    local handler = bridge.Handler
                    if type(handler) == "function" and type(originalNamecall) == "function" then
                        local packed = table.pack(pcall(handler, originalNamecall, self, ...))
                        if packed[1] then
                            return table.unpack(packed, 2, packed.n)
                        end
                    end
                    local method = ""
                    pcall(function() method = getnamecallmethod() end)
                    if type(setnamecallmethod) == "function" and method ~= "" then
                        pcall(setnamecallmethod, method)
                    end
                    if type(originalNamecall) == "function" then return originalNamecall(self, ...) end
                    return nil
                end))
            end)
            if hookOK and type(hookedOriginal) == "function" then
                originalNamecall = hookedOriginal
                bridge.OldNamecall = hookedOriginal
                bridge.Installed = true
            end
        end
        runtimeEnvironment.EdgeHubSpearNamecallBridge = bridge
    end
    bridge.Handler = silentSpearNamecallHandler
    V.HookAvailable = bridge.Installed == true

    function V.Sync()
        local function get(label, default)
            local value = controlState["Killer|SILENT AIM VEIL / SPEAR|" .. label]
            if value == nil then return default end
            return value
        end
        -- Keep the original Edge Veil controls and add Predict as an independent option.
        S.Enabled = get("Silent Aim", false) == true
        S.Predict = get("Predict", true) == true
        S.AimPart = tostring(get("Target Body", "Auto"))
        S.ShowFov = get("Show FOV", false) == true
        S.FovAim = get("FOV Limit", true) == true
        S.FOV = math.clamp(tonumber(get("FOV Size", 240)) or 240, 40, 600)
        S.SpearSpeed = math.clamp(tonumber(get("Spear Speed", 180)) or 180, 60, 350)
        S.Tracer = get("Tracer Target", true) == true
        S.TargetCircle = get("Target Circle", true) == true
        S.HighlightTarget = get("Highlight Target", true) == true
        V.Enabled = S.Enabled
        V.VisualEnabled = S.Enabled
    end

    function V.Destroy()
        S.Enabled = false
        V.Enabled = false
        V.VisualEnabled = false
        V.CachedTarget = nil
        if V.RenderConn then pcall(function() V.RenderConn:Disconnect() end); V.RenderConn = nil end
        hideVisuals()
        pcall(function() targetHighlight:Destroy() end)
        if V.Gui then pcall(function() V.Gui:Destroy() end); V.Gui = nil end
    end

    V.IsKiller = isLocalKiller
    V.Sync()
    return V
end)()

local WorldFoliage = (function()
    local enabled = false
    local generation = 0
    local saved = setmetatable({}, {__mode = "k"})
    local processed = setmetatable({}, {__mode = "k"})
    local addedConnection, renderConnection
    local terrainOriginal
    local queue, queueHead = {}, 1
    local TREE_WORDS = {
        "tree", "trees", "bush", "shrub", "foliage", "leaf", "leaves", "trunk", "branch", "stump",
        "pine", "oak", "birch", "spruce", "palm", "bamboo", "hedge", "cypress", "willow", "forest",
        "twig", "sapling", "canopy", "maple", "cedar", "beechwood", "redwood", "dogwood", "fern"
    }
    local GRASS_WORDS = {"grass", "weed", "fern", "plant", "vine", "flower", "reed", "vegetation", "moss", "clover", "meadow"}
    local EXCLUDE_WORDS = {
        "generator", "pallet", "hook", "gate", "window", "vault", "exit", "chest", "locker", "door", "rock", "stone",
        "boulder", "crate", "barrel", "box", "brick", "wall", "fence", "street", "house", "home", "cabin", "building",
        "shed", "barn", "hut", "tent", "shack", "church", "roof", "floor", "stair", "porch", "basement", "garage",
        "bunker", "tower", "bridge", "temple", "mansion", "hospital", "school", "factory", "warehouse"
    }
    local function hasWord(name, words)
        local n = string.lower(tostring(name or ""))
        for _, word in ipairs(words) do
            if n:find(word, 1, true) then return true end
        end
        return false
    end
    local function isGameplayPart(inst)
        local current = inst
        for _ = 1, 7 do
            if not current or current == workspace then break end
            if current:IsA("Model") and current:FindFirstChildOfClass("Humanoid") then return true end
            if hasWord(current.Name, EXCLUDE_WORDS) then return true end
            current = current.Parent
        end
        return false
    end
    local function isFoliage(inst)
        if isGameplayPart(inst) then return false end
        local current = inst
        local foundTree, foundGrass = false, false
        for _ = 1, 7 do
            if not current or current == workspace then break end
            foundTree = foundTree or hasWord(current.Name, TREE_WORDS)
            foundGrass = foundGrass or hasWord(current.Name, GRASS_WORDS)
            current = current.Parent
        end
        if foundTree or foundGrass then return true end
        if inst:IsA("BasePart") then
            if inst.Material == Enum.Material.Grass or inst.Material == Enum.Material.LeafyGrass then return true end
            local size = inst.Size
            if math.max(size.X, size.Z) > 90 then return false end
            if inst.Material == Enum.Material.LeafyGrass then return true end
        end
        return false
    end
    local function hideInstance(inst)
        if not enabled or not inst or not inst.Parent or saved[inst] ~= nil then return end
        if not isFoliage(inst) then return end
        if inst:IsA("BasePart") then
            if math.max(inst.Size.X, inst.Size.Z) > 90 then return end
            saved[inst] = {kind = "part", transparency = inst.Transparency, castShadow = inst.CastShadow,
                canCollide = inst.CanCollide, canQuery = inst.CanQuery, canTouch = inst.CanTouch}
            inst.Transparency = 1
            inst.CastShadow = false
            inst.CanQuery = false
        elseif inst:IsA("Decal") or inst:IsA("Texture") then
            saved[inst] = {kind = "decal", transparency = inst.Transparency}
            inst.Transparency = 1
        elseif inst:IsA("ParticleEmitter") or inst:IsA("Beam") or inst:IsA("Trail") then
            saved[inst] = {kind = "fx", enabled = inst.Enabled}
            inst.Enabled = false
        end
    end
    local function hideTerrainGrass()
        local terrain = workspace:FindFirstChildOfClass("Terrain")
        if not terrain then return end
        if terrainOriginal == nil then
            local ok, value = pcall(function() return terrain.Decoration end)
            if ok then terrainOriginal = value end
        end
        pcall(function() terrain.Decoration = false end)
        if terrain.Decoration ~= false and type(sethiddenproperty) == "function" then
            pcall(sethiddenproperty, terrain, "Decoration", false)
        end
    end
    local function restore()
        for inst, old in pairs(saved) do
            pcall(function()
                if old.kind == "part" then
                    inst.Transparency = old.transparency
                    inst.CastShadow = old.castShadow
                    inst.CanCollide = old.canCollide
                    inst.CanQuery = old.canQuery
                    inst.CanTouch = old.canTouch
                elseif old.kind == "decal" then
                    inst.Transparency = old.transparency
                elseif old.kind == "fx" then
                    inst.Enabled = old.enabled
                end
            end)
            saved[inst] = nil
        end
        local terrain = workspace:FindFirstChildOfClass("Terrain")
        if terrain and terrainOriginal ~= nil then
            pcall(function() terrain.Decoration = terrainOriginal end)
            if type(sethiddenproperty) == "function" then
                pcall(function() if terrain.Decoration ~= terrainOriginal then sethiddenproperty(terrain, "Decoration", terrainOriginal) end end)
            end
        end
        terrainOriginal = nil
    end
    local function setEnabled(value)
        value = value == true
        if enabled == value then return end
        enabled = value
        generation += 1
        local myGeneration = generation
        if addedConnection then addedConnection:Disconnect(); addedConnection = nil end
        if renderConnection then renderConnection:Disconnect(); renderConnection = nil end
        if not enabled then
            queue, queueHead = {}, 1
            restore()
            return
        end
        hideTerrainGrass()
        addedConnection = workspace.DescendantAdded:Connect(function(inst)
            if not enabled or generation ~= myGeneration then return end
            queue[#queue + 1] = inst
        end)
        task.spawn(function()
            local list = {}
            local ok = pcall(function() list = workspace:GetDescendants() end)
            if not ok then return end
            for i, inst in ipairs(list) do
                if not enabled or generation ~= myGeneration or unloading then return end
                pcall(hideInstance, inst)
                if i % 450 == 0 then task.wait() end
            end
        end)
        renderConnection = RunService.RenderStepped:Connect(function()
            if not enabled or generation ~= myGeneration then return end
            local started = os.clock()
            while queueHead <= #queue do
                local inst = queue[queueHead]
                queue[queueHead] = false
                queueHead += 1
                if inst then pcall(hideInstance, inst) end
                if os.clock() - started >= 0.0025 then break end
            end
            if queueHead > #queue then queue, queueHead = {}, 1 end
        end)
    end
    return {SetEnabled = setEnabled, Destroy = function() setEnabled(false) end}
end)()

local WorldSettings = (function()
    local Lighting = game:GetService("Lighting")
    local options = {}
    local savedLighting = nil
    local savedTextures = setmetatable({}, {__mode = "k"})
    local savedSkies = setmetatable({}, {__mode = "k"})
    local textureWorkspaceConnection, textureLightingConnection
    local skyWorkspaceConnection, skyLightingConnection
    local textureWatchOn, skyWatchOn = false, false
    local textureGeneration, skyGeneration = 0, 0

    local createdAtmosphere = nil
    local extraAtmosphereInstance = nil
    local extraAtmosphereSnapshot = nil
    local fogEnforcerConnection = nil
    local nextFogEnforceAt = 0

    local function captureAtmosphere(atmosphere)
        if not atmosphere then return nil end
        return {
            Color = atmosphere.Color,
            Decay = atmosphere.Decay,
            Density = atmosphere.Density,
            Offset = atmosphere.Offset,
            Glare = atmosphere.Glare,
            Haze = atmosphere.Haze
        }
    end

    local function applyAtmosphereSnapshot(atmosphere, snapshot)
        if not atmosphere or not snapshot then return end
        pcall(function()
            atmosphere.Color = snapshot.Color
            atmosphere.Decay = snapshot.Decay
            atmosphere.Density = snapshot.Density
            atmosphere.Offset = snapshot.Offset
            atmosphere.Glare = snapshot.Glare
            atmosphere.Haze = snapshot.Haze
        end)
    end

    local function snapshotLighting()
        if savedLighting then return end
        local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
        savedLighting = {
            AtmosphereInstance = atmosphere,
            Atmosphere = captureAtmosphere(atmosphere)
        }
    end

    local stashedAtmosphere = nil
    local fogSky = nil
    local fogSkyStash = {}
    local FOG_SKY_ID = "rbxassetid://1310975167"
    local function applyFogSky()
        for _, child in ipairs(Lighting:GetChildren()) do
            if child:IsA("Sky") and child ~= fogSky and fogSkyStash[child] == nil then
                fogSkyStash[child] = true
                pcall(function() child.Parent = nil end)
            end
        end
        if not fogSky or not fogSky.Parent then
            fogSky = Instance.new("Sky")
            fogSky.Name = "EdgeHubFogSky"
            fogSky.SkyboxBk = FOG_SKY_ID
            fogSky.SkyboxDn = FOG_SKY_ID
            fogSky.SkyboxFt = FOG_SKY_ID
            fogSky.SkyboxLf = FOG_SKY_ID
            fogSky.SkyboxRt = FOG_SKY_ID
            fogSky.SkyboxUp = FOG_SKY_ID
            fogSky.Parent = Lighting
        end
    end
    local function restoreFogSky()
        if fogSky then
            pcall(function() fogSky:Destroy() end)
            fogSky = nil
        end
        for sky in pairs(fogSkyStash) do
            pcall(function() sky.Parent = Lighting end)
            fogSkyStash[sky] = nil
        end
    end
    local function restoreAtmosphere()
        restoreFogSky()
        if stashedAtmosphere then
            pcall(function() stashedAtmosphere.Parent = Lighting end)
            stashedAtmosphere = nil
        end
        if savedLighting and savedLighting.AtmosphereInstance then
            local original = savedLighting.AtmosphereInstance
            if original.Parent then
                applyAtmosphereSnapshot(original, savedLighting.Atmosphere)
            end
        elseif extraAtmosphereInstance and extraAtmosphereInstance.Parent then
            applyAtmosphereSnapshot(extraAtmosphereInstance, extraAtmosphereSnapshot)
        end
        extraAtmosphereInstance = nil
        extraAtmosphereSnapshot = nil
        if createdAtmosphere then
            pcall(function() createdAtmosphere:Destroy() end)
            createdAtmosphere = nil
        end
    end

    local function getOrCreateAtmosphere()
        local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
        if atmosphere then
            if savedLighting and not savedLighting.AtmosphereInstance
                and atmosphere ~= createdAtmosphere and not extraAtmosphereInstance then
                extraAtmosphereInstance = atmosphere
                extraAtmosphereSnapshot = captureAtmosphere(atmosphere)
            end
            return atmosphere
        end
        atmosphere = Instance.new("Atmosphere")
        atmosphere.Name = "EdgeHubCustomFogAtmosphere"
        atmosphere.Parent = Lighting
        createdAtmosphere = atmosphere
        return atmosphere
    end

    local groupSaved = {}
    local groupCapture = {
        Light = function()
            return {Brightness = Lighting.Brightness, Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient}
        end,
        Clock = function() return {ClockTime = Lighting.ClockTime} end,
        Shadow = function() return {GlobalShadows = Lighting.GlobalShadows} end,
        Fog = function()
            return {FogStart = Lighting.FogStart, FogEnd = Lighting.FogEnd, FogColor = Lighting.FogColor}
        end,
    }
    local groupRestore = {
        Light = function(saved)
            Lighting.Brightness = saved.Brightness
            Lighting.Ambient = saved.Ambient
            Lighting.OutdoorAmbient = saved.OutdoorAmbient
        end,
        Clock = function(saved) Lighting.ClockTime = saved.ClockTime end,
        Shadow = function(saved) Lighting.GlobalShadows = saved.GlobalShadows end,
        Fog = function(saved)
            Lighting.FogStart = saved.FogStart
            Lighting.FogEnd = saved.FogEnd
            Lighting.FogColor = saved.FogColor
        end,
    }
    local function holdGroup(name)
        if not groupSaved[name] then groupSaved[name] = groupCapture[name]() end
    end
    local function releaseGroup(name)
        local saved = groupSaved[name]
        if not saved then return end
        groupSaved[name] = nil
        pcall(groupRestore[name], saved)
    end

    local function restoreLighting()
        for name in pairs(groupRestore) do releaseGroup(name) end
        restoreAtmosphere()
        savedLighting = nil
    end

    local function processTexture(instance)
        if not instance or not instance.Parent then return end
        if not (instance:IsA("Decal") or instance:IsA("Texture")) then return end
        if savedTextures[instance] ~= nil then return end
        local model = instance:FindFirstAncestorOfClass("Model")
        if model and model:FindFirstChildOfClass("Humanoid") then return end
        local ok, textureId = pcall(function() return instance.Texture end)
        if ok and textureId and textureId ~= "" then
            savedTextures[instance] = textureId
            pcall(function() instance.Texture = "" end)
        end
    end

    local function processSky(instance)
        if instance and instance.Parent and instance:IsA("Sky") and instance.Name ~= "EdgeHubFogSky" and savedSkies[instance] == nil then
            savedSkies[instance] = instance.Parent
            pcall(function() instance.Parent = nil end)
        end
    end

    local function restoreTextures()
        for instance, textureId in pairs(savedTextures) do
            if instance then pcall(function() instance.Texture = textureId end) end
            savedTextures[instance] = nil
        end
    end

    local function restoreSkies()
        for instance, originalParent in pairs(savedSkies) do
            if instance and originalParent then
                pcall(function() instance.Parent = originalParent end)
            end
            savedSkies[instance] = nil
        end
    end

    local function applyTextures()
        textureGeneration += 1
        local generation = textureGeneration
        if options.LowTexture then
            task.spawn(function()
                local count = 0
                for _, root in ipairs({workspace, Lighting}) do
                    for _, instance in ipairs(root:GetDescendants()) do
                        if generation ~= textureGeneration or not options.LowTexture or unloading then return end
                        processTexture(instance)
                        count += 1
                        if count % 1800 == 0 then task.wait() end
                    end
                end
            end)
        else
            restoreTextures()
        end
    end

    local function applySky()
        skyGeneration += 1
        local generation = skyGeneration
        if options.CleanSky then
            task.spawn(function()
                for _, instance in ipairs(Lighting:GetDescendants()) do
                    if generation ~= skyGeneration or not options.CleanSky or unloading then return end
                    processSky(instance)
                end
                local count = 0
                for _, instance in ipairs(workspace:GetDescendants()) do
                    if generation ~= skyGeneration or not options.CleanSky or unloading then return end
                    processSky(instance)
                    count += 1
                    if count % 1800 == 0 then task.wait() end
                end
            end)
        else
            restoreSkies()
        end
    end

    local function disconnect(connection)
        if connection then pcall(function() connection:Disconnect() end) end
    end

    local function syncWatchers()
        local wantTexture = options.LowTexture == true
        if wantTexture ~= textureWatchOn then
            textureWatchOn = wantTexture
            if textureWorkspaceConnection then disconnect(textureWorkspaceConnection); textureWorkspaceConnection = nil end
            if textureLightingConnection then disconnect(textureLightingConnection); textureLightingConnection = nil end
            if wantTexture then
                textureWorkspaceConnection = workspace.DescendantAdded:Connect(processTexture)
                textureLightingConnection = Lighting.DescendantAdded:Connect(processTexture)
            end
        end

        local wantSky = options.CleanSky == true
        if wantSky ~= skyWatchOn then
            skyWatchOn = wantSky
            if skyWorkspaceConnection then disconnect(skyWorkspaceConnection); skyWorkspaceConnection = nil end
            if skyLightingConnection then disconnect(skyLightingConnection); skyLightingConnection = nil end
            if wantSky then
                skyWorkspaceConnection = workspace.DescendantAdded:Connect(processSky)
                skyLightingConnection = Lighting.DescendantAdded:Connect(processSky)
            end
        end
    end

    local function lightingActive()
        return options.Fullbright or options.CustomDaytime or options.NoFog
            or options.CustomFog or options.NoShadow
    end

    local function applyLighting()
        if not lightingActive() then
            if fogEnforcerConnection then
                disconnect(fogEnforcerConnection)
                fogEnforcerConnection = nil
            end
            restoreLighting()
            return
        end
        snapshotLighting()
        if options.Fullbright then
            holdGroup("Light")
            Lighting.Brightness = math.clamp(tonumber(options.Brightness) or 3, 1, 6)
            Lighting.Ambient = Color3.fromRGB(200, 200, 200)
            Lighting.OutdoorAmbient = Color3.fromRGB(200, 200, 200)
        else
            releaseGroup("Light")
        end
        if options.CustomDaytime then
            holdGroup("Clock")
            Lighting.ClockTime = math.clamp(tonumber(options.Daytime) or 14, 0, 24)
        else
            releaseGroup("Clock")
        end

        if options.NoFog then
            holdGroup("Fog")

            Lighting.FogStart = 0
            Lighting.FogEnd = 100000
            Lighting.FogColor = Color3.fromRGB(255, 255, 255)
            local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
            if atmosphere then
                atmosphere.Density = 0
                atmosphere.Offset = 0
                atmosphere.Glare = 0
                atmosphere.Haze = 0
            end
        elseif options.CustomFog then
            holdGroup("Fog")
            local fogStart = math.clamp(tonumber(options.FogStart) or 0, 0, 20000)
            local fogEnd = math.clamp(tonumber(options.FogEnd) or 1000, fogStart + 1, 50000)
            local fogColor = options.FogColor or Color3.fromRGB(205, 215, 230)
            Lighting.FogStart = fogStart
            Lighting.FogEnd = fogEnd
            Lighting.FogColor = fogColor

            local existing = Lighting:FindFirstChildOfClass("Atmosphere")
            if existing then
                if not stashedAtmosphere then stashedAtmosphere = existing end
                existing.Parent = nil
            end
            applyFogSky()
        else
            releaseGroup("Fog")
            restoreAtmosphere()
        end

        if options.NoShadow then
            holdGroup("Shadow")
            Lighting.GlobalShadows = false
        else
            releaseGroup("Shadow")
        end

        local shouldEnforceFog = options.CustomFog == true or options.NoFog == true
        if shouldEnforceFog and not fogEnforcerConnection then
            fogEnforcerConnection = RunService.Heartbeat:Connect(function()
                if unloading then return end
                local now = os.clock()
                if now < nextFogEnforceAt then return end
                nextFogEnforceAt = now + 0.2
                pcall(applyLighting)
            end)
        elseif not shouldEnforceFog and fogEnforcerConnection then
            disconnect(fogEnforcerConnection)
            fogEnforcerConnection = nil
        end
    end

    local function sync()
        local function get(label, default)
            local value = controlState["Visual|WORLD|" .. label]
            if value == nil then return default end
            return value
        end
        local oldLowTexture = options.LowTexture == true
        local oldCleanSky = options.CleanSky == true
        options.Fullbright = get("Fullbright", false) == true
        options.CustomDaytime = get("Custom Daytime", false) == true
        options.Daytime = math.clamp(tonumber(get("Daytime", 14)) or 14, 0, 24)
        options.Brightness = 3
        options.NoFog = get("No Fog", false) == true
        options.CustomFog = get("Custom Fog", false) == true
        options.FogStart = math.clamp(tonumber(get("Fog Start", 40)) or 40, 0, 20000)
        options.FogEnd = math.clamp(tonumber(get("Fog End", 300)) or 300, 1, 50000)
        options.FogColor = hexToColor(get("Fog Color", "CDD7E6"), Color3.fromRGB(205, 215, 230))
        options.FogDecay = hexToColor(get("Atmosphere Decay", "6E7890"), Color3.fromRGB(110, 120, 142))
        options.AtmosphereDensity = math.clamp(tonumber(get("Atmosphere Density", 35)) or 35, 0, 100)
        options.AtmosphereHaze = math.clamp(tonumber(get("Atmosphere Haze", 2)) or 2, 0, 10)
        options.AtmosphereGlare = math.clamp(tonumber(get("Atmosphere Glare", 0)) or 0, 0, 10)
        options.AtmosphereOffset = math.clamp(tonumber(get("Atmosphere Offset", 0)) or 0, -100, 100)
        options.NoShadow = get("No Shadow", false) == true
        options.CleanSky = get("Clean Sky", false) == true
        options.LowTexture = get("Low Texture", false) == true
        WorldFoliage.SetEnabled(get("Remove Tree", false) == true)
        applyLighting()
        if oldLowTexture ~= options.LowTexture then applyTextures() end
        if oldCleanSky ~= options.CleanSky then applySky() end
        syncWatchers()
    end

    local function destroy()
        options.Fullbright, options.CustomDaytime, options.NoFog = false, false, false
        options.CustomFog, options.NoShadow = false, false
        options.CleanSky, options.LowTexture = false, false
        if fogEnforcerConnection then
            disconnect(fogEnforcerConnection)
            fogEnforcerConnection = nil
        end
        WorldFoliage.Destroy()
        textureGeneration += 1
        skyGeneration += 1
        syncWatchers()
        restoreTextures()
        restoreSkies()
        restoreLighting()
    end

    return {Sync = sync, Destroy = destroy}
end)()

local CameraSettings = (function()
    local LP = player
    local PREFIX = "Visual|CAMERA|"
    local S = {
        Enabled = true,
        ZoomOn = false, Zoom = 1000,
        FOVOn = false, FOV = 70,
        StiffOn = false, Stiff = 3,
        StretchOn = false, Stretch = 5,
    }
    local M = {
        OriginalFOV = nil, OriginalZoom = nil, OriginalMinZoom = nil,
        StiffnessFocus = nil, Dead = false,
        _fovCam = nil, _fovConn = nil, _bound = false,
        _stretchBase = nil, _stretchApplied = nil,
    }

    local function cameraBusy()
        local cam = workspace.CurrentCamera
        if cam and cam.CameraType ~= Enum.CameraType.Custom then return true end
        local char = LP.Character
        if not char then return false end
        if char:GetAttribute("Immobile") == true or char:GetAttribute("immobile") == true
            or char:GetAttribute("IsCarrying") == true or char:GetAttribute("Carrying") == true
            or char:GetAttribute("IsCarried") == true then
            return true
        end
        local interact = char:FindFirstChild("CheckInterractable")
        local action = interact and (interact:GetAttribute("action") or interact:GetAttribute("Action"))
        if action ~= nil and action ~= "" and action ~= false then return true end
        return false
    end

    local function wantZoom() return S.Enabled and S.ZoomOn end
    local function wantFOV() return S.Enabled and S.FOVOn end
    local function wantStiff() return S.Enabled and S.StiffOn end
    local function wantStretch() return S.Enabled and S.StretchOn end

    local function applyZoom()
        if wantZoom() then
            if M.OriginalZoom == nil then
                M.OriginalZoom = LP.CameraMaxZoomDistance
                M.OriginalMinZoom = LP.CameraMinZoomDistance
            end
            local zoom = math.clamp(tonumber(S.Zoom) or 1000, 50, 100000)
            if LP.CameraMaxZoomDistance ~= zoom then LP.CameraMaxZoomDistance = zoom end
        elseif M.OriginalZoom ~= nil then
            LP.CameraMaxZoomDistance = M.OriginalZoom
            M.OriginalZoom, M.OriginalMinZoom = nil, nil
        end
    end

    local function applyFOV()
        local cam = workspace.CurrentCamera
        if not cam then return end
        if wantFOV() then
            if M.OriginalFOV == nil then M.OriginalFOV = cam.FieldOfView end
            local fov = math.clamp(tonumber(S.FOV) or 70, 1, 120)
            if cam.FieldOfView ~= fov then cam.FieldOfView = fov end
        elseif M.OriginalFOV ~= nil then
            cam.FieldOfView = M.OriginalFOV
            M.OriginalFOV = nil
        end
    end

    local function watchCamera()
        local cam = workspace.CurrentCamera
        if cam == M._fovCam then return end
        if M._fovConn then pcall(function() M._fovConn:Disconnect() end); M._fovConn = nil end
        M._fovCam = cam
        if cam then
            M._fovConn = cam:GetPropertyChangedSignal("FieldOfView"):Connect(function()
                if M.Dead or not wantFOV() then return end
                pcall(applyFOV)
            end)
        end
    end

    local function stepStiffness(dt)
        if not wantStiff() or cameraBusy() then M.StiffnessFocus = nil return end
        local cam = workspace.CurrentCamera
        local char = LP.Character
        local humanoid = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not cam or not humanoid or not root or humanoid.Health <= 0 then M.StiffnessFocus = nil return end
        local focus = root.Position
        local smooth = M.StiffnessFocus
        if not smooth or (smooth - focus).Magnitude > 20 then
            M.StiffnessFocus = focus
            return
        end
        local level = math.clamp(tonumber(S.Stiff) or 3, 1, 10)
        local tau = 0.04 + (level ^ 1.6) * 0.03
        smooth = smooth:Lerp(focus, 1 - math.exp(-dt / tau))
        local lag = focus - smooth
        if lag.Magnitude > 10 then smooth = focus - lag.Unit * 10 end
        M.StiffnessFocus = smooth
        local current = cam.CFrame
        cam.CFrame = CFrame.new(smooth + (current.Position - focus)) * (current - current.Position)
    end

    local function stepStretch()
        if not wantStretch() then return end
        local cam = workspace.CurrentCamera
        if not cam or cameraBusy() then M._stretchBase = nil return end
        local level = math.clamp(tonumber(S.Stretch) or 5, 1, 10)
        local amount = 0.40 + ((level - 1) / 9) * 0.60
        local base = cam.CFrame
        local stretched = base * CFrame.new(0, 0, 0, 1, 0, 0, 0, amount, 0, 0, 0, 1)
        M._stretchBase, M._stretchApplied = base, stretched
        cam.CFrame = stretched
    end

    local BINDINGS = {"EdgeHubCameraRestore", "EdgeHubCameraStiffness", "EdgeHubCameraStretch", "EdgeHubCameraFOV"}
    local function unbindAll()
        for _, name in ipairs(BINDINGS) do
            pcall(function() RunService:UnbindFromRenderStep(name) end)
        end
        M._bound = false
    end

    local function bind()
        if M._bound then return end
        M._bound = true
        unbindAll()
        M._bound = true
        RunService:BindToRenderStep("EdgeHubCameraRestore", Enum.RenderPriority.First.Value, function()
            if M._stretchBase then
                local cam = workspace.CurrentCamera
                if cam and cam.CFrame == M._stretchApplied then cam.CFrame = M._stretchBase end
                M._stretchBase = nil
            end
        end)
        RunService:BindToRenderStep("EdgeHubCameraStiffness", Enum.RenderPriority.Last.Value, function(dt)
            if M.Dead or unloading then return end
            pcall(stepStiffness, dt)
        end)
        RunService:BindToRenderStep("EdgeHubCameraStretch", Enum.RenderPriority.Last.Value + 1, function()
            if M.Dead or unloading then return end
            pcall(stepStretch)
        end)
        RunService:BindToRenderStep("EdgeHubCameraFOV", Enum.RenderPriority.Last.Value + 2, function()
            if M.Dead or unloading then return end
            pcall(watchCamera)
            pcall(applyFOV)
            pcall(applyZoom)
        end)
    end

    local function sync()
        if M.Dead then return end
        local function get(key, default)
            local value = controlState[PREFIX .. key]
            if value == nil then return default end
            return value
        end
        local function num(key, default, low, upper)
            return math.clamp(tonumber(get(key, default)) or default, low, upper)
        end
        S.Enabled = true
        S.ZoomOn = get("Unlimited Zoom", false) == true
        S.Zoom = num("Max Zoom", 1000, 50, 2000)
        S.FOVOn = get("Custom FOV", false) == true
        S.FOV = num("FOV", 70, 30, 120)
        S.StiffOn = get("Camera Stiffness", false) == true
        S.Stiff = num("Stiffness", 3, 1, 10)
        S.StretchOn = get("Stretch", false) == true
        S.Stretch = num("Stretch Level", 5, 1, 10)

        bind()
        pcall(applyZoom)
        pcall(applyFOV)
        if not wantStiff() then M.StiffnessFocus = nil end
    end

    local function destroy()
        M.Dead = true
        S.Enabled = false
        pcall(applyZoom)
        pcall(applyFOV)
        if M._fovConn then pcall(function() M._fovConn:Disconnect() end); M._fovConn = nil end
        unbindAll()
    end

    return {Sync = sync, Destroy = destroy}
end)()

local SurvivorGameplay = (function()
    local fastState = {Fast = false, Safety = false}
    local vaultSpeedEnabled = false
    local vaultSpeedValue = 13
    local fastCharacterConnection = nil
    local vaultSpeedConnection = nil
    local vaultWindows, vaultWindowsAt, vaultWindowsBusy = {}, 0, false
    local vaultWindowsInitialized = false
    local vaultWindowAddedConnection, vaultWindowRemovingConnection = nil, nil
    local dodgeConnections = {}
    local dodgeRunning = false
    local dodgeRange = 15
    local TARGET_ANIM_IDS = {
        ["100014992013740"] = true,
        ["80411309607666"] = true,
    }
    local DODGE_WINDOW = 1.5
    local CROUCH_DURATION = 1.0
    local lastHookedChar = nil
    local animHookConn = nil
    local scanThrottle = 0
    local dodgeLoopActive = false
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local autoDropPallet = false
    local palletDropRange = 14
    local palletDropConnection = nil
    local lastPalletDropAt = 0
    local lastPalletCheckAt = 0
    local palletFallbackScanAt = 0
    local palletFallbackCache = {}
    local PALLET_DROP_COOLDOWN = 1.15
    local PALLET_SERVER_RANGE = 14

    local function isWindowModel(instance)
        return instance and instance:IsA("Model") and string.lower(instance.Name) == "window"
    end

    local function addVaultWindow(instance)
        if not isWindowModel(instance) then return end
        for _, existing in ipairs(vaultWindows) do
            if existing == instance then return end
        end
        vaultWindows[#vaultWindows + 1] = instance
    end

    local function removeVaultWindow(instance)
        for index = #vaultWindows, 1, -1 do
            if vaultWindows[index] == instance then
                table.remove(vaultWindows, index)
            end
        end
    end

    local function refreshVaultWindows(force)
        if vaultWindowsBusy or vaultWindowsInitialized then return end
        vaultWindowsBusy = true
        vaultWindowsInitialized = true
        vaultWindowsAt = os.clock()
        if not vaultWindowAddedConnection then
            vaultWindowAddedConnection = workspace.DescendantAdded:Connect(addVaultWindow)
            vaultWindowRemovingConnection = workspace.DescendantRemoving:Connect(removeVaultWindow)
        end
        task.spawn(function()
            local found = {}
            pcall(function()
                local count = 0
                for _, descendant in ipairs(workspace:GetDescendants()) do
                    if isWindowModel(descendant) then found[#found + 1] = descendant end
                    count += 1
                    if count % 1800 == 0 then task.wait() end
                end
            end)
            vaultWindows = found
            vaultWindowsBusy = false
        end)
    end

    local function asWindow(value)
        if typeof(value) ~= "Instance" then return nil end
        local current = value
        while current and current ~= workspace do
            if current:IsA("Model") and string.lower(current.Name) == "window" then return current end
            current = current.Parent
        end
        return nil
    end

    local function windowFromArgs(self, ...)
        local args = table.pack(...)
        for index = 1, args.n do
            local found = asWindow(args[index])
            if found then return found end
        end
        if type(self) == "table" then
            for _, value in pairs(self) do
                local found = asWindow(value)
                if found then return found end
            end
        end
        return nil
    end

    local function nearestWindow(position)
        refreshVaultWindows(false)
        local best, bestDistance = nil, 14
        for _, window in ipairs(vaultWindows) do
            if window.Parent then
                local ok, pivot = pcall(window.GetPivot, window)
                if ok then
                    local distance = (pivot.Position - position).Magnitude
                    if distance <= bestDistance then best, bestDistance = window, distance end
                end
            end
        end
        return best
    end

    local function windowGap(window, position)
        local ok, cf, size = pcall(window.GetBoundingBox, window)
        if not ok or not cf then return nil end
        local localPosition = cf:PointToObjectSpace(position)
        local halfX, halfZ = size.X / 2, size.Z / 2
        local nearestX = math.clamp(localPosition.X, -halfX, halfX)
        local nearestZ = math.clamp(localPosition.Z, -halfZ, halfZ)
        local dx, dz = localPosition.X - nearestX, localPosition.Z - nearestZ
        local gap = math.sqrt(dx * dx + dz * dz)
        local nearest = cf:PointToWorldSpace(Vector3.new(nearestX, localPosition.Y, nearestZ))
        local direction = Vector3.new(nearest.X - position.X, 0, nearest.Z - position.Z)
        if direction.Magnitude < 1e-3 then return gap, nil end
        return gap, direction.Unit
    end

    local function safetyPasses(self, ...)
        local char = player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not root then return false end
        local velocity = root.AssemblyLinearVelocity
        local flatVelocity = Vector3.new(velocity.X, 0, velocity.Z)
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        local moveDirection = humanoid and Vector3.new(humanoid.MoveDirection.X, 0, humanoid.MoveDirection.Z) or Vector3.zero
        local minSpeed = moveDirection.Magnitude > 0.1 and 3.6 or 6
        if flatVelocity.Magnitude < minSpeed then return false end
        local window = windowFromArgs(self, ...)
        if window then
            local ok, pivot = pcall(window.GetPivot, window)
            if not ok or (pivot.Position - root.Position).Magnitude > 28 then window = nil end
        end
        window = window or nearestWindow(root.Position)
        if not window then return true end
        local gap, direction = windowGap(window, root.Position)
        if not gap then return true end
        if gap < 1 then return false end
        if not direction then return false end
        if flatVelocity.Unit:Dot(direction) >= 0.35 then return true end
        if moveDirection.Magnitude > 0.1 and moveDirection.Unit:Dot(direction) >= 0.35 then return true end
        local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
        return look.Magnitude > 0.1 and look.Unit:Dot(direction) >= 0.35
    end

    local function fastAllowed(self, ...)
        if unloading or not fastState.Fast then return false end
        if not fastState.Safety then return true end
        local ok, passed = pcall(safetyPasses, self, ...)
        return ok and passed == true
    end

    local function installVaultHooks()
        local modules = ReplicatedStorage:FindFirstChild("Modules")
        local survivors = modules and modules:FindFirstChild("Survivors")
        local vaultScript = survivors and survivors:FindFirstChild("SurvivorVault")
        if vaultScript then
            local ok, module = pcall(require, vaultScript)
            if ok and type(module) == "table" and type(module.evaluate) == "function" then
                local originalEvaluate = module._EdgeOriginalEvaluate or module.evaluate
                module._EdgeOriginalEvaluate = originalEvaluate
                module.evaluate = function(self, ...)
                    local callOK, result, reason, speed = pcall(originalEvaluate, self, ...)
                    if fastAllowed(self, ...) then return true, "ready", 5 end
                    if not callOK then error(result, 0) end
                    return result, reason, speed
                end
                module._EdgeFastVaultHooked = true
            end
        end
        local animationScript = survivors and survivors:FindFirstChild("SurvivorAnimationsController")
        if animationScript then
            local ok, module = pcall(require, animationScript)
            if ok and type(module) == "table" and type(module._validateFastVault) == "function" then
                local originalValidate = module._EdgeOriginalValidateFastVault or module._validateFastVault
                module._EdgeOriginalValidateFastVault = originalValidate
                module._validateFastVault = function(self, ...)
                    if fastAllowed(self, ...) then return true, "ready", 5 end
                    return originalValidate(self, ...)
                end
                module._EdgeFastVaultHooked = true
            end
        end
    end

    local function syncFastVault()
        if fastCharacterConnection then fastCharacterConnection:Disconnect(); fastCharacterConnection = nil end
        if fastState.Fast then
            refreshVaultWindows(true)
            task.spawn(function()
                for _ = 1, 20 do
                    if unloading or not fastState.Fast then break end
                    pcall(installVaultHooks)
                    task.wait(0.25)
                end
            end)
            fastCharacterConnection = player.CharacterAdded:Connect(function()
                task.spawn(function()
                    task.wait(0.2)
                    if fastState.Fast and not unloading then installVaultHooks() end
                end)
            end)
        end
    end

    local function syncVaultSpeed()
        if vaultSpeedConnection then vaultSpeedConnection:Disconnect(); vaultSpeedConnection = nil end
        if vaultSpeedEnabled then
            vaultSpeedConnection = RunService.Heartbeat:Connect(function()
                local char = player.Character
                if char then
                    pcall(function() char:SetAttribute("vaultspeed", (tonumber(vaultSpeedValue) or 13) / 10) end)
                end
            end)
        else
            local char = player.Character
            if char then pcall(function() char:SetAttribute("vaultspeed", 1) end) end
        end
    end

    local function fireSignal(signal)
        if typeof(firesignal) == "function" and pcall(firesignal, signal) then return true end
        return pcall(function() signal:Fire() end)
    end

    local function doCrouch()
        if isMobile then
            pcall(function()
                local pg = player:FindFirstChildOfClass("PlayerGui")
                local survivorGui = pg and (pg:FindFirstChild("Survivor-mob") or pg:FindFirstChild("Survivor"))
                local controls = survivorGui and survivorGui:FindFirstChild("Controls")
                local node = controls and controls:FindFirstChild("crouch")
                if not node then return end
                local btn = node:IsA("GuiButton") and node or node:FindFirstChildWhichIsA("GuiButton", true) or node
                fireSignal(btn.MouseButton1Down)
                task.delay(CROUCH_DURATION, function()
                    pcall(function() fireSignal(btn.MouseButton1Up) end)
                end)
            end)
        else
            pcall(function()
                local vim = game:GetService("VirtualInputManager")
                vim:SendKeyEvent(true, Enum.KeyCode.LeftControl, false, game)
                vim:SendKeyEvent(true, Enum.KeyCode.C, false, game)
                task.delay(CROUCH_DURATION, function()
                    pcall(function()
                        vim:SendKeyEvent(false, Enum.KeyCode.LeftControl, false, game)
                        vim:SendKeyEvent(false, Enum.KeyCode.C, false, game)
                    end)
                end)
            end)
        end
    end

    local function getSelectedKiller(target)
        local character = target.Character
        return target:GetAttribute("SelectedKiller")
            or (character and character:GetAttribute("MorphedKiller"))
            or ""
    end

    local function findAbyssPlayer()
        for _, target in ipairs(Players:GetPlayers()) do
            if target ~= player then
                local ok, killer = pcall(getSelectedKiller, target)
                if ok and tostring(killer):lower():find("abysswalker") then
                    return target
                end
                local character = target.Character
                if character then
                    local characterName = character.Name:lower()
                    if characterName:find("abysswalker") or characterName:find("stalker") then
                        return target
                    end
                end
            end
        end
        return nil
    end

    local function onAnimPlayed(track)
        if not dodgeRunning or unloading then return end
        local id = (track.Animation and tostring(track.Animation.AnimationId):match("%d+"))
            or (track.AnimationId and tostring(track.AnimationId):match("%d+"))
            or ""
        if not TARGET_ANIM_IDS[id] then return end
        if dodgeLoopActive then return end

        _G.VD_IsDodgingStalker = true

        local abyssPlayer = findAbyssPlayer()
        local killerChar = (abyssPlayer and abyssPlayer.Character) or lastHookedChar
        if not killerChar or not killerChar.Parent then
            _G.VD_IsDodgingStalker = false
            return
        end

        local myChar = player.Character
        local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local killerRoot = killerChar:FindFirstChild("HumanoidRootPart")
        if not myRoot or not killerRoot then
            _G.VD_IsDodgingStalker = false
            return
        end

        dodgeLoopActive = true
        task.spawn(function()
            local startedAt = tick()
            local dodged = false
            local threshold = math.clamp(tonumber(dodgeRange) or 15, 10, 70)
            while (tick() - startedAt) < DODGE_WINDOW and not dodged and dodgeRunning and not unloading do
                if not (myRoot.Parent and killerRoot.Parent) then break end
                local distance = (myRoot.Position - killerRoot.Position).Magnitude
                if distance <= threshold then
                    doCrouch()
                    dodged = true
                end
                RunService.Heartbeat:Wait()
            end
            dodgeLoopActive = false
            _G.VD_IsDodgingStalker = false
        end)
    end

    local function hookChar(char)
        if animHookConn then
            pcall(function() animHookConn:Disconnect() end)
        end
        animHookConn = nil
        lastHookedChar = char

        local humanoid = char:FindFirstChildOfClass("Humanoid")
        local animator = humanoid and (humanoid:FindFirstChildOfClass("Animator") or humanoid)
        if not animator then
            local waiting
            waiting = char.DescendantAdded:Connect(function(descendant)
                if descendant:IsA("Animator") then
                    waiting:Disconnect()
                    animHookConn = descendant.AnimationPlayed:Connect(onAnimPlayed)
                    table.insert(dodgeConnections, animHookConn)
                end
            end)
            table.insert(dodgeConnections, waiting)
            return
        end

        animHookConn = animator.AnimationPlayed:Connect(onAnimPlayed)
        table.insert(dodgeConnections, animHookConn)
    end

    local function syncAutoDodge(enabled)
        enabled = enabled == true
        if dodgeRunning == enabled then return end
        dodgeRunning = enabled
        for _, connection in ipairs(dodgeConnections) do pcall(function() connection:Disconnect() end) end
        table.clear(dodgeConnections)
        animHookConn, lastHookedChar, scanThrottle = nil, nil, 0
        _G.VD_IsDodgingStalker = false
        if not enabled then return end
        table.insert(dodgeConnections, RunService.Heartbeat:Connect(function()
            if unloading then return end
            scanThrottle += 1
            if scanThrottle < 30 then return end
            scanThrottle = 0
            local abyssPlayer = findAbyssPlayer()
            local char = abyssPlayer and abyssPlayer.Character
            if char and char ~= lastHookedChar then
                hookChar(char)
            end
        end))
    end

    local function getPalletFolder()
        local map = workspace:FindFirstChild("Map")
        local resources = map and (map:FindFirstChild("resources") or map:FindFirstChild("Resources"))
        local folder = resources and (resources:FindFirstChild("Pallets") or resources:FindFirstChild("pallets"))
        if folder then return folder end
        return nil
    end

    local function getPalletCandidates(now)
        local folder = getPalletFolder()
        if folder then
            return folder:GetChildren()
        end

        if now - palletFallbackScanAt >= 2 then
            palletFallbackScanAt = now
            table.clear(palletFallbackCache)
            local ok, descendants = pcall(function() return workspace:GetDescendants() end)
            if ok then
                for _, instance in ipairs(descendants) do
                    if instance:IsA("Model") then
                        local name = string.lower(instance.Name)
                        local parentName = instance.Parent and string.lower(instance.Parent.Name) or ""
                        if name == "pallet" or parentName == "pallets" or instance:FindFirstChild("Intact") then
                            palletFallbackCache[#palletFallbackCache + 1] = instance
                        end
                    end
                end
            end
        end
        return palletFallbackCache
    end

    local function getIntactPalletTarget(pallet)
        if not pallet or not pallet.Parent then return nil end
        local intact = pallet:FindFirstChild("Intact")
        if not intact then return nil end
        if intact:IsA("BasePart") then return intact end
        local children = intact:GetChildren()
        local targetPart = children[8] and children[8]:IsA("BasePart") and children[8] or nil
        if not targetPart then
            targetPart = intact:FindFirstChildWhichIsA("BasePart", true)
        end
        if not targetPart and children[1] and children[1]:IsA("BasePart") then
            targetPart = children[1]
        end
        if not targetPart then
            targetPart = pallet:FindFirstChildWhichIsA("BasePart", true)
                or (pallet:IsA("Model") and pallet.PrimaryPart)
        end
        return targetPart
    end

    local function findNearestIntactPallet(rootPosition, maxDistance, now)
        local bestPart, bestPosition, bestDistance = nil, nil, maxDistance
        for _, pallet in ipairs(getPalletCandidates(now)) do
            local targetPart = getIntactPalletTarget(pallet)
            if targetPart and targetPart.Parent then
                local position = targetPart.Position
                local distance = (rootPosition - position).Magnitude
                if distance <= bestDistance then
                    bestPart, bestPosition, bestDistance = targetPart, position, distance
                end
            end
        end
        return bestPart, bestPosition, bestDistance
    end

    local function getPalletDropRemote()
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local palletFolder = remotes and remotes:FindFirstChild("Pallet")
        local remote = palletFolder and palletFolder:FindFirstChild("PalletDropEvent")
        if remote and remote:IsA("RemoteEvent") then return remote end
        return nil
    end

    local function firePalletDrop(remote, targetPart, position, character)
        if not remote or not targetPart or not targetPart.Parent or not character then return false end
        local ok = pcall(function()
            local guid = game:GetService("HttpService"):GenerateGUID(false)

            remote:FireServer(targetPart, position, Vector3.new(0, 0, 0), guid, character)
        end)
        return ok
    end

    local function syncAutoDropPallet(enabled)
        enabled = enabled == true
        if enabled == autoDropPallet and ((enabled and palletDropConnection ~= nil) or not enabled) then return end
        autoDropPallet = enabled
        if palletDropConnection then
            palletDropConnection:Disconnect()
            palletDropConnection = nil
        end
        lastPalletCheckAt = 0
        if not enabled then return end

        palletDropConnection = RunService.Heartbeat:Connect(function()
            if unloading or not autoDropPallet then return end
            local now = os.clock()
            if now - lastPalletCheckAt < 0.2 then return end
            lastPalletCheckAt = now
            if now - lastPalletDropAt < PALLET_DROP_COOLDOWN then return end

            local character = player.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            if not root or not humanoid or humanoid.Health <= 0 then return end
            local state = character:GetAttribute("State")
            if character:GetAttribute("Knocked") == true or character:GetAttribute("IsHooked") == true
                or state == "Downed" or state == "Dead" or character:GetAttribute("isDroppingPallet") == true then
                return
            end
            local teamName = player.Team and string.lower(player.Team.Name) or ""
            if teamName:find("killer", 1, true) or character:GetAttribute("IsKiller") == true then return end

            local allowedRange = math.min(palletDropRange, PALLET_SERVER_RANGE)
            local targetPart, position = findNearestIntactPallet(root.Position, allowedRange, now)
            if not targetPart or not position then return end
            local remote = getPalletDropRemote()
            lastPalletDropAt = now
            task.spawn(function()
                local tapped = tapPalletButton()
                if tapped then task.wait(0.3) end
                if unloading or not autoDropPallet then return end
                if tapped and character:GetAttribute("isDroppingPallet") == true then return end
                if remote and targetPart.Parent then
                    firePalletDrop(remote, targetPart, position, character)
                end
            end)
        end)
    end

    local function sync()
        local function get(label, default)
            local value = controlState["Survivor|SURVIVOR GAMEPLAY|" .. label]
            if value == nil then return default end
            return value
        end
        local oldFast = fastState.Fast
        fastState.Fast = get("Always Fast Vault", false) == true
        fastState.Safety = get("Safety Vault", false) == true
        if fastState.Fast ~= oldFast then syncFastVault() end
        local speedOn = get("Speed Vault", false) == true
        local speedValue = math.clamp(tonumber(get("Vault Speed", 13)) or 13, 10, 20)
        if speedOn ~= vaultSpeedEnabled or speedValue ~= vaultSpeedValue then
            vaultSpeedEnabled, vaultSpeedValue = speedOn, speedValue
            syncVaultSpeed()
        end
        dodgeRange = math.clamp(tonumber(get("Abyss Dodge Range", 15)) or 15, 10, 70)
        syncAutoDodge(get("Auto Dodge Abyss", false) == true)
        palletDropRange = math.clamp(tonumber(get("Pallet Drop Range", 14)) or 14, 5, PALLET_SERVER_RANGE)
        syncAutoDropPallet(false)
    end

    local function destroy()
        fastState.Fast, fastState.Safety = false, false
        syncFastVault()
        vaultSpeedEnabled = false
        syncVaultSpeed()
        syncAutoDodge(false)
        syncAutoDropPallet(false)
        if vaultWindowAddedConnection then pcall(function() vaultWindowAddedConnection:Disconnect() end); vaultWindowAddedConnection = nil end
        if vaultWindowRemovingConnection then pcall(function() vaultWindowRemovingConnection:Disconnect() end); vaultWindowRemovingConnection = nil end
    end

    sync()
    return {Sync = sync, Destroy = destroy}
end)()

local SilentGun = (function()
    local LP = player
    local unloaded = false
    local State, Hooks = {}, {}
    local trackedConnections = {}
    local function track(connection)
        table.insert(trackedConnections, connection)
        return connection
    end

    local function getTOFGunPart(ch)
    	local tool = ch and ch:FindFirstChild("Twist of Fate", true)
    	if not tool then return nil end

    	local rightArm = tool:FindFirstChild("Right Arm", true)
    	if rightArm then
    		for _, name in ipairs({ "gun", "EmperorGun" }) do
    			local gun = rightArm:FindFirstChild(name)
    			if gun then
    				if gun:IsA("BasePart") then return gun end
    				local part = gun:FindFirstChildWhichIsA("BasePart", true)
    				if part then return part end
    			end
    		end
    	end

    	if tool:IsA("BasePart") then return tool end
    	return tool:FindFirstChildWhichIsA("BasePart", true)
    end

    local function getTOFLaserOrigin(ch)
    	local gunPart = getTOFGunPart(ch)
    	if not gunPart then return nil end
    	-- pakai attachment moncong kalau ada (lebih akurat daripada pusat part -> laser tidak miring ke samping)
    	local root = gunPart.Parent
    	for _, holder in ipairs({ gunPart, root }) do
    		if holder then
    			for _, d in ipairs(holder:GetDescendants()) do
    				if d:IsA("Attachment") then
    					local n = d.Name:lower()
    					if n:find("muzzle", 1, true) or n:find("barrel", 1, true) or n:find("firepoint", 1, true)
    						or n:find("shoot", 1, true) or n:find("tip", 1, true) or n:find("bullet", 1, true) then
    						return d.WorldPosition
    					end
    				end
    			end
    		end
    	end
    	return gunPart.Position
    end

    State.Motion = {}
    do
    	local M = State.Motion
    	local exp = math.exp
    	function M.Regress(list, tn, window, tau)
    		if not list then return nil end
    		local sw, sdt, sdt2, n = 0, 0, 0, 0
    		local sp, sdtp = Vector3.zero, Vector3.zero
    		for i = #list, 1, -1 do
    			local e = list[i]
    			local dt = e.t - tn
    			if dt < -window then break end
    			local w = exp(dt / tau)
    			sw = sw + w
    			sdt = sdt + w * dt
    			sdt2 = sdt2 + w * dt * dt
    			sp = sp + e.p * w
    			sdtp = sdtp + e.p * (w * dt)
    			n = n + 1
    		end
    		if n < 3 then return nil end
    		local denom = sw * sdt2 - sdt * sdt
    		if denom < 1e-9 then return nil end
    		local slope = (sdtp * sw - sp * sdt) / denom
    		local c = (sp - slope * sdt) / sw
    		return slope, c, n
    	end
    	function M.Estimate(list)
    		if not list or #list < 4 then return nil end
    		local tn = list[#list].t
    		local vS = M.Regress(list, tn, 0.14, 0.07)
    		local vL = M.Regress(list, tn, 0.40, 0.2)
    		if not vS and not vL then return nil end
    		if not vS then return vL, Vector3.zero, false end
    		if not vL then return vS, Vector3.zero, false end
    		local fs, fl = Vector3.new(vS.X, 0, vS.Z), Vector3.new(vL.X, 0, vL.Z)
    		local reversal = fl.Magnitude > 2 and fs.Magnitude > 2 and fs:Dot(fl) < 0
    		local vel = reversal and vS or (vS * 0.7 + vL * 0.3)
    		local acc = (vS - vL) / 0.12
    		if acc.Magnitude > 50 then acc = acc.Unit * 50 end
    		return vel, acc, reversal
    	end
    end

    State.AimHold = { held = false, ok = false, tried = false }
    do
    	local AH = State.AimHold
    	local old
    	AH.Install = function()
    		if AH.tried then return end
    		AH.tried = true
    		if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then return end
    		local wrapf = newcclosure or function(f) return f end
    		local ok = pcall(function()
    			old = hookmetamethod(game, "__namecall", wrapf(function(self, ...)
    				local method = getnamecallmethod()
    				if setnamecallmethod then setnamecallmethod(method) end
    				if not unloaded and method == "FireServer" and typeof(self) == "Instance" and self.Name == "AimHold" and self.ClassName == "RemoteEvent" then
    					local v = select(2, ...)
    					if type(v) == "boolean" and not AH.synthetic then AH.held = v end
    				end
    				if setnamecallmethod then setnamecallmethod(method) end
    				return old(self, ...)
    			end))
    		end)
    		AH.ok = ok and old ~= nil
    	end
    end

    State.TOFSilent = {
    	Enabled = false,
    	FOV = 120,
    	Predict = true,
    	LeadScale = 100,
    	ShowCircle = true,
    	ShowLaser = true,
    	SmartPredict = true,
    	UseSnap = true,
    	UseTravel = true,
    	WallCheck = true,
    	Windup = 0.05,
    	LineSmooth = 70,
    }

    State.SmartPredict = (function()
        local T  = State.TOFSilent
        local SP = {}

        local VD = {
            TOF_HitGainN    = 1,
            TOF_HitGainM    = 1,
            TOF_HitGainF    = 1,
            TOF_TravelK     = 0.5,
            TOF_BulletSpeed = 800,
            TOF_DelayAuto   = nil,
        }
        SP.VD = VD

        local Track   = setmetatable({}, { __mode = "k" })
        local SnapBuf = {}
        local Shot    = nil
        local LastPred, LastReal = nil, nil
        local RawMode = false
        local LastVel, LastMult, LastBase, LastVB = nil, 1, 0, 800

        function SP.Ping()
            local p = 0.08
            pcall(function() p = math.clamp(LP:GetNetworkPing(), 0, 0.35) end)
            return p
        end

        function SP.Delay()
            if tonumber(VD.TOF_DelayAuto) then
                return math.clamp(VD.TOF_DelayAuto, 0.05, 1.5)
            end
            return (tonumber(T.Windup) or 0.05) + SP.Ping() * 0.8
        end

        local function Band(d) return d < 15 and "N" or (d < 35 and "M" or "F") end
        SP.Band = Band

        function SP.ArcDisp(vel, omega, Tm)
            local N, dt = 6, Tm / 6
            local rot = CFrame.Angles(0, omega * dt, 0)
            local pos, dir = Vector3.zero, vel
            for _ = 1, N do
                pos = pos + dir * dt
                dir = rot:VectorToWorldSpace(dir)
            end
            return pos
        end

        function SP.ConfEff(S)
            if math.abs(S.omega or 0) > 0.35 then return math.max(S.conf, 0.6) end
            return S.conf
        end

        local hooked = setmetatable({}, { __mode = "k" })
        local function HookBullet(r)
            if hooked[r] then return end
            hooked[r] = true
            r.OnClientEvent:Connect(function(origin, endp, spd)
                local sh = Shot
                if not sh or sh.used or typeof(origin) ~= "Vector3" or typeof(endp) ~= "Vector3" then return end
                local dt = os.clock() - sh.t
                if dt < 0.05 or dt > 1.6 then return end
                local ch  = LP.Character
                local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
                if not hrp or (origin - hrp.Position).Magnitude > 15 then return end
                sh.used = true
                if type(spd) == "number" and spd > 5 then VD.TOF_BulletSpeed = spd end
                local cur = tonumber(VD.TOF_DelayAuto)
                VD.TOF_DelayAuto = cur and (cur + (dt - cur) * 0.3) or dt
                if sh.real and sh.aim and sh.tc and sh.vel then
                    task.delay(0.1, function()
                        local root = sh.tc:FindFirstChild("HumanoidRootPart") or sh.tc:FindFirstChild("Torso")
                        if not (root and root.Parent) then return end
                        local real, aim = sh.real, sh.aim
                        local L  = Vector3.new(aim.X - real.X, 0, aim.Z - real.Z)
                        local D  = Vector3.new(root.Position.X - real.X, 0, root.Position.Z - real.Z)
                        local vh = Vector3.new(sh.vel.X, 0, sh.vel.Z)
                        if L.Magnitude <= 2 or vh.Magnitude <= 2 or D.Magnitude < 0.5 then return end
                        if D:Dot(vh) <= 0 or D.Unit:Dot(vh.Unit) < 0.6 then return end
                        local vb = sh.vb or 200
                        local travel = (sh.d or 0) / vb
                        if T.UseTravel and travel >= 0.1 then
                            local tTrue = D:Dot(vh) / vh:Dot(vh)
                            local tUsed = tTrue / math.max(sh.mult or 1, 0.2)
                            local kTrue = (tUsed - (sh.base or 0)) / travel
                            local k = tonumber(VD.TOF_TravelK) or 0.5
                            VD.TOF_TravelK = math.clamp(k + (math.clamp(kTrue, 0, 2.5) - k) * 0.25, 0, 2.5)
                        else
                            local ratio = math.clamp(D:Dot(L) / L:Dot(L), 0, 2.5)
                            local key = "TOF_HitGain" .. (sh.band or "M")
                            local g = tonumber(VD[key]) or 1
                            VD[key] = math.clamp(g + (g * ratio - g) * 0.3, 0.3, 2)
                        end
                    end)
                end
            end)
        end

        task.spawn(function()
            local rs = game:GetService("ReplicatedStorage")
            local function try(d)
                if d.Name == "VisualizeBullet"
                   and (d:IsA("RemoteEvent") or d.ClassName == "UnreliableRemoteEvent") then
                    pcall(HookBullet, d)
                end
            end
            for _, d in ipairs(rs:GetDescendants()) do try(d) end
            rs.DescendantAdded:Connect(try)
        end)

        task.spawn(function()
            local rs = game:GetService("ReplicatedStorage")
            local r = rs:WaitForChild("Remotes", 15)
            r = r and r:WaitForChild("Mechanics", 15)
            r = r and r:WaitForChild("NetRemote", 15)
            if not r then return end
            r.OnClientEvent:Connect(function(pkt)
                if not (T.SmartPredict and T.UseSnap) then return end
                if type(pkt) ~= "table" or pkt.kind ~= "Snapshot" then return end
                local dd = pkt.data
                if type(dd) ~= "table" or type(dd.players) ~= "table" or type(dd.t) ~= "number" then return end
                local nowc = os.clock()
                for _, pe in pairs(dd.players) do
                    if type(pe) == "table" and typeof(pe.pos) == "Vector3" and type(pe.id) == "number" then
                        local e = SnapBuf[pe.id]
                        if not e then e = { s = {} }; SnapBuf[pe.id] = e end
                        local sb = e.s
                        local last = sb[#sb]
                        if not last or dd.t > last.ts then
                            if last and (pe.pos - last.pos).Magnitude / math.max(dd.t - last.ts, 0.001) > 250 then
                                e.s = {}; sb = e.s
                            end
                            sb[#sb + 1] = { ts = dd.t, pos = pe.pos, tl = nowc }
                            while #sb > 24 do table.remove(sb, 1) end
                        end
                    end
                end
            end)
        end)

        function SP.GetSnap(char)
            local pl = char and Players:GetPlayerFromCharacter(char)
            local e  = pl and SnapBuf[pl.UserId]
            if not e then return nil end
            local sb, n = e.s, #(e.s)
            if n < 3 then return nil end
            local last = sb[n]
            if os.clock() - last.tl > 0.4 then return nil end
            local function seg(t0, t1)
                local a, b
                for i = 1, n do
                    local x   = sb[i]
                    local age = last.ts - x.ts
                    if age >= t0 and age <= t1 then
                        if not a then a = x end
                        b = x
                    end
                end
                if a and b and b.ts - a.ts >= 0.07 then
                    local v = (b.pos - a.pos) / (b.ts - a.ts)
                    return Vector3.new(v.X, 0, v.Z), v.Y
                end
            end
            local w0, vy = seg(0, 0.15)
            if not w0 then return nil end
            local vNow = seg(0, 0.1)
            local vs = vNow or w0
            if vs.Magnitude < 1 then vs = Vector3.zero end
            local w1, w2 = seg(0.15, 0.3), seg(0.3, 0.45)
            local conf, omega = 1, 0
            local function turn(a, b)
                if not (a and b) or a.Magnitude < 2 or b.Magnitude < 2 then return nil end
                local phi = math.atan2(a.Z, a.X) - math.atan2(b.Z, b.X)
                if phi > math.pi then phi = phi - 2*math.pi elseif phi < -math.pi then phi = phi + 2*math.pi end
                return phi
            end
            local flips = 0
            if w0 and w1 and w0.Magnitude > 2 and w1.Magnitude > 2 and w0.Unit:Dot(w1.Unit) < 0.2 then flips = flips + 1 end
            if w1 and w2 and w1.Magnitude > 2 and w2.Magnitude > 2 and w1.Unit:Dot(w2.Unit) < 0.2 then flips = flips + 1 end
            if flips >= 2 then
                local net = seg(0, 0.45)
                vs = net or Vector3.zero
                if vs.Magnitude < 1.5 then vs = Vector3.zero end
                return { pos = last.pos, tl = last.tl, vel = vs, vy = vy or 0, conf = 0.6, omega = 0 }
            end
            local p1, p2 = turn(w1, w0), turn(w2, w1)
            if p1 and p2 and math.abs(p1) > 0.08 and math.abs(p2) > 0.08 then
                if p1 * p2 > 0 then
                    omega = math.clamp((p1 + p2) / 2 / 0.15, -8, 8)
                else
                    conf = 0.5
                end
            end
            return { pos = last.pos, tl = last.tl, vel = vs, vy = vy or 0, conf = conf, omega = omega }
        end

        function SP.SampleVel(char)
            local root = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso"))
            if not (root and root:IsA("BasePart")) then return end
            local S = Track[char]
            if not S then
                S = { s = {}, pend = {}, mAuto = 1, conf = 1, omega = 0,
                      vShort = Vector3.zero, lead = Vector3.zero, leadT = 0, lastPend = 0 }
                Track[char] = S
            end
            local now, pos = os.clock(), root.Position
            local s = S.s
            local last = s[#s]
            if last then
                if now - last.t < 0.004 then return end
                if (pos - last.pos).Magnitude / (now - last.t) > 200 then
                    S.s = {}; S.pend = {}; S.lead = Vector3.zero; s = S.s
                end
            end
            s[#s + 1] = { t = now, pos = pos }
            while #s > 2 and now - s[1].t > 0.45 do table.remove(s, 1) end

            local function seg(t0, t1)
                local a, b
                for i = 1, #s do
                    local e = s[i]
                    if e.t >= now - t1 and e.t <= now - t0 then
                        if not a then a = e end
                        b = e
                    end
                end
                if a and b and b.t - a.t >= 0.04 then
                    local v = (b.pos - a.pos) / (b.t - a.t)
                    return Vector3.new(v.X, 0, v.Z), v.Y
                end
            end
            local vs, vy = seg(0, 0.15)
            vs = vs or Vector3.zero
            S.vy = vy or 0
            if vs.Magnitude < 1 then vs = Vector3.zero end
            local vl = seg(0.15, 0.4)
            local conf = 1
            if vl and vs.Magnitude > 1 and vl.Magnitude > 1 then
                conf = math.clamp(vs.Unit:Dot(vl.Unit), 0.25, 1)
            end
            S.vShort, S.conf = vs, conf
            if vl and conf > 0.55 then
                local a = (vs - vl) / 0.2
                if a.Magnitude > 60 then a = a.Unit * 60 end
                S.acc = (S.acc or Vector3.zero) * 0.6 + a * 0.4
            else
                S.acc = (S.acc or Vector3.zero) * 0.5
            end
            if vl and vs.Magnitude > 2 and vl.Magnitude > 2 then
                local phi = math.atan2(vl.Z, vl.X) - math.atan2(vs.Z, vs.X)
                if phi > math.pi then phi = phi - 2*math.pi elseif phi < -math.pi then phi = phi + 2*math.pi end
                S.omega = S.omega * 0.5 + math.clamp(phi / 0.2, -8, 8) * 0.5
            else
                S.omega = S.omega * 0.8
            end

            S.vIn, S.stopping, S.air = nil, false, false
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then
                local md  = hum.MoveDirection
                local mdh = Vector3.new(md.X, 0, md.Z)
                if mdh.Magnitude > 0.1 then
                    if not S.hadInput then S.inT0 = now; S.holdT0 = now end
                    local dirNow = mdh.Unit
                    if S.inDir and S.inDir:Dot(dirNow) < 0.9 then S.inT0 = now end
                    S.inDir = dirNow
                    S.hadInput = true
                    local wsNow = hum.WalkSpeed
                    if wsNow > 0 and (now - (S.holdT0 or now)) > 0.15 and vs.Magnitude < 0.3 * wsNow then
                        if not S.blocked then S.blocked = true; S.blockDir = dirNow end
                    elseif wsNow > 0 and vs.Magnitude >= 0.5 * wsNow then
                        S.blocked = false
                    end
                    if vs.Magnitude > 2 then S.mdWorks = true end
                    if vs.Magnitude > 2 then
                        S.vIn = mdh.Unit * vs.Magnitude
                    elseif hum.WalkSpeed > 0 then
                        S.vIn = mdh.Unit * hum.WalkSpeed * 0.6
                    end
                else
                    S.hadInput = false
                    S.blocked, S.inDir = false, nil
                    if S.mdWorks then S.stopping = true end
                end
                local okf, fm = pcall(function() return hum.FloorMaterial end)
                S.air = okf and fm == Enum.Material.Air
            end

            local pend = S.pend
            if T.SmartPredict then
                if vs.Magnitude > 2 and conf > 0.7 and now - S.lastPend > 0.06 and #pend < 24 then
                    local tau = SP.Delay()
                    S.lastPend = now
                    pend[#pend + 1] = { due = now + tau, base = pos, vl = vs * tau }
                end
                local i = 1
                while i <= #pend do
                    local pd = pend[i]
                    if now >= pd.due then
                        local disp = pos - pd.base
                        disp = Vector3.new(disp.X, 0, disp.Z)
                        local den = pd.vl:Dot(pd.vl)
                        if den > 1 then
                            local m = math.clamp(disp:Dot(pd.vl) / den, 0, 2.5)
                            S.mAuto = S.mAuto + (m - S.mAuto) * 0.12
                        end
                        table.remove(pend, i)
                    else
                        i = i + 1
                    end
                end
            elseif #pend > 0 then
                S.pend = {}
            end
        end

        function SP.Compute(t, tc, op, d)
            LastReal, LastPred = nil, nil
            if not (T.SmartPredict and tc) then return nil end

            SP.SampleVel(tc)
            local S = Track[tc]
            if not S then return nil end

            local SN   = T.UseSnap and SP.GetSnap(tc) or nil
            local hrpR = tc:FindFirstChild("HumanoidRootPart")
            if SN and (not hrpR or (SN.pos - hrpR.Position).Magnitude > 50) then SN = nil end
            if SN then
                S.vShort, S.vy, S.omega, S.conf = SN.vel, SN.vy, SN.omega, SN.conf
            end

            local vel  = S.vShort or Vector3.zero
            local nowc = os.clock()
            if S.vIn then
                local startingUp = S.inT0 and (nowc - S.inT0) < 0.25
                local exiting = S.blocked and S.blockDir and S.vIn.Magnitude > 0.1
                    and S.vIn.Unit:Dot(S.blockDir) < 0.85
                if exiting then
                    vel = S.vIn.Unit * math.max(vel.Magnitude, S.vIn.Magnitude * 0.8)
                elseif startingUp or vel.Magnitude >= 0.5 * S.vIn.Magnitude then
                    vel = vel:Lerp(S.vIn, startingUp and 0.6 or 0.5)
                end
            elseif S.stopping then
                vel = vel * 0.3
            end

            local vy = S.vy or 0
            if not (vel.Magnitude > 1 or (S.air and math.abs(vy) > 1)) then
                S.lead  = Vector3.zero
                S.leadT = nowc
                return nil
            end

            if d < 5 then
                S.lead  = Vector3.zero
                S.leadT = nowc
                return nil
            end

            local tp = t.Position
            local mult = math.clamp(
                math.clamp(S.mAuto, 0.2, 1.8) * SP.ConfEff(S)
                    * (tonumber(VD["TOF_HitGain" .. SP.Band(d)]) or 1),
                0.3, 1.6
            )

            local base = SP.Delay()
            local vb   = math.max(tonumber(VD.TOF_BulletSpeed) or 800, 50)
            local kT   = T.UseTravel and math.clamp(tonumber(VD.TOF_TravelK) or 0.5, 0, 2.5) or 0
            local om   = S.omega or 0
            local ex, snapOff, realBase = 0, Vector3.zero, tp
            if SN then
                ex = math.clamp(os.clock() - SN.tl, 0, 0.15)
                local off = hrpR and (tp - hrpR.Position) or Vector3.zero
                realBase = SN.pos + off
                snapOff  = realBase - tp
            end

            local leadScale = math.clamp((tonumber(T.LeadScale) or 100) / 100, 0.5, 2.5)
            local humT = tc:FindFirstChildOfClass("Humanoid")
            local function leadFor(dl0)
                local dl = dl0 + ex
                local ld = vel * dl * mult
                if vel.Magnitude > 2 and S.acc and math.abs(om) <= 0.35 then
                    local u = vel.Unit
                    local aPar = S.acc:Dot(u) * 0.6
                    if math.abs(aPar) > 3 then
                        local s0 = vel.Magnitude
                        local smax = math.max(s0, ((humT and humT.WalkSpeed) or s0) * 1.15)
                        local te = aPar < 0 and math.min(dl, s0 / -aPar) or math.min(dl, (smax - s0) / aPar)
                        local disp = s0 * te + 0.5 * aPar * te * te
                        if aPar > 0 then disp = disp + smax * (dl - te) end
                        ld = u * (math.max(disp, 0) * mult)
                    end
                end
                ld = ld * leadScale
                if vel.Magnitude > 2 and math.abs(om) > 0.35 then
                    local lim = math.rad(100) / math.max(dl, 0.05)
                    local omE = math.clamp(om * 0.7, -lim, lim)
                    ld = SP.ArcDisp(vel, omE, dl) * mult
                end
                local cap = math.clamp(math.max(d * 0.6, vel.Magnitude * dl * mult * 1.2), 3, 120)
                if ld.Magnitude > cap then ld = ld.Unit * cap end
                return ld
            end

            local delay = base + kT * d / vb
            local lead  = leadFor(delay)
            if kT > 0 then
                for _ = 1, 2 do
                    delay = base + kT * (tp + lead - op).Magnitude / vb
                    lead  = leadFor(delay)
                end
            end

            local dy = 0
            if S.air then
                dy = vy * delay - 0.5 * workspace.Gravity * delay * delay
                local okr, hit = pcall(function()
                    local rp2 = RaycastParams.new()
                    rp2.FilterType = Enum.RaycastFilterType.Exclude
                    rp2.FilterDescendantsInstances = { tc, LP.Character }
                    return workspace:Raycast(tp, Vector3.new(0, -300, 0), rp2)
                end)
                if okr and hit then dy = math.max(dy, -((tp.Y - hit.Position.Y) - 1)) end
                dy = math.clamp(dy, -40, 25)
            end

            if T.WallCheck then
                local lh = Vector3.new(lead.X, 0, lead.Z)
                if lh.Magnitude > 1.5 then
                    local okw, wh = pcall(function()
                        local rp3 = RaycastParams.new()
                        rp3.FilterType = Enum.RaycastFilterType.Exclude
                        rp3.RespectCanCollide = true
                        local ex2 = { tc, LP.Character }
                        for _, pl2 in ipairs(Players:GetPlayers()) do
                            if pl2.Character then ex2[#ex2 + 1] = pl2.Character end
                        end
                        rp3.FilterDescendantsInstances = ex2
                        return workspace:Raycast(realBase, lh, rp3)
                    end)
                    if okw and wh then
                        local wd = math.max((wh.Position - realBase).Magnitude - 1.2, 0)
                        lead = lh.Unit * math.min(wd, lh.Magnitude) + Vector3.new(0, lead.Y, 0)
                    end
                end
            end

            lead = lead + snapOff
            lead = Vector3.new(lead.X, dy + snapOff.Y, lead.Z)
            LastReal = realBase
            LastVel, LastMult, LastBase, LastVB = vel, mult, base, vb

            local dt = math.clamp(nowc - S.leadT, 0, 0.2)
            S.leadT = nowc
            local sm   = math.clamp((tonumber(T.LineSmooth) or 70) / 100, 0, 1)
            local rate = 80 * (1 - sm) + 8 * sm
            S.lead = S.lead:Lerp(lead, math.clamp(dt * rate, 0.05, 1))
            local aimPos = tp + (RawMode and lead or S.lead)

            LastPred = {
                tc = tc, real = LastReal or tp, aim = aimPos, band = SP.Band(d),
                vel = LastVel, mult = LastMult, base = LastBase, d = d, vb = LastVB,
            }
            return aimPos
        end

        function SP.RecordShot()
            local lp = LastPred
            if not lp then return end
            Shot = {
                t = os.clock(), tc = lp.tc, real = lp.real, aim = lp.aim, band = lp.band,
                vel = lp.vel, mult = lp.mult, base = lp.base, d = lp.d, vb = lp.vb, used = false,
            }
        end

        function SP.SetRawMode(v) RawMode = v == true end
        SP.Track = Track

        track(RunService.Heartbeat:Connect(function()
            if unloaded or not T.SmartPredict then return end
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LP and p.Character then SP.SampleVel(p.Character) end
            end
        end))

        return SP
    end)()

    State.SilentObj = (function()
    	local T = State.TOFSilent
    	local obj = {}
    	local effects, original
    	local installing = false

    	local killerCache, killerCacheAt = nil, 0
    	local function killerChar()
    		local now = os.clock()
    		if killerCache and killerCache.Parent and now - killerCacheAt < 0.5 then return killerCache end
    		killerCacheAt = now
    		killerCache = nil
    		for _, p in ipairs(Players:GetPlayers()) do
    			if p ~= LP and p.Character then
    				local team = p.Team and string.lower(p.Team.Name) or ""
    				if string.find(team, "killer", 1, true) or p.Character:FindFirstChild("Lookscriptkiller", true) then
    					killerCache = p.Character
    					return killerCache
    				end
    			end
    		end
    		return nil
    	end

    	local function isCarrying(ch)
    		if not ch then return false end
    		if ch:GetAttribute("IsCarrying") == true or ch:GetAttribute("Carrying") == true then return true end
    		local root = ch:FindFirstChild("HumanoidRootPart")
    		if not root then return false end
    		for _, p in ipairs(Players:GetPlayers()) do
    			local sc = p.Character
    			if sc and sc ~= ch and sc:GetAttribute("IsCarried") == true then
    				local sr = sc:FindFirstChild("HumanoidRootPart")
    				if sr and (sr.Position - root.Position).Magnitude <= 14 then return true end
    			end
    		end
    		return false
    	end

    	local function targetPart(ch)
    		local pick = T.AimPart
    		if pick == "Head" then
    			local h = ch:FindFirstChild("Head")
    			if h then return h end
    		elseif pick == "HumanoidRootPart" then
    			local r = ch:FindFirstChild("HumanoidRootPart")
    			if r then return r end
    		end
    		return ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso") or ch:FindFirstChild("HumanoidRootPart")
    	end

    	local function hasTOF(ch)
    		if not ch then return false end
    		if ch:FindFirstChild("Twist of Fate") then return true end
    		local eq = string.lower(tostring(LP:GetAttribute("EquippedItem") or ""))
    		return eq:find("twist", 1, true) ~= nil or eq:find("fate", 1, true) ~= nil
    	end

    	local function muzzle(ch)
    		return getTOFLaserOrigin(ch)
    	end

    	local PROJ_SPEED = 800
    	local LEAD_MAX_TIME = 0.5
    	local LEAD_MAX_DIST = 16
    	local NEAR_START = 1
    	local NEAR_FULL = 5
    	local INTERP_DELAY = 0.05
    	local HISTORY_WINDOW = 0.12
    	local HISTORY_KEEP = 1.4
    	local VEL_CAP = 60
    	local Y_VEL_CLAMP = 14
    	local TELEPORT_STEP = 12
    	local history = setmetatable({}, { __mode = "k" })

    	local function record(part, now)
    		local list = history[part]
    		if not list then
    			list = {}
    			history[part] = list
    		end
    		local pos = part.Position
    		local last = list[#list]
    		if last and (pos - last.p).Magnitude > TELEPORT_STEP then
    			table.clear(list)
    		end
    		list[#list + 1] = { t = now, p = pos }
    		while #list > 2 and now - list[1].t > HISTORY_KEEP do
    			table.remove(list, 1)
    		end
    	end

    	local function limitVel(v)
    		v = Vector3.new(v.X, math.clamp(v.Y, -Y_VEL_CLAMP, Y_VEL_CLAMP), v.Z)
    		if v.Magnitude > VEL_CAP then v = v.Unit * VEL_CAP end
    		return v
    	end

    	local function flat(v)
    		return Vector3.new(v.X, 0, v.Z)
    	end

    	local function latencyLead()
    		local ok, ping = pcall(function() return LP:GetNetworkPing() end)
    		local rtt = (ok and type(ping) == "number" and ping > 0) and math.clamp(ping, 0.02, 0.4) or 0.08
    		return (rtt + INTERP_DELAY) * 0.8
    	end

    	track(RunService.Heartbeat:Connect(function()
    		if unloaded or not (T.Enabled and T.Predict) then return end
    		local kc = killerChar()
    		local part = kc and targetPart(kc)
    		if part then record(part, os.clock()) end
    	end))

    	local function observedVel(part)
    		local list = history[part]
    		if not list or #list < 3 then return nil end
    		if os.clock() - list[#list].t > 0.15 then return nil end
    		return State.Motion.Regress(list, list[#list].t, 0.14, 0.07)
    	end

    	local function getVelocity(part, hrp, hum)
    		local base = hrp.AssemblyLinearVelocity
    		local obs = observedVel(part)
    		if obs and obs.Magnitude > 3 and obs.Magnitude < 120 then
    			local bf = flat(base)
    			if bf.Magnitude < 1.5 or flat(obs):Dot(bf) < 0 then base = obs end
    		end
    		if hum then
    			local md = hum.MoveDirection
    			if md.Magnitude > 0.05 then
    				local intent = md * hum.WalkSpeed
    				local bf = flat(base)
    				if bf.Magnitude > 0.5 and flat(intent):Dot(bf) < 0 then base = intent end
    			end
    		end
    		return limitVel(base)
    	end

    	local VEL_CAP_S = 32
    	local lastFastVel = setmetatable({}, { __mode = "k" })
    	local function spearAim(part, from)
    		local pos = part.Position
    		local ch = part.Parent
    		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    		if not hrp then return pos end
    		local hum = ch:FindFirstChildOfClass("Humanoid")
    		local live = hrp.AssemblyLinearVelocity or Vector3.zero
    		local liveF = Vector3.new(live.X, 0, live.Z)
    		local vel = liveF
    		local obs = observedVel(part)
    		if obs then
    			local of = Vector3.new(obs.X, 0, obs.Z)
    			if of.Magnitude > 3 and of.Magnitude < 120 then
    				if liveF.Magnitude < 1.5 or of:Dot(liveF) < 0 then vel = of
    				else vel = liveF:Lerp(of, 0.5) end
    			end
    		end
    		local nowS = os.clock()
    		if vel.Magnitude < 2.5 then
    			-- Saat killer diam, stabilkan titik bidik dari sampel posisi terbaru.
    			-- Ini mengurangi goyangan kecil pada UpperTorso/Head tanpa menambah lead besar.
    			local stablePos = pos
    			local samples = history[part]
    			if samples and #samples >= 3 then
    				local sum, count = Vector3.zero, 0
    				for i = #samples, 1, -1 do
    					local sample = samples[i]
    					if nowS - sample.t > 0.12 then break end
    					sum = sum + sample.p
    					count = count + 1
    				end
    				if count >= 3 then
    					local average = sum / count
    					local correction = average - pos
    					if correction.Magnitude > 0.65 then
    						correction = correction.Unit * 0.65
    					end
    					stablePos = pos + correction
    				end
    			end

    			-- Pertahankan sedikit momentum hanya sesaat setelah killer berhenti.
    			-- Dibatasi kecil supaya tidak membidik terlalu jauh pada target yang benar-benar diam.
    			local lf = lastFastVel[part]
    			if lf then
    				local okp, pg = pcall(function() return LP:GetNetworkPing() end)
    				local halfp = (okp and type(pg) == "number" and pg > 0) and math.clamp(pg * 0.5, 0, 0.25) or 0.035
    				local D = halfp + 0.1
    				local since = nowS - lf.t
    				if since < D then
    					local rem = lf.v * (D - since) * 0.2
    					if rem.Magnitude > 2 then rem = rem.Unit * 2 end
    					return stablePos + rem
    				end
    			end
    			return stablePos
    		end
    		if vel.Magnitude > VEL_CAP_S then vel = vel.Unit * VEL_CAP_S end
    		lastFastVel[part] = { v = vel, t = nowS }
    		local dist = (pos - from).Magnitude
    		if dist < 4 then return pos end
    		local farFactor = math.clamp((dist - 40) / 120, 0, 1)
    		local ok, ping = pcall(function() return LP:GetNetworkPing() end)
    		local half = (ok and type(ping) == "number" and ping > 0) and math.clamp(ping * 0.5, 0, 0.25) or 0.035
    		local latency = half + 0.03 + 0.06 * math.clamp((dist - 40) / 160, 0, 1)
    		local leadMul = (1.4 - 0.55 * farFactor) * math.clamp((tonumber(T.LeadScale) or 100) / 100, 0.5, 2.5)
    		local speed = 800
    		local t = dist / speed
    		local off = Vector3.zero
    		for _ = 1, 3 do
    			off = vel * ((t + latency) * leadMul)
    			t = ((pos + off) - from).Magnitude / speed
    		end
    		local maxLead = math.clamp(dist * (0.6 - 0.25 * farFactor), 3, 45 - 17 * farFactor)
    		if off.Magnitude > maxLead then off = off.Unit * maxLead end
    		return pos + off
    	end

    	local lastMoveAt = setmetatable({}, { __mode = "k" })
    	local function aimPoint(part, from)
    		local pos = part.Position
    		if T.Predict then
    			local okp, res = pcall(spearAim, part, from)
    			if okp and typeof(res) == "Vector3" then return res end
    			return pos
    		end
    		if true then return pos end
    		if T.SmartPredict then
    			if not T.Predict then return pos end
    			local ch = part.Parent
    			if ch then
    				local aimPos = State.SmartPredict.Compute(part, ch, from, (pos - from).Magnitude)
    				if aimPos then return aimPos end
    			end
    			return pos
    		end
    		if not T.Predict then return pos end
    		do
    			local ch0 = part.Parent
    			local hrp0 = ch0 and ch0:FindFirstChild("HumanoidRootPart")
    			local hum0 = ch0 and ch0:FindFirstChildOfClass("Humanoid")
    			local now = os.clock()
    			local moving = false
    			if hrp0 then
    				local v1 = flat(hrp0.AssemblyLinearVelocity).Magnitude
    				local v2 = flat(getVelocity(part, hrp0, hum0)).Magnitude
    				moving = v1 > 2.5 or v2 > 2.5
    			end
    			if moving or not lastMoveAt[part] then lastMoveAt[part] = now end
    			if now - lastMoveAt[part] > 0.25 then return pos end
    		end
    		if not T.Predict then return pos end
    		local ch = part.Parent
    		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    		if not hrp then return pos end
    		local vel = hrp.AssemblyLinearVelocity
    		if vel.Magnitude < 1 then return pos end
    		local timeToHit = (pos - from).Magnitude / PROJ_SPEED
    		local predicted = pos
    		for _ = 1, 3 do
    			predicted = pos + vel * timeToHit
    			timeToHit = (predicted - from).Magnitude / PROJ_SPEED
    		end
    		return predicted
    	end

    	local function inFov(pos)
    		local cam = workspace.CurrentCamera
    		if not cam then return false end
    		local to = pos - cam.CFrame.Position
    		if to.Magnitude < 0.1 then return true end
    		local dot = math.clamp(cam.CFrame.LookVector:Dot(to.Unit), -1, 1)
    		return math.deg(math.acos(dot)) <= (tonumber(T.FOV) or 120) / 2
    	end

    	local function compute(character, ignoreFov)
    		local kc = killerChar()
    		local part = kc and targetPart(kc)
    		if not part then return nil end
    		local from = muzzle(character)
    		if not from then return nil end
    		local pos = aimPoint(part, from)
    		if not ignoreFov and not inFov(pos) then return nil end
    		local d = pos - from
    		if d.Magnitude < 0.01 then return nil end
    		return d.Unit
    	end

    	local circleGui, circleFrame, laserPart
    	local activeTool, toolConns = nil, {}
    	local isFiring, releaseUntil = false, 0
    	local lastAimDir, lastAimAt = nil, 0

    	local function clearToolConnections()
    		for _, c in ipairs(toolConns) do pcall(function() c:Disconnect() end) end
    		table.clear(toolConns)
    		activeTool = nil
    		isFiring, releaseUntil = false, 0
    	end

    	local mouseHeld = false
    	toolConns[#toolConns + 1] = track(UserInputService.InputBegan:Connect(function(input, processed)
    		if processed then return end
    		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
    			mouseHeld = true
    		end
    	end))
    	track(UserInputService.InputEnded:Connect(function(input)
    		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
    			mouseHeld = false
    			releaseUntil = tick() + 0.12
    		end
    	end))


    	local function bindActiveTool(ch)
    		local tool = ch and ch:FindFirstChild("Twist of Fate")
    		if tool == activeTool then return end
    		clearToolConnections()
    		mouseHeld = false
    		if not (tool and tool:IsA("Tool")) then return end
    		activeTool = tool
    		toolConns[#toolConns + 1] = tool.Activated:Connect(function()
    			isFiring = true
    			releaseUntil = 0
    		end)
    		toolConns[#toolConns + 1] = tool.Deactivated:Connect(function()
    			State.AimHold.held = false
    			isFiring = false
    			releaseUntil = tick() + 0.12
    		end)
    		toolConns[#toolConns + 1] = tool.Unequipped:Connect(function()
    			State.AimHold.held = false
    			isFiring = false
    			releaseUntil = 0
    		end)
    	end

    	local function ensureCircle()
    		if circleGui and circleGui.Parent then return true end
    		local parent
    		pcall(function() parent = (gethui and gethui()) or game:GetService("CoreGui") end)
    		parent = parent or LP:FindFirstChildOfClass("PlayerGui")
    		if not parent then return false end
    		local sg = Instance.new("ScreenGui")
    		sg.Name = "KINON_TOFSilentFOV"
    		sg.ResetOnSpawn = false
    		sg.IgnoreGuiInset = true
    		sg.DisplayOrder = 20
    		local f = Instance.new("Frame")
    		f.AnchorPoint = Vector2.new(0.5, 0.5)
    		f.Position = UDim2.fromScale(0.5, 0.5)
    		f.BackgroundTransparency = 1
    		f.BorderSizePixel = 0
    		f.Parent = sg
    		local corner = Instance.new("UICorner")
    		corner.CornerRadius = UDim.new(1, 0)
    		corner.Parent = f
    		local stroke = Instance.new("UIStroke")
    		stroke.Color = Color3.fromRGB(255, 255, 255)
    		stroke.Thickness = 1.5
    		stroke.Transparency = 0.2
    		stroke.Parent = f
    		local ok = pcall(function() sg.Parent = parent end)
    		if not ok then return false end
    		circleGui, circleFrame = sg, f
    		return true
    	end

    	local function circleRadius(cam)
    		local half = math.rad(math.clamp((tonumber(T.FOV) or 120) / 2, 1, 85))
    		local halfV = math.rad(cam.FieldOfView) / 2
    		local r = (cam.ViewportSize.Y / 2) * math.tan(half) / math.tan(halfV)
    		local visibleCap = math.min(cam.ViewportSize.X, cam.ViewportSize.Y) * 0.48
    		return math.clamp(r, 12, visibleCap)
    	end

    	local function hideLaser()
    		if laserPart then laserPart.Transparency = 1 end
    	end

    	local function updateLaser(from, to)
    		if not (laserPart and laserPart.Parent) then
    			local p = Instance.new("Part")
    			p.Name = "KINON_TOFSilentLaser"
    			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
    			p.Material = Enum.Material.Neon
    			p.Color = Color3.fromRGB(255, 60, 60)
    			p.Transparency = 1
    			p.Parent = workspace
    			laserPart = p
    		end
    		local dist = (to - from).Magnitude
    		if dist < 0.5 then return hideLaser() end
    		local thick = math.clamp(dist * 0.0015, 0.12, 0.3)
    		laserPart.Size = Vector3.new(thick, thick, dist)
    		laserPart.CFrame = CFrame.new((from + to) / 2, to)
    		laserPart.Transparency = 0
    	end

    	-- Laser visual menunjuk ke posisi aktual part badan yang dipilih.
    	-- Prediksi tembakan tetap dihitung terpisah oleh compute()/aimPoint().
    	local function drawAimLaser(from, targetPosition)
    		if typeof(targetPosition) ~= "Vector3" then
    			return hideLaser()
    		end
    		updateLaser(from, targetPosition)
    	end

    	local renderBindName = "KINON_TOFSilentLaser_" .. tostring(LP.UserId)
    	pcall(function() RunService:UnbindFromRenderStep(renderBindName) end)
    	RunService:BindToRenderStep(renderBindName, Enum.RenderPriority.Last.Value, function()
    		local active = T.Enabled and not unloaded
    		local cam = workspace.CurrentCamera
    		if active and T.ShowCircle and cam and ensureCircle() then
    			circleGui.Enabled = true
    			local r = circleRadius(cam)
    			circleFrame.Size = UDim2.fromOffset(r * 2, r * 2)
    		elseif circleGui then
    			circleGui.Enabled = false
    		end

    		if not active or not T.ShowLaser then return hideLaser() end
    		local ch = LP.Character
    		bindActiveTool(ch)
    		if not hasTOF(ch) then State.AimHold.held = false; return hideLaser() end
    		if State.AimHold.ok and not State.AimHold.held then return hideLaser() end
    		local from = muzzle(ch)
    		if not from then return hideLaser() end
    		-- Hindari aimPoint()/spearAim() untuk laser karena keduanya menghasilkan lead.
    		-- Beam berakhir tepat di part badan yang dipilih melalui Target Body.
    		local targetCharacter = killerChar()
    		local selectedPart = targetCharacter and targetPart(targetCharacter)
    		if not (selectedPart and selectedPart.Parent) then
    			return hideLaser()
    		end
    		pcall(drawAimLaser, from, selectedPart.Position)
    	end)

    	local function restore()
    		if effects and original then
    			pcall(function() effects.aimDirection = original end)
    		end
    	end

    	local function install()
    		if original or installing then return end
    		installing = true
    		task.spawn(function()
    			local ok = pcall(function()
    				local rs = game:GetService("ReplicatedStorage")
    				local m = rs:WaitForChild("Modules", 10):WaitForChild("Items", 10):WaitForChild("TwistOfFate", 10):WaitForChild("TwistoffateEffects", 10)
    				local e = require(m)
    				local orig = e.aimDirection
    				if type(orig) ~= "function" then error("no aimDirection") end
    				e.aimDirection = function(character, camCF)
    					if unloaded or not T.Enabled then return orig(character, camCF) end
    					if T.SmartPredict then State.SmartPredict.SetRawMode(true) end
    					local good, dir = pcall(compute, character)
    					if T.SmartPredict then State.SmartPredict.SetRawMode(false) end
    					if good and dir then
    						lastAimDir, lastAimAt = dir, tick()
    						if T.SmartPredict then State.SmartPredict.RecordShot() end
    						return dir
    					end
    					local res = orig(character, camCF)
    					if typeof(res) == "Vector3" then lastAimDir, lastAimAt = res, tick() end
    					return res
    				end
    				effects, original = e, orig
    			end)
    			installing = false
    			if ok and unloaded then restore() end
    		end)
    	end

    	function obj:Refresh()
    		if T.Enabled then State.AimHold.Install(); install() end
    	end

    	function obj:Destroy()
    		T.Enabled = false
    		pcall(function() RunService:UnbindFromRenderStep(renderBindName) end)
    		clearToolConnections()
    		mouseHeld = false
    		restore()
    		if circleGui then pcall(function() circleGui:Destroy() end) end
    		if laserPart then pcall(function() laserPart:Destroy() end) end
    	end

    	return obj
    end)()


    local T = State.TOFSilent
    local function sync()
        local function get(label, default)
            local value = controlState["Survivor|SILENT AIM GUN|" .. label]
            if value == nil then return default end
            return value
        end
        T.Enabled = get("Silent Aim Gun", false) == true
        T.AimPart = tostring(get("Target Body", "UpperTorso"))
        T.FOV = math.clamp(tonumber(get("FOV Size", 120)) or 120, 10, 360)
        T.Predict = get("Predict", get("Predict Movement", true)) == true
        T.LeadScale = math.clamp(tonumber(get("Prediction Strength", 100)) or 100, 50, 250)
        T.ShowCircle = get("Show FOV Circle", true) == true
        T.ShowLaser = get("Show Laser", true) == true
        State.SilentObj:Refresh()
    end

    local function destroy()
        unloaded = true
        T.Enabled = false
        pcall(function() State.SilentObj:Destroy() end)
        for _, connection in ipairs(trackedConnections) do
            pcall(function() connection:Disconnect() end)
        end
        table.clear(trackedConnections)
    end

    return {Sync = sync, Destroy = destroy}
end)()

local SilentButcher = (function()
    -- Port of Kinon's SilentChain [Butcher] into Edge Hub.
    local LP = player
    local Teams = game:GetService("Teams")
    local CollectionService = game:GetService("CollectionService")
    local S = {
        Enabled = false,
        Range = 50,
        Speed = 140,
        PredMultiplier = 1.0,
        Prediction = true,
        Highlight = true,
        AimHeightOffset = 0.5,
        HookOk = false,
    }

    local disposed = false
    local history = setmetatable({}, { __mode = "k" })
    local HISTORY_WINDOW, HISTORY_KEEP = 0.15, 0.4
    local MAX_SPEED, TELEPORT_STEP = 50, 12
    local installWarned = false

    local targetHighlight = Instance.new("Highlight")
    targetHighlight.Name = "EdgeHubButcherTargetHighlight"
    targetHighlight.FillColor = Color3.fromRGB(190, 40, 45)
    targetHighlight.OutlineColor = Color3.fromRGB(255, 95, 95)
    targetHighlight.FillTransparency = 0.88
    targetHighlight.OutlineTransparency = 0.12
    targetHighlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    targetHighlight.Enabled = false

    local function hideHighlight()
        targetHighlight.Enabled = false
        targetHighlight.Adornee = nil
        targetHighlight.Parent = nil
    end

    local function setHighlight(char)
        if not S.Enabled or not S.Highlight or not char or not char.Parent then
            hideHighlight()
            return
        end
        targetHighlight.Adornee = char
        targetHighlight.Parent = char
        targetHighlight.Enabled = true
    end

    local function recordPosition(hrp, now)
        local list = history[hrp]
        if not list then
            list = {}
            history[hrp] = list
        end
        local pos = hrp.Position
        local last = list[#list]
        if last and (pos - last.p).Magnitude > TELEPORT_STEP then
            table.clear(list)
        end
        list[#list + 1] = { t = now, p = pos }
        while #list > 2 and now - list[1].t > HISTORY_KEEP do
            table.remove(list, 1)
        end
    end

    local function clampFlat(v)
        local flat = Vector3.new(v.X, 0, v.Z)
        if flat.Magnitude > MAX_SPEED then
            flat = flat.Unit * MAX_SPEED
        end
        return flat
    end

    local function getVelocity(hrp)
        if not hrp then return Vector3.zero end
        local list = history[hrp]
        if list and #list >= 2 then
            local newest = list[#list]
            local oldest = newest
            for i = #list - 1, 1, -1 do
                if newest.t - list[i].t <= HISTORY_WINDOW then
                    oldest = list[i]
                else
                    break
                end
            end
            local dt = newest.t - oldest.t
            if dt > 0.02 then
                return clampFlat((newest.p - oldest.p) / dt)
            end
        end
        return clampFlat(hrp.AssemblyLinearVelocity or hrp.Velocity or Vector3.zero)
    end

    local function getPing()
        local ok, ping = pcall(function() return LP:GetNetworkPing() end)
        if ok and type(ping) == "number" then
            return math.clamp(ping, 0, 0.3)
        end
        return 0
    end

    local function solveLead(origin, aimPoint, velocity)
        local speed = math.max(tonumber(S.Speed) or 140, 1)
        local ping = getPing()
        local travelTime = (aimPoint - origin).Magnitude / speed
        local lead = Vector3.zero
        for _ = 1, 3 do
            lead = velocity * (math.min(travelTime, 0.8) + ping) * (tonumber(S.PredMultiplier) or 1)
            travelTime = ((aimPoint + lead) - origin).Magnitude / speed
        end
        return lead
    end

    local function canLatch(char)
        if not char or not char.Parent then return false end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return false end
        if char:GetAttribute("Knocked") then return false end
        if char:GetAttribute("IsHooked") or char:GetAttribute("IsCarried") or char:GetAttribute("IsCarrying") then return false end
        if char:GetAttribute("Trapped") then return false end
        return true
    end

    local KILLER_WORDS = { "killer", "murderer", "hunter", "assassin", "slasher", "psycho", "enemy" }
    local function isSurvivor(plr)
        if plr == LP then return false end
        local team = plr.Team
        if team then
            local name = string.lower(tostring(team.Name))
            for _, word in ipairs(KILLER_WORDS) do
                if name:find(word, 1, true) then return false end
            end
            return true
        end
        return #Teams:GetTeams() > 0
    end

    local function getTarget()
        local myChar = LP.Character
        if not myChar then return nil end
        local myRoot = myChar:FindFirstChild("HumanoidRootPart")
        if not myRoot then return nil end

        local bestTarget, bestDist = nil, math.clamp(tonumber(S.Range) or 50, 10, 50)
        local function check(char)
            if not char or char == myChar or not canLatch(char) then return end
            local root = char:FindFirstChild("HumanoidRootPart")
            if not root then return end
            local distance = (root.Position - myRoot.Position).Magnitude
            if distance <= bestDist then
                bestDist = distance
                bestTarget = root
            end
        end

        for _, plr in ipairs(Players:GetPlayers()) do
            if isSurvivor(plr) then check(plr.Character) end
        end
        for _, bot in ipairs(CollectionService:GetTagged("SurvivorBot")) do
            check(bot)
        end
        return bestTarget
    end

    local heartbeatConn = RunService.Heartbeat:Connect(function()
        if disposed or not S.Enabled then return end
        local now = os.clock()
        for _, plr in ipairs(Players:GetPlayers()) do
            if isSurvivor(plr) then
                local char = plr.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                if root then recordPosition(root, now) end
            end
        end
        for _, bot in ipairs(CollectionService:GetTagged("SurvivorBot")) do
            local root = bot:FindFirstChild("HumanoidRootPart")
            if root then recordPosition(root, now) end
        end
    end)

    local renderConn = RunService.RenderStepped:Connect(function()
        if disposed or not S.Enabled or not S.Highlight then
            hideHighlight()
            return
        end
        local target = getTarget()
        local char = target and target.Parent
        if char then
            setHighlight(char)
        else
            hideHighlight()
        end
    end)

    local function redirect(args)
        local target = getTarget()
        if not target then return false end

        local char = LP.Character
        local head = char and char:FindFirstChild("Head")
        if not head then return false end

        local origin = head.Position
        local aimPoint = target.Position + Vector3.new(0, tonumber(S.AimHeightOffset) or 0.5, 0)
        if S.Prediction and (tonumber(S.PredMultiplier) or 0) > 0 then
            aimPoint = aimPoint + solveLead(origin, aimPoint, getVelocity(target))
        end

        local directionVector = aimPoint - origin
        if directionVector.Magnitude < 0.001 then return false end
        local direction = directionVector.Unit

        if typeof(args[1]) == "Vector3" then
            args[1] = direction
            return true
        end
        if type(args[3]) == "table" then
            if typeof(args[3].Origin) == "Vector3" then
                args[3].Origin = origin
            end
            if typeof(args[3].Direction) == "Vector3" then
                args[3].Direction = direction
                return true
            end
        end
        return false
    end

    local function passthrough(old, self, method, ...)
        if type(setnamecallmethod) == "function" and method ~= "" then
            pcall(setnamecallmethod, method)
        end
        return old(self, ...)
    end

    local function namecallHandler(old, self, ...)
        local okMethod, method = pcall(getnamecallmethod)
        if not okMethod or type(method) ~= "string" then method = "" end
        if disposed or not S.Enabled or (method ~= "FireServer" and method ~= "fireServer") then
            return passthrough(old, self, method, ...)
        end

        if typeof(self) ~= "Instance" or not self:IsA("RemoteEvent") or self.Name ~= "ChainThrow" then
            return passthrough(old, self, method, ...)
        end

        local args = table.pack(...)
        local ok, changed = pcall(redirect, args)
        if ok and changed then
            return passthrough(old, self, method, table.unpack(args, 1, args.n))
        end
        return passthrough(old, self, method, ...)
    end

    -- Stable bridge: one namecall hook survives Edge Hub reloads; the handler is replaced.
    local bridge = runtimeEnvironment.EdgeHubButcherNamecallBridge
    if type(bridge) ~= "table" or bridge.Installed ~= true then
        bridge = { Handler = nil, Installed = false }
        if type(hookmetamethod) == "function" and type(getnamecallmethod) == "function" then
            local originalNamecall
            local wrap = newcclosure or function(callback) return callback end
            local hookOK, hookedOriginal = pcall(function()
                return hookmetamethod(game, "__namecall", wrap(function(self, ...)
                    local handler = bridge.Handler
                    if type(handler) == "function" and type(originalNamecall) == "function" then
                        local packed = table.pack(pcall(handler, originalNamecall, self, ...))
                        if packed[1] then
                            return table.unpack(packed, 2, packed.n)
                        end
                    end
                    local method = ""
                    pcall(function() method = getnamecallmethod() end)
                    if type(setnamecallmethod) == "function" and method ~= "" then
                        pcall(setnamecallmethod, method)
                    end
                    if type(originalNamecall) == "function" then
                        return originalNamecall(self, ...)
                    end
                    return nil
                end))
            end)
            if hookOK and type(hookedOriginal) == "function" then
                originalNamecall = hookedOriginal
                bridge.OldNamecall = hookedOriginal
                bridge.Installed = true
            end
        end
        runtimeEnvironment.EdgeHubButcherNamecallBridge = bridge
    end

    function S.Install()
        bridge.Handler = namecallHandler
        S.HookOk = bridge.Installed == true
        return S.HookOk
    end

    function S.Sync()
        local function get(label, default)
            local value = controlState["Killer|SILENT AIM BUTCHER|" .. label]
            if value == nil then return default end
            return value
        end
        S.Enabled = get("Silent Aim Butcher", false) == true
        S.Prediction = get("Prediction", true) == true
        S.Highlight = get("Target Highlight", true) == true
        S.Range = math.clamp(tonumber(get("Chain Range", 50)) or 50, 10, 50)
        S.Speed = math.clamp(tonumber(get("Chain Speed", 140)) or 140, 80, 250)
        S.PredMultiplier = math.clamp(tonumber(get("Prediction Strength (%)", 100)) or 100, 0, 150) / 100
        S.AimHeightOffset = math.clamp(tonumber(get("Aim Height (x0.1)", 5)) or 5, -30, 50) / 10
        if S.Enabled and not S.HookOk then
            local installed = S.Install()
            if not installed and not installWarned then
                installWarned = true
                warn("[Edge Hub] Silent Aim Butcher requires hookmetamethod support in this executor.")
            end
        end
        if not S.Enabled then hideHighlight() end
    end

    function S.Destroy()
        disposed = true
        S.Enabled = false
        if bridge.Handler == namecallHandler then bridge.Handler = nil end
        hideHighlight()
        if heartbeatConn then heartbeatConn:Disconnect(); heartbeatConn = nil end
        if renderConn then renderConn:Disconnect(); renderConn = nil end
        pcall(function() targetHighlight:Destroy() end)
        table.clear(history)
    end

    return S
end)()

local KillerGameplay = (function()
    local LP = player
    local Gui = gui
    local unloaded = false
    local State = {
        Utilities = {AutoStalkRange = 150, PalletBreakMult = 5, DashRadius = 50, AimRadius = 50},
        UtilityHandlers = {}
    }

    State.IsKillerNow = function()
        local char = LP.Character
        if not char then return false end
        local team = LP.Team and string.lower(tostring(LP.Team.Name)) or ""
        if team:find("survivor", 1, true) then return false end
        if team:find("killer", 1, true) then return true end
        if char:GetAttribute("IsKiller") == true then return true end
        local morph = char:GetAttribute("MorphedKiller")
        return morph ~= nil and morph ~= false and string.lower(tostring(morph)) ~= "none" and tostring(morph) ~= ""
    end

    do
    	local U = State.Utilities
    	local DASH_ANIM = "rbxassetid://98163597193511"
    	local flags = { dash = false, aim = false }
    	local conn, charConn, animConn, guiConn
    	local dashActive = false
    	local attackInput, attackAt, tapUntil = nil, 0, 0
    	local animAimUntil = 0
    	local ABYS_SLASH_ID = "100014992013740"
    	local abysCache, abysCacheAt = false, 0
    	local dashTarget, aimTarget
    	local guiHooked = false

    	local function isSurvivor(p)
    		local t = p and p.Team and p.Team.Name
    		return t ~= nil and string.find(string.lower(t), "survivor", 1, true) ~= nil
    	end

    	local function myRoot()
    		local c = LP.Character
    		return c and c:FindFirstChild("HumanoidRootPart")
    	end

    	local function hooked(ch)
    		return ch:GetAttribute("IsHooked") == true or ch:GetAttribute("State") == "Hooked"
    	end

    	local function closestWithin(radius)
    		local root = myRoot()
    		if not root then return nil end
    		local best, bestDist = nil, radius
    		for _, plr in ipairs(Players:GetPlayers()) do
    			if plr ~= LP and isSurvivor(plr) and plr.Character then
    				local hum = plr.Character:FindFirstChildOfClass("Humanoid")
    				local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
    				if hum and hrp and hum.Health > 30 and not hooked(plr.Character)
    					and plr.Character:GetAttribute("IsCarried") ~= true and plr.Character:GetAttribute("Knocked") ~= true then
    					local d = (hrp.Position - root.Position).Magnitude
    					if d <= bestDist then best, bestDist = hrp, d end
    				end
    			end
    		end
    		return best
    	end

    	local function targetValid(part, radius)
    		if not part or not part.Parent then return false end
    		local ch = part.Parent
    		local hum = ch:FindFirstChildOfClass("Humanoid")
    		local root = myRoot()
    		if not hum or not root or hum.Health <= 30 or hooked(ch) then return false end
    		if ch:GetAttribute("IsCarried") == true or ch:GetAttribute("Knocked") == true then return false end
    		return (part.Position - root.Position).Magnitude <= radius
    	end

    	local function isBreaking(inst)
    		if not inst then return false end
    		local ok, attrs = pcall(function() return inst:GetAttributes() end)
    		if not ok or type(attrs) ~= "table" then return false end
    		for k, v in pairs(attrs) do
    			local n = string.lower(tostring(k))
    			if (n == "isbreak" or n == "isbreaking") and v then return true end
    		end
    		return false
    	end

    	local ACTION_ATTR = { "vault", "mantle", "window", "pallet", "break", "kick", "hook", "carry", "pickup", "grab",
    		"drop", "generator", "damage", "sabotage", "interact", "stun", "wipe", "slide", "busy" }
    	local function killerBusyAttr(char)
    		local okA, attrs = pcall(function() return char:GetAttributes() end)
    		if not okA or type(attrs) ~= "table" then return false end
    		for name, value in pairs(attrs) do
    			local active = value == true or (type(value) == "string" and value ~= "" and value ~= "None" and value ~= "none")
    			if active then
    				local n = string.lower(tostring(name))
    				if not (n:find("^can") or n:find("^has") or n:find("^allow") or n:find("^is.*able$")) then
    					for _, w in ipairs(ACTION_ATTR) do
    						if n:find(w, 1, true) then return true end
    					end
    				end
    			end
    		end
    		return false
    	end

    	local function lockBlocked(cam)
    		if cam.CameraType ~= Enum.CameraType.Custom then return true end
    		local mc = LP.Character
    		local root = mc and mc:FindFirstChild("HumanoidRootPart")
    		local hum = mc and mc:FindFirstChildOfClass("Humanoid")
    		if not root or not hum or hum.Health <= 0 then return true end
    		if mc:GetAttribute("IsCarrying") == true or mc:GetAttribute("Carrying") == true then return true end
    		if isBreaking(mc) or isBreaking(LP) then return true end
    		if killerBusyAttr(mc) then return true end
    		for _, plr in ipairs(Players:GetPlayers()) do
    			local ch = plr ~= LP and plr.Character
    			if ch and ch:GetAttribute("IsCarried") == true then
    				local hrp = ch:FindFirstChild("HumanoidRootPart")
    				if hrp and (hrp.Position - root.Position).Magnitude <= 25 then return true end
    			end
    		end
    		return false
    	end

    	local function isAbysswalker()
    		local now = os.clock()
    		if now - abysCacheAt < 0.5 then return abysCache end
    		abysCacheAt = now
    		local function chk(v)
    			return v ~= nil and string.find(string.lower(tostring(v)), "abyss", 1, true) ~= nil
    		end
    		local res = false
    		local c = LP.Character
    		if chk(LP:GetAttribute("SelectedKiller")) or (c and (chk(c:GetAttribute("SelectedKiller")) or chk(c.Name))) then
    			res = true
    		else
    			local sv = LP:FindFirstChild("SelectedKiller")
    			if sv then pcall(function() res = chk(sv.Value) end) end
    		end
    		abysCache = res
    		return res
    	end

    	local function isAimAttackAnim(id)
    		if id == ABYS_SLASH_ID then return true end
    		if not isAbysswalker() then return false end
    		local ids = _G.KinonKillerAttackIds
    		local opt = _G.KinonOptionalAttackAnims
    		if ids and ids[id] then return true end
    		if opt and opt[id] then return true end
    		return false
    	end

    	local function hookDashChar(char)
    		task.spawn(function()
    			local hum = char:WaitForChild("Humanoid", 5)
    			local animator = hum and hum:WaitForChild("Animator", 5)
    			if not animator or unloaded then return end
    			if animConn then animConn:Disconnect() end
    			animConn = animator.AnimationPlayed:Connect(function(track)
    				local id = track.Animation and track.Animation.AnimationId
    				if id == DASH_ANIM and flags.dash then
    					dashActive = true
    					track.Stopped:Connect(function() dashActive = false end)
    					task.delay(1.5, function() dashActive = false end)
    				end
    				if flags.aim and id and State.IsKillerNow() then
    					local num = tostring(id):match("%d+")
    					if num and isAimAttackAnim(num) then
    						local len = 0
    						pcall(function() len = track.Length or 0 end)
    						local dur = math.clamp(len > 0 and len * 0.7 or 0.7, 0.35, 1.1)
    						local untilAt = os.clock() + dur
    						animAimUntil = untilAt
    						track.Stopped:Connect(function()
    							if animAimUntil == untilAt then animAimUntil = os.clock() + 0.05 end
    						end)
    					end
    				end
    			end)
    		end)
    	end

    	local function hookAttackButton(obj)
    		if not obj:IsA("GuiButton") then return end
    		if obj:IsDescendantOf(Gui) then return end
    		if obj:FindFirstAncestor("Survivor-mob") or obj:FindFirstAncestor("Survivor") then return end
    		local n = string.lower(obj.Name)
    		if string.find(n, "attack", 1, true) or string.find(n, "hit", 1, true)
    			or string.find(n, "slash", 1, true) or string.find(n, "swing", 1, true) then
    			obj.InputBegan:Connect(function(input)
    				if not State.IsKillerNow() then return end
    				if input.UserInputType == Enum.UserInputType.Touch
    					or input.UserInputType == Enum.UserInputType.MouseButton1 then
    					attackInput, attackAt = input, os.clock()
    				end
    			end)
    			obj.TouchTap:Connect(function() if State.IsKillerNow() then tapUntil = os.clock() + 0.25 end end)
    		end
    	end

    	local function attackHeld()
    		if attackInput then
    			local st = attackInput.UserInputState
    			if st == Enum.UserInputState.End or st == Enum.UserInputState.Cancel or os.clock() - attackAt > 0.9 then
    				attackInput = nil
    			else
    				return true
    			end
    		end
    		return os.clock() < tapUntil
    	end

    	local function step()
    		if unloaded then return end
    		local cam = workspace.CurrentCamera
    		if not cam then return end
    		local blocked = lockBlocked(cam)
    		if flags.dash and dashActive and not blocked and State.IsKillerNow() then
    			local radius = tonumber(U.DashRadius) or 50
    			if not targetValid(dashTarget, radius * 1.3) then dashTarget = closestWithin(radius) end
    			if dashTarget then cam.CFrame = CFrame.new(cam.CFrame.Position, dashTarget.Position) end
    		else
    			dashTarget = nil
    		end
    		local mc = LP.Character
    		if mc and (mc:GetAttribute("spearmode") == true or mc:GetAttribute("VeilSpearEquipped") == true) then
    			U.SpearUntil = os.clock() + 0.4
    		end
    		local spearBlock = os.clock() < (U.SpearUntil or 0)
    		local aimTrig = os.clock() < animAimUntil
    		if not aimTrig and not isAbysswalker() then aimTrig = attackHeld() end
    		if flags.aim and not spearBlock and not blocked and State.IsKillerNow() and aimTrig then
    			local radius = tonumber(U.AimRadius) or 50
    			if not targetValid(aimTarget, radius * 1.3) then aimTarget = closestWithin(radius) end
    			if aimTarget then cam.CFrame = CFrame.new(cam.CFrame.Position, aimTarget.Position) end
    		else
    			aimTarget = nil
    		end
    	end

    	local function sync()
    		local need = flags.dash or flags.aim
    		if need and not conn then
    			conn = RunService.RenderStepped:Connect(function() pcall(step) end)
    			if LP.Character then hookDashChar(LP.Character) end
    			charConn = LP.CharacterAdded:Connect(hookDashChar)
    			if not guiHooked then
    				guiHooked = true
    				task.spawn(function()
    					local pg = LP:WaitForChild("PlayerGui", 10)
    					if not pg then return end
    					for _, d in ipairs(pg:GetDescendants()) do pcall(hookAttackButton, d) end
    					guiConn = pg.DescendantAdded:Connect(function(d) pcall(hookAttackButton, d) end)
    				end)
    			end
    		elseif not need and conn then
    			conn:Disconnect(); conn = nil
    			if charConn then charConn:Disconnect(); charConn = nil end
    			if animConn then animConn:Disconnect(); animConn = nil end
    			if guiConn then guiConn:Disconnect(); guiConn = nil end
    			guiHooked = false
    			dashActive, dashTarget, aimTarget = false, nil, nil
    		end
    	end

    	do

    		local breakConn
    		local origAttrs = {}
    		local BREAK_ATTRS = { "breakspeed", "PalletBreakSpeed", "InteractSpeed", "ActionSpeed" }
    		local PALLET_WORDS = { "pallet", "break", "kick" }
    		local OTHER_WORDS = { "heal", "repair", "generator", "gen", "damage", "vault", "window", "unhook", "hook", "gate", "carry", "pickup", "grab", "sabotage", "stalk" }
    		local genCache, genCacheAt = {}, 0
    		local function nearGenerator(char)
    			local root = char and char:FindFirstChild("HumanoidRootPart")
    			if not root then return false end
    			if os.clock() - genCacheAt > 3 then
    				genCacheAt = os.clock()
    				genCache = {}
    				pcall(function()
    					for _, d in ipairs(workspace:GetDescendants()) do
    						if d:IsA("Model") and string.lower(d.Name) == "generator" then
    							genCache[#genCache + 1] = d
    						end
    					end
    				end)
    			end
    			for _, g in ipairs(genCache) do
    				if g.Parent then
    					local ok, pos = pcall(function() return g:GetPivot().Position end)
    					if ok and pos and (pos - root.Position).Magnitude <= 9 then return true end
    				end
    			end
    			return false
    		end
    		local palletCache, palletCacheAt = {}, 0
    		local function nearPallet(char)
    			local root = char and char:FindFirstChild("HumanoidRootPart")
    			if not root then return false end
    			if os.clock() - palletCacheAt > 3 then
    				palletCacheAt = os.clock()
    				palletCache = {}
    				pcall(function()
    					for _, d in ipairs(workspace:GetDescendants()) do
    						if (d.Name == "Pallet" or d.Name == "Palletwrong") and (d:IsA("Model") or d:IsA("BasePart")) then
    							palletCache[#palletCache + 1] = d
    						end
    					end
    				end)
    			end
    			for _, p in ipairs(palletCache) do
    				if p.Parent then
    					local ok, pos = pcall(function() return p:GetPivot().Position end)
    					if ok and pos and (pos - root.Position).Magnitude <= 10 then return true end
    				end
    			end
    			return false
    		end
    		local lastDbg
    		local function dbg(...)
    			local msg = table.concat({ ... }, " ")
    			if msg == lastDbg then return end
    			lastDbg = msg
    		end

    		local function isPalletAction(actionStr)
    			if not actionStr or actionStr == "" then return false end
    			local lower = string.lower(tostring(actionStr))
    			for _, w in ipairs(PALLET_WORDS) do
    				if lower:find(w, 1, true) then return true end
    			end
    			return false
    		end

    		local function hasPalletAnim(animator)
    			if not animator then return false end
    			local ok, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
    			if not ok or not tracks then return false end
    			for _, track in ipairs(tracks) do
    				if track.Animation then
    					local n = string.lower(track.Animation.Name or "")
    					for _, w in ipairs(PALLET_WORDS) do
    						if n:find(w, 1, true) then return true end
    					end
    				end
    			end
    			return false
    		end

    		local function restoreAttrs()
    			if next(origAttrs) == nil then return end
    			local char = LP.Character
    			if char then
    				for _, name in ipairs(BREAK_ATTRS) do
    					if origAttrs[name] ~= nil then
    						local v = origAttrs[name]
    						pcall(function() char:SetAttribute(name, v ~= false and v or nil) end)
    					end
    				end
    			end
    			table.clear(origAttrs)
    		end

    		State.UtilityHandlers.FastBreakPalletK = function(on)
    			if breakConn then breakConn:Disconnect(); breakConn = nil end
    			if not on then
    				restoreAttrs()
    				return
    			end
    			breakConn = RunService.Heartbeat:Connect(function()
    				local char = LP.Character
    				if not char then return end

    				local teamName = LP.Team and string.lower(LP.Team.Name) or ""
    				local isKiller = (char:GetAttribute("IsKiller") == true or teamName:find("killer", 1, true) ~= nil)
    					and not teamName:find("survivor", 1, true)
    				if not isKiller then
    					if next(origAttrs) ~= nil then table.clear(origAttrs) end
    					return
    				end

    				local ci = char:FindFirstChild("CheckInterractable")
    				local action = ci and (ci:GetAttribute("action") or ci:GetAttribute("Action"))
    				local actionLower = action and string.lower(tostring(action)) or ""
    				local actionIsPallet = isPalletAction(action)
    				if actionIsPallet then
    					for _, w in ipairs(OTHER_WORDS) do
    						if actionLower:find(w, 1, true) then actionIsPallet = false; break end
    					end
    				end

    				local hum = char:FindFirstChildOfClass("Humanoid")
    				local animator = hum and hum:FindFirstChildOfClass("Animator")
    				local animIsPallet = hasPalletAnim(animator)

    				local otherAction = false
    				if actionLower ~= "" and not actionIsPallet then
    					for _, w in ipairs(OTHER_WORDS) do
    						if actionLower:find(w, 1, true) then otherAction = true; break end
    					end
    				end
    				if otherAction then
    					dbg("skip: action =", actionLower)
    					restoreAttrs()
    					return
    				end

    				local shouldBoost = actionIsPallet or animIsPallet
    				if not shouldBoost then
    					local isImmobile = char:GetAttribute("Immobile") or char:GetAttribute("immobile")
    					if isImmobile and (animIsPallet or nearPallet(char)) then
    						shouldBoost = true
    					end
    				end
    				if shouldBoost and (not nearPallet(char) or (nearGenerator(char) and not animIsPallet and not actionIsPallet)) then
    					shouldBoost = false
    				end

    				if not shouldBoost then
    					dbg("idle | action =", actionLower)
    					restoreAttrs()
    					return
    				end

    				dbg("BOOST | action =", actionLower, "| anim =", tostring(animIsPallet), "| immobile =", tostring(char:GetAttribute("Immobile") or char:GetAttribute("immobile") or false))
    				local mult = math.clamp(tonumber(U.PalletBreakMult) or 5, 1, 20)
    				pcall(function()
    					for _, name in ipairs(BREAK_ATTRS) do
    						if origAttrs[name] == nil then
    							local cur = char:GetAttribute(name)
    							origAttrs[name] = cur == nil and false or cur
    						end
    						char:SetAttribute(name, mult)
    					end
    				end)

    				if animator then
    					for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
    						if track.Animation then
    							local n = string.lower(track.Animation.Name or "")
    							for _, w in ipairs(PALLET_WORDS) do
    								if n:find(w, 1, true) then track:AdjustSpeed(mult); break end
    							end
    						end
    					end
    				end
    			end)
    		end
    	end

    	State.UtilityHandlers.DashLockK = function(on)
    		flags.dash = on == true
    		if not flags.dash then dashActive = false end
    		sync()
    	end
    	State.UtilityHandlers.AimlockAttackK = function(on)
    		flags.aim = on == true
    		if not flags.aim then aimTarget, attackInput, tapUntil, animAimUntil = nil, nil, 0, 0 end
    		sync()
    	end
    end


    do
    	local ReplicatedStorage = game:GetService("ReplicatedStorage")
    	local stalkConn
    	local function stalkRemote()
    		local r = ReplicatedStorage:FindFirstChild("Remotes")
    		local k = r and r:FindFirstChild("Killers")
    		local st = k and k:FindFirstChild("Stalker")
    		return st and st:FindFirstChild("StartStalking")
    	end
    	local function closestSurvivor(range)
    		local root = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    		if not root then return nil end
    		local best, bestDist = nil, range
    		for _, plr in ipairs(Players:GetPlayers()) do
    			if plr ~= LP and plr.Character and plr.Team and string.find(string.lower(plr.Team.Name), "survivor", 1, true) then
    				local hum = plr.Character:FindFirstChildOfClass("Humanoid")
    				local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
    				if hum and hrp and hum.Health > 30 then
    					local dist = (hrp.Position - root.Position).Magnitude
    					if dist <= bestDist then best, bestDist = plr, dist end
    				end
    			end
    		end
    		return best
    	end
    	State.UtilityHandlers.AutoStalkK = function(on)
    		if stalkConn then stalkConn:Disconnect(); stalkConn = nil end
    		if not on then return end
    		local last = 0
    		stalkConn = RunService.Heartbeat:Connect(function()
    			local now = os.clock()
    			if now - last < 0.3 then return end
    			last = now
    			if not State.IsKillerNow() then return end
    			local range = math.clamp(tonumber(State.Utilities.AutoStalkRange) or 150, 20, 500)
    			local target = closestSurvivor(range)
    			if not target then return end
    			local remote = stalkRemote()
    			if remote then pcall(function() remote:FireServer(target) end) end
    		end)
    	end
    end


    local U = State.Utilities
    local applied = {}
    local PREFIX = "Killer|KILLER GAMEPLAY|"

    local function get(label, default)
        local value = controlState[PREFIX .. label]
        if value == nil then return default end
        return value
    end

    local function apply(name, want)
        if applied[name] == want then return end
        applied[name] = want
        local handler = State.UtilityHandlers[name]
        if handler then pcall(handler, want) end
    end

    local function sync()
        U.DashRadius = math.clamp(tonumber(get("Dash Lock Radius", 50)) or 50, 20, 150)
        U.AimRadius = math.clamp(tonumber(get("Aimlock Radius", 50)) or 50, 20, 150)
        U.PalletBreakMult = math.clamp(tonumber(get("Fast Break Pallet Speed", 5)) or 5, 1, 20)
        U.AutoStalkRange = math.clamp(tonumber(get("Auto Stalk Range", 150)) or 150, 20, 500)
        apply("AimlockAttackK", get("Aimlock Attack", false) == true)
        apply("DashLockK", get("Dash Lock", false) == true)
        apply("FastBreakPalletK", get("Fast Break Pallet", false) == true)
        apply("AutoStalkK", get("Auto Stalk (Myers)", false) == true)
    end

    local function destroy()
        unloaded = true
        for name, handler in pairs(State.UtilityHandlers) do
            applied[name] = false
            pcall(handler, false)
        end
    end

    return {Sync = sync, Destroy = destroy}
end)()

local function withColor(controlItem, colorLabel, colorDefault)
    controlItem.colorLabel = colorLabel
    controlItem.colorDefault = colorDefault
    return controlItem
end

local pages = {
    ["Information"] = {
        left = {
            {title = "ABOUT", items = {
                item("Script", "info", "Edge Hub"),
                item("Version", "info", "v1.8.0"),
                item("Interface", "info", "Custom UI"),
                item("Tabs", "info", function() return #navItems end)
            }},
            {title = "PLAYER", items = {
                item("Display Name", "info", function() return nameHidden and HIDDEN_TEXT or player.DisplayName end),
                item("Username", "info", function() return nameHidden and ("@" .. HIDDEN_TEXT) or ("@" .. player.Name) end),
                item("User ID", "info", function() return nameHidden and HIDDEN_TEXT or player.UserId end),
                item("Account Age", "info", function() return player.AccountAge .. " days" end),
                item("Membership", "info", function()
                    return player.MembershipType == Enum.MembershipType.Premium and "Member" or "Free"
                end)
            }},
            {title = "SESSION", items = {
                item("Running", "info", function() return formatClock(os.clock() - executedAt) end),
                item("FPS", "info", function() return liveFps end),
                item("Ping", "info", function() return getPing() end)
            }},
            {title = "ENVIRONMENT", items = {
                item("Executor", "info", getExecutorName()),
                item("Device", "info", getDeviceName())
            }},
        },
        right = {
            {title = "LIVE STATS", items = {
                item("Total Executions", "info", function() return Live.total end),
                item("Live Players", "info", function() return Live.online end),
                item("Top Executor", "info", function() return Live.topExecutor end),
                item("Executor Sessions", "info", function() return Live.topExecutorN end),
                item("Updated", "info", function() return Live.updated end),
                liveChartItem
            }},
            {title = "SERVER", items = {
                item("Game", "info", function() return gameName end),
                item("Place ID", "info", function() return game.PlaceId end),
                item("Players", "info", function() return #Players:GetPlayers() .. " / " .. Players.MaxPlayers end),
                item("Job ID", "info", function()
                    return game.JobId ~= "" and string.sub(game.JobId, 1, 8) or "Studio"
                end),
                item("Server Age", "info", function()
                    local ok, age = pcall(function() return workspace.DistributedGameTime end)
                    return ok and formatClock(age) or "-"
                end)
            }},
            {title = "SERVER TOOLS", items = {
                actionGroup("Copy", {
                    {id = "copyPlace", label = "Place ID", icon = "copy"},
                    {id = "copyJob", label = "Server ID", icon = "copy"},
                    {id = "copyJoin", label = "Script", icon = "copy"}
                }, 3),
                joinInputItem,
                actionGroup("Join", {
                    {id = "joinServer", label = "Join", icon = "log-in"},
                    {id = "rejoin", label = "Rejoin", icon = "refresh-cw"},
                    {id = "serverHop", label = "Server Hop", icon = "shuffle"}
                }, 3)
            }},
            {title = "STATUS", items = {
                item("UI Status", "info", function() return main.Visible and "Ready" or "Hidden" end),
                item("Active Config", "info", function() return selectedConfig end),
                item("Auto Save", "info", function()
                    return onOff(controlState["Config|PREFERENCES & TOOLS|Auto Save"] == true)
                end)
            }}
        }
    },
    ["Survivor"] = {
        left = {
            {title = "AUTO PARRY", items = {
                item("Auto Parry", "toggle", false),
                item("Parry Trigger", "dropdown", "Tap Button", nil, nil, {"Tap Button", "Remote"}),
                item("Legit Parry", "toggle", false),
                item("Face Sensitivity", "slider", 6, 0, 10),
                item("Skip Parry", "multidrop", {}, nil, nil, AutoParry.SkipOptions),
                (function()
                    local showRange = item("Show Range", "toggle", false)
                    showRange.colorLabel = "Range Color"
                    showRange.colorDefault = "FFFFFF"
                    return showRange
                end)(),
                item("Range", "slider", 14, 5, 35),
                item("Show Floating Shortcut", "toggle", false)
            }},
            {title = "AUTO SKILL CHECK", items = {
                item("Auto Skill Check Generator", "toggle", false),
                item("Generator Mode", "dropdown", "Legit", nil, nil, {"Legit", "Normal", "Instant"}),
                item("Auto Skill Check Beartrap", "toggle", false),
                item("Beartrap Mode", "dropdown", "Legit", nil, nil, {"Legit", "Instant"})
            }}
        },
        right = {
            {title = "SURVIVOR GAMEPLAY", items = {
                item("Always Fast Vault", "toggle", false),
                item("Safety Vault", "toggle", false),
                item("Speed Vault", "toggle", false),
                item("Vault Speed", "slider", 13, 10, 20),
                item("Auto Dodge Abyss", "toggle", false),
                item("Abyss Dodge Range", "slider", 15, 10, 70),

            }},
            {title = "SILENT AIM GUN", items = {
                item("Silent Aim Gun", "toggle", false),
                item("Target Body", "dropdown", "UpperTorso", nil, nil, {"Head", "UpperTorso", "HumanoidRootPart"}),
                item("FOV Size", "slider", 120, 10, 360),
                item("Predict", "toggle", true),
                item("Prediction Strength", "slider", 100, 50, 250),
                item("Show FOV Circle", "toggle", true),
                item("Show Laser", "toggle", true)
            }}
        }
    },
    ["Killer"] = {
        left = {
            {title = "SILENT AIM VEIL / SPEAR", items = {
                item("Silent Aim", "toggle", false),
                item("Predict", "toggle", true),
                item("Target Body", "dropdown", "Auto", nil, nil, {"Auto", "Head", "UpperTorso", "Torso", "HumanoidRootPart"}),
                item("Show FOV", "toggle", false),
                item("FOV Limit", "toggle", true),
                item("FOV Size", "slider", 240, 40, 600),
                item("Spear Speed", "slider", 180, 60, 350),
                item("Tracer Target", "toggle", true),
                item("Target Circle", "toggle", true),
                item("Highlight Target", "toggle", true)
            }},
            {title = "SILENT AIM BUTCHER", items = {
                item("Silent Aim Butcher", "toggle", false),
                item("Prediction", "toggle", true),
                item("Target Highlight", "toggle", true),
                item("Chain Range", "slider", 50, 10, 50),
                item("Chain Speed", "slider", 140, 80, 250),
                item("Prediction Strength (%)", "slider", 100, 0, 150),
                item("Aim Height (x0.1)", "slider", 5, -30, 50)
            }}
        },
        right = {
            {title = "KILLER GAMEPLAY", items = {
                item("Aimlock Attack", "toggle", false),
                item("Aimlock Radius", "slider", 50, 20, 150),
                item("Dash Lock", "toggle", false),
                item("Dash Lock Radius", "slider", 50, 20, 150),
                item("Fast Break Pallet", "toggle", false),
                item("Fast Break Pallet Speed", "slider", 5, 1, 20),
                item("Auto Stalk (Myers)", "toggle", false),
                item("Auto Stalk Range", "slider", 150, 20, 500)
            }}
        }
    },
    ["Visual"] = {
        left = {
            {title = "PLAYER ESP", items = {
                withColor(item("Show Survivors", "toggle", PlayerESP.Defaults.showPlayer), "Survivor Color", PlayerESP.Defaults.playerColor),
                withColor(item("Show Killer", "toggle", PlayerESP.Defaults.showKiller), "Killer Color", PlayerESP.Defaults.killerColor),
                item("Highlight", "toggle", PlayerESP.Defaults.hlFill),
                item("Outline", "toggle", PlayerESP.Defaults.hlOutline),
                item("Show Name", "toggle", PlayerESP.Defaults.showName),
                item("Show Distance", "toggle", PlayerESP.Defaults.showDist),
                item("Show Status", "toggle", PlayerESP.Defaults.showStatus),
                item("Show Item", "toggle", PlayerESP.Defaults.showItem),
                item("Hook Counter", "toggle", PlayerESP.Defaults.hookCount)
            }},
            {title = "CAMERA", items = {
                item("Unlimited Zoom", "toggle", false),
                item("Custom FOV", "toggle", false),
                item("Camera Stiffness", "toggle", false),
                item("Stretch", "toggle", false),
                item("Max Zoom", "slider", 1000, 50, 2000),
                item("FOV", "slider", 70, 30, 120),
                item("Stiffness", "slider", 3, 1, 10),
                item("Stretch Level", "slider", 5, 1, 10)
            }}
        },
        right = {
            {title = "WORLD ESP", items = {
                withColor(item("Generator", "toggle", false), "Generator Color", "FFFF00"),
                item("Generator Info", "toggle", false),
                withColor(item("Pallet", "toggle", false), "Pallet Color", "FF8000"),
                withColor(item("Window", "toggle", false), "Window Color", "00C8FF"),
                withColor(item("Hook", "toggle", false), "Hook Color", "FF69B4"),
                withColor(item("Gate", "toggle", false), "Gate Color", "00FFFF"),
                withColor(item("SCP", "toggle", false), "SCP Color", "FF00FF"),
                item("SCP Slow Only", "toggle", false),
                withColor(item("Bear Trap", "toggle", false), "Bear Trap Color", "FFFFFF"),
                item("Bear Trap Distance", "toggle", false),
                item("Hide Trap Text", "toggle", false),
                item("Highlight ESP", "toggle", true),
                item("Outline ESP", "toggle", true)
            }},
            {title = "WORLD", items = {
                item("Fullbright", "toggle", false),
                item("Custom Daytime", "toggle", false),
                item("Daytime", "slider", 14, 0, 24),
                withColor(item("Custom Fog", "toggle", false), "Fog Color", "CDD7E6"),
                item("Fog Start", "slider", 40, 0, 20000),
                item("Fog End", "slider", 300, 1, 50000),
                item("No Fog", "toggle", false),
                item("No Shadow", "toggle", false),
                item("Clean Sky", "toggle", false),
                item("Low Texture", "toggle", false),
                item("Remove Tree", "toggle", false)
            }}
        }
    },
    ["Config"] = {
        left = {
            {title = "CONFIG MANAGER", items = {
                tileGroup("Saved Configs", "configs", 2),
                configNameItem,
                actionGroup("Config Actions", {
                    {id = "save", label = "Save", icon = "save"},
                    {id = "load", label = "Load", icon = "folder-open"},
                    {id = "delete", label = "Delete", icon = "trash-2", danger = true}
                }, 3)
            }}
        },
        right = {
            {title = "SELECTED CONFIG", items = {
                item("Name", "info", function() return selectedConfig end),
                item("Storage", "info", function() return configHelpers.storage(selectedConfig) end),
                item("Saved Configs", "info", function() return configHelpers.count() end)
            }},
            {title = "PREFERENCES & TOOLS", items = {
                item("Auto Save", "toggle", false),
                actionGroup("Tools", {
                    {id = "reset", label = "Reset All", icon = "rotate-ccw"},
                    {id = "unload", label = "Unload UI", icon = "power", danger = true}
                }, 2)
            }}
        }
    }
}

local HttpService = game:GetService("HttpService")
local CONFIG_FOLDER = "AmbientPremiumUI/configs"
local memoryConfigs = {}
local autoSaveToken = 0
local toastLabel

local function notify(message)
    if not gui or not gui.Parent then return end
    if toastLabel then toastLabel:Destroy() end
    toastLabel = make("TextLabel", {
        Name = "StatusToast",
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -18, 0, 76),
        Size = UDim2.fromOffset(290, 38),
        BackgroundColor3 = Color3.fromRGB(28, 29, 33),
        BorderSizePixel = 0,
        Text = tostring(message),
        TextColor3 = C.Text,
        Font = Enum.Font.Gotham,
        TextSize = 13,
        ZIndex = 100,
        TextWrapped = true
    }, main)
    corner(toastLabel, 9)
    stroke(toastLabel, Color3.fromRGB(85, 87, 95), 1, 0)
    task.delay(2.4, function()
        if toastLabel and toastLabel.Parent then toastLabel:Destroy() end
        toastLabel = nil
    end)
end

local function safeConfigName(name)
    name = tostring(name or ""):gsub("[^%w%-%_ ]", ""):gsub("%s+", "_")
    name = name:sub(1, 32)
    if name == "" then return nil end
    return name
end

local function ensureConfigFolder()
    if type(isfolder) ~= "function" then return false end
    pcall(function()
        if not isfolder("AmbientPremiumUI") and type(makefolder) == "function" then
            makefolder("AmbientPremiumUI")
        end
        if not isfolder(CONFIG_FOLDER) and type(makefolder) == "function" then
            makefolder(CONFIG_FOLDER)
        end
    end)
    local ok, exists = pcall(function() return isfolder(CONFIG_FOLDER) end)
    return ok and exists == true
end

local function configPath(name)
    return CONFIG_FOLDER .. "/" .. name .. ".json"
end

local function listConfigNames()
    local found = {}
    local seen = {}
    if type(listfiles) == "function" then
        pcall(function()
            if ensureConfigFolder() then
                for _, filePath in ipairs(listfiles(CONFIG_FOLDER)) do
                    local fileName = tostring(filePath):match("([^/\\]+)%.json$")
                    if fileName and not seen[fileName] then
                        seen[fileName] = true
                        table.insert(found, fileName)
                    end
                end
            end
        end)
    end
    for name in pairs(memoryConfigs) do
        if not seen[name] then
            seen[name] = true
            table.insert(found, name)
        end
    end
    table.sort(found)
    return found
end

configHelpers.storage = function(name)
    if not name then return "-" end
    if type(isfile) == "function" then
        local ok, exists = pcall(function() return isfile(configPath(name)) end)
        if ok and exists then return "File" end
    end
    if memoryConfigs[name] then return "Session" end
    return "Not saved"
end

configHelpers.count = function()
    return #listConfigNames()
end

tileSources.configs = function()
    return listConfigNames()
end

local function setControl(key, value)
    controlState[key] = value
    AutoParry.Sync()
    PlayerESP.Sync()
    WorldESP.Sync()
    SkillBot.Sync()
    SilentSpear.Sync()
    WorldSettings.Sync()
    SurvivorGameplay.Sync()
    CameraSettings.Sync()
    SilentGun.Sync()
    SilentButcher.Sync()
    KillerGameplay.Sync()
    if controlState["Config|PREFERENCES & TOOLS|Auto Save"] == true then
        autoSaveToken += 1
        local token = autoSaveToken
        task.delay(0.9, function()
            if token == autoSaveToken then
                local name = safeConfigName(selectedConfig or configName)
                if name then
                    local snapshot = HttpService:JSONDecode(HttpService:JSONEncode(controlState))
                    local data = {version = "1.5.0", controls = snapshot}
                    memoryConfigs[name] = data
                    if type(writefile) == "function" and ensureConfigFolder() then
                        pcall(function() writefile(configPath(name), HttpService:JSONEncode(data)) end)
                    end
                end
            end
        end)
    end
end

onAutoParryFloatingClick = function()
    local key = "Survivor|AUTO PARRY|Auto Parry"
    setControl(key, controlState[key] ~= true)
end

local function saveConfig(name)
    name = safeConfigName(name or configName)
    if not name then notify("Enter a valid config name") return false end
    controlState["Config|CONFIG MANAGER|Config Name"] = name
    local snapshot = HttpService:JSONDecode(HttpService:JSONEncode(controlState))
    local data = {version = "1.5.0", controls = snapshot}
    memoryConfigs[name] = data
    configName = name
    if type(writefile) == "function" and ensureConfigFolder() then
        local ok, err = pcall(function()
            writefile(configPath(name), HttpService:JSONEncode(data))
        end)
        if not ok then notify("Failed to save config: " .. tostring(err)) return false end
        return true
    end
    return false
end

local function loadConfig(name)
    name = safeConfigName(name or selectedConfig)
    if not name then notify("Select a config first") return false end
    local data = memoryConfigs[name]
    if type(readfile) == "function" then
        pcall(function()
            if ensureConfigFolder() then
                if type(isfile) ~= "function" or isfile(configPath(name)) then
                    data = HttpService:JSONDecode(readfile(configPath(name)))
                end
            end
        end)
    end
    if type(data) ~= "table" or type(data.controls) ~= "table" then
        notify("Config not found: " .. name)
        return false
    end
    controlState = HttpService:JSONDecode(HttpService:JSONEncode(data.controls))
    AutoParry.Sync()
    PlayerESP.Sync()
    WorldESP.Sync()
    SkillBot.Sync()
    SilentSpear.Sync()
    WorldSettings.Sync()
    SurvivorGameplay.Sync()
    CameraSettings.Sync()
    SilentGun.Sync()
    SilentButcher.Sync()
    KillerGameplay.Sync()
    selectedConfig, configName = name, name
    controlState["Config|CONFIG MANAGER|Config Name"] = name
    if updateFileLabel then updateFileLabel() end
    renderPage()
    return true
end

local function deleteConfig(name)
    name = safeConfigName(name or selectedConfig)
    if not name then return end
    memoryConfigs[name] = nil
    if type(delfile) == "function" then
        pcall(function()
            if type(isfile) == "function" and isfile(configPath(name)) then delfile(configPath(name)) end
        end)
    end
    if selectedConfig == name then
        selectedConfig = nil
    end
    if updateFileLabel then updateFileLabel() end
    controlState["Config|CONFIG MANAGER|Config Name"] = configName
    renderPage()
end

local function resetAllFeatures()
    local wasAutoSave = controlState["Config|PREFERENCES & TOOLS|Auto Save"] == true
    controlState = {}
    controlState["Config|PREFERENCES & TOOLS|Auto Save"] = wasAutoSave
    AutoParry.Sync()
    PlayerESP.Sync()
    WorldESP.Sync()
    SkillBot.Sync()
    SilentSpear.Sync()
    WorldSettings.Sync()
    SurvivorGameplay.Sync()
    CameraSettings.Sync()
    SilentGun.Sync()
    SilentButcher.Sync()
    KillerGameplay.Sync()
    renderPage()
    if wasAutoSave then saveConfig(selectedConfig) end
end

local activePopupCleanup = nil
local function closePopup()
    if activePopupCleanup then
        local cleanup = activePopupCleanup
        activePopupCleanup = nil
        pcall(cleanup)
    end
    if activePopup then
        activePopup:Destroy()
        activePopup = nil
    end
end

local function toMainSpace(absPosition)
    return (absPosition - main.AbsolutePosition) / scale.Scale
end

local function showDropdown(anchor, options, onSelect, current, title, multi)
    closePopup()
    if not anchor or not anchor.Parent then return end
    local mainSize = main.AbsoluteSize / scale.Scale
    local anchorPos = toMainSpace(anchor.AbsolutePosition)
    local anchorSize = anchor.AbsoluteSize / scale.Scale
    local count = #options
    if count == 0 then return end

    local ROW, GAP, HEADER, PAD, MAX_VISIBLE = 42, 4, 46, 8, 6
    local MIN_HEIGHT = HEADER + ROW + PAD + 6

    local widest = 0
    for _, option in ipairs(options) do
        local ok, size = pcall(function()
            return TextService:GetTextSize(tostring(option), 15, Enum.Font.Gotham, Vector2.new(1000, 100))
        end)
        if ok and size.X > widest then widest = size.X end
    end
    local width = math.clamp(widest + 96, math.max(200, anchorSize.X + 24), 320)
    width = math.min(width, mainSize.X - 20)

    local visibleRows = math.min(count, MAX_VISIBLE)
    local contentHeight = count * ROW + (count - 1) * GAP
    local listHeight = visibleRows * ROW + (visibleRows - 1) * GAP
    local fullHeight = HEADER + listHeight + PAD + 6

    local x = math.clamp(anchorPos.X + anchorSize.X - width, 10, math.max(10, mainSize.X - width - 10))
    local below = anchorPos.Y + anchorSize.Y + 6
    local openUp = false
    if below + fullHeight > mainSize.Y - 10 then
        local spaceBelow = mainSize.Y - 10 - below
        local spaceAbove = anchorPos.Y - 6 - 10
        if spaceAbove >= fullHeight or spaceAbove > spaceBelow then
            openUp = true
            fullHeight = math.max(MIN_HEIGHT, math.min(fullHeight, spaceAbove))
        else
            fullHeight = math.max(MIN_HEIGHT, math.min(fullHeight, spaceBelow))
        end
        listHeight = fullHeight - HEADER - PAD - 6
    end
    local scrollable = contentHeight > listHeight + 0.5

    local holder = make("Frame", {
        Name = "DropdownHolder",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 178
    }, main)
    local backdrop = make("TextButton", {
        Name = "Backdrop",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 178
    }, holder)
    backdrop.MouseButton1Click:Connect(closePopup)
    TweenService:Create(backdrop, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        BackgroundTransparency = 0.8
    }):Play()

    local popup = make("Frame", {
        Name = "DropdownPopup",
        AnchorPoint = Vector2.new(0, openUp and 1 or 0),
        Position = UDim2.fromOffset(x, openUp and (anchorPos.Y - 6) or below),
        Size = UDim2.fromOffset(width, 0),
        BackgroundColor3 = Color3.fromRGB(24, 24, 28),
        BackgroundTransparency = 0.04,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 180
    }, holder)
    corner(popup, 14)
    stroke(popup, GLASS_LINE, 1.1, 0.78)
    activePopup = holder
    TweenService:Create(popup, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
        Size = UDim2.fromOffset(width, fullHeight)
    }):Play()

    label(popup, string.upper(tostring(title or "Select option")), 12, UDim2.fromOffset(18, 0), UDim2.new(1, -36, 0, HEADER - 2), Enum.Font.GothamBold, C.Muted)
    make("Frame", {
        Position = UDim2.new(0, 14, 0, HEADER - 2),
        Size = UDim2.new(1, -28, 0, 1),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 0.9,
        BorderSizePixel = 0,
        ZIndex = 181
    }, popup)

    local scroll = make("ScrollingFrame", {
        Name = "Options",
        Position = UDim2.fromOffset(8, HEADER),
        Size = UDim2.new(1, -16, 0, listHeight),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = scrollable and 3 or 0,
        ScrollBarImageColor3 = C.Muted,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ZIndex = 181
    }, popup)
    make("UIListLayout", {
        Padding = UDim.new(0, GAP),
        SortOrder = Enum.SortOrder.LayoutOrder
    }, scroll)
    if scrollable then
        make("UIPadding", {PaddingRight = UDim.new(0, 6)}, scroll)
    end

    local SEL_BG, HOVER_BG = Color3.fromRGB(58, 58, 66), Color3.fromRGB(46, 46, 53)
    local selectedValue = current
    local selectedSet = {}
    if multi and type(current) == "table" then
        for key, on in pairs(current) do
            if on then selectedSet[tostring(key)] = true end
        end
    end
    local tiles = {}
    local selectedIndex = 1

    local function isSelected(option)
        if multi then
            return selectedSet[tostring(option)] == true
        end
        return selectedValue ~= nil and tostring(option) == tostring(selectedValue)
    end
    local function styleTile(tile, hovered)
        local selected = isSelected(tile.option)
        tile.button.BackgroundColor3 = selected and SEL_BG or HOVER_BG
        tile.button.BackgroundTransparency = selected and 0 or (hovered and 0.25 or 1)
        tile.text.TextColor3 = selected and C.White or C.Text
        tile.text.Font = selected and Enum.Font.GothamMedium or Enum.Font.Gotham
        tile.accent.Visible = selected
        tile.check.Visible = selected
    end

    for index, option in ipairs(options) do
        local button = make("TextButton", {
            Name = "Option_" .. tostring(option),
            Size = UDim2.new(1, 0, 0, ROW),
            BackgroundColor3 = HOVER_BG,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            LayoutOrder = index,
            ZIndex = 182
        }, scroll)
        corner(button, 10)
        local accent = make("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.fromOffset(3, 18),
            BackgroundColor3 = C.White,
            BorderSizePixel = 0,
            ZIndex = 183
        }, button)
        corner(accent, 2)
        local text = label(button, tostring(option), 15, UDim2.fromOffset(16, 0), UDim2.new(1, -54, 1, 0), Enum.Font.Gotham, C.Text)
        local check = lucideIcon(button, "check", 16, UDim2.new(1, -14, 0.5, 0), C.White, Vector2.new(1, 0.5))
        local tile = {button = button, accent = accent, text = text, check = check, option = option}
        table.insert(tiles, tile)
        if isSelected(option) then selectedIndex = index end
        styleTile(tile, false)
        button.MouseEnter:Connect(function() styleTile(tile, true) end)
        button.MouseLeave:Connect(function() styleTile(tile, false) end)
        button.MouseButton1Click:Connect(function()
            if multi then
                local name = tostring(option)
                selectedSet[name] = (not selectedSet[name]) or nil
                local copy = {}
                for key in pairs(selectedSet) do copy[key] = true end
                onSelect(copy)
                for _, other in ipairs(tiles) do
                    styleTile(other, other == tile)
                end
                return
            end
            selectedValue = option
            onSelect(option)
            for _, other in ipairs(tiles) do
                styleTile(other, false)
            end

            task.delay(0.12, function()
                if activePopup == holder then
                    closePopup()
                end
            end)
        end)
    end

    if scrollable then
        task.delay(0.03, function()
            if scroll.Parent then
                scroll.CanvasPosition = Vector2.new(0, math.max(0, (selectedIndex - 1) * (ROW + GAP) - ROW))
            end
        end)
    end
end

local function showColorPicker(anchor, startColor, onChange, title)
    closePopup()
    if not anchor or not anchor.Parent then return end
    local mainSize = main.AbsoluteSize / scale.Scale
    local anchorPos = toMainSpace(anchor.AbsolutePosition)
    local anchorSize = anchor.AbsoluteSize / scale.Scale

    local WIDTH, PADX = 232, 16
    local INNER = WIDTH - PADX * 2
    local SV_Y, SV_H = 54, 120
    local HUE_Y, HUE_H = SV_Y + SV_H + 14, 14
    local PRE_Y, PRE_H = HUE_Y + HUE_H + 16, 22
    local HEIGHT = PRE_Y + PRE_H + 16

    local x = math.clamp(anchorPos.X + anchorSize.X - WIDTH, 10, math.max(10, mainSize.X - WIDTH - 10))
    local y = anchorPos.Y + anchorSize.Y + 6
    local openUp = false
    if y + HEIGHT > mainSize.Y - 10 then
        if anchorPos.Y - 6 - HEIGHT >= 10 then
            openUp = true
        else
            y = math.max(10, mainSize.Y - HEIGHT - 10)
        end
    end

    local holder = make("Frame", {
        Name = "ColorPickerHolder",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 178
    }, main)
    local backdrop = make("TextButton", {
        Name = "Backdrop",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 178
    }, holder)
    backdrop.MouseButton1Click:Connect(closePopup)
    TweenService:Create(backdrop, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        BackgroundTransparency = 0.8
    }):Play()

    local popup = make("Frame", {
        Name = "ColorPickerPopup",
        AnchorPoint = Vector2.new(0, openUp and 1 or 0),
        Position = UDim2.fromOffset(x, openUp and (anchorPos.Y - 6) or y),
        Size = UDim2.fromOffset(WIDTH, 0),
        BackgroundColor3 = Color3.fromRGB(24, 24, 28),
        BackgroundTransparency = 0.04,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 180
    }, holder)
    corner(popup, 14)
    stroke(popup, GLASS_LINE, 1.1, 0.78)
    activePopup = holder
    TweenService:Create(popup, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
        Size = UDim2.fromOffset(WIDTH, HEIGHT)
    }):Play()

    label(popup, string.upper(tostring(title or "Color")), 12, UDim2.fromOffset(18, 0), UDim2.new(1, -150, 0, 44), Enum.Font.GothamBold, C.Muted)
    local preview = make("Frame", {
        Position = UDim2.new(1, -(PADX + 22), 0, 11),
        Size = UDim2.fromOffset(22, 22),
        BackgroundColor3 = startColor,
        BorderSizePixel = 0,
        ZIndex = 182
    }, popup)
    corner(preview, 7)
    stroke(preview, GLASS_LINE, 1, 0.6)
    local hexLabel = label(popup, "", 12, UDim2.new(1, -(PADX + 22 + 8 + 72), 0, 0), UDim2.fromOffset(72, 44), Enum.Font.GothamMedium, C.Muted, Enum.TextXAlignment.Right)
    make("Frame", {
        Position = UDim2.new(0, 14, 0, 44),
        Size = UDim2.new(1, -28, 0, 1),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 0.9,
        BorderSizePixel = 0,
        ZIndex = 181
    }, popup)

    local sv = make("Frame", {
        Position = UDim2.fromOffset(PADX, SV_Y),
        Size = UDim2.fromOffset(INNER, SV_H),
        BackgroundColor3 = Color3.new(1, 0, 0),
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 182
    }, popup)
    corner(sv, 8)
    local whiteLayer = make("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ZIndex = 183
    }, sv)
    corner(whiteLayer, 8)
    make("UIGradient", {
        Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})
    }, whiteLayer)
    local blackLayer = make("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BorderSizePixel = 0,
        ZIndex = 184
    }, sv)
    corner(blackLayer, 8)
    make("UIGradient", {
        Rotation = 90,
        Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)})
    }, blackLayer)
    local svKnob = make("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(16, 16),
        BackgroundColor3 = startColor,
        BorderSizePixel = 0,
        ZIndex = 186
    }, sv)
    corner(svKnob, 8)
    stroke(svKnob, Color3.new(1, 1, 1), 2, 0)
    local svHit = make("TextButton", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 187
    }, sv)

    local hue = make("Frame", {
        Position = UDim2.fromOffset(PADX, HUE_Y),
        Size = UDim2.fromOffset(INNER, HUE_H),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ZIndex = 182
    }, popup)
    corner(hue, 7)
    make("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
            ColorSequenceKeypoint.new(1 / 6, Color3.fromRGB(255, 255, 0)),
            ColorSequenceKeypoint.new(2 / 6, Color3.fromRGB(0, 255, 0)),
            ColorSequenceKeypoint.new(3 / 6, Color3.fromRGB(0, 255, 255)),
            ColorSequenceKeypoint.new(4 / 6, Color3.fromRGB(0, 0, 255)),
            ColorSequenceKeypoint.new(5 / 6, Color3.fromRGB(255, 0, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0))
        })
    }, hue)
    local hueKnob = make("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(8, HUE_H + 6),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ZIndex = 184
    }, hue)
    corner(hueKnob, 4)
    stroke(hueKnob, Color3.fromRGB(20, 20, 24), 1.2, 0.2)
    local hueHit = make("TextButton", {
        Position = UDim2.fromOffset(-4, -6),
        Size = UDim2.new(1, 8, 1, 12),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 187
    }, hue)

    local h, s, v = startColor:ToHSV()
    local function apply(fire)
        local color = Color3.fromHSV(h, s, v)
        sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        svKnob.Position = UDim2.fromScale(s, 1 - v)
        svKnob.BackgroundColor3 = color
        hueKnob.Position = UDim2.fromScale(h, 0.5)
        preview.BackgroundColor3 = color
        hexLabel.Text = "#" .. colorToHex(color)
        if fire then onChange(color) end
    end

    local presets = {"FFFFFF", "FF4D4D", "FF9F40", "FFE14D", "4DFF88", "4DD2FF", "4D6BFF", "C84DFF"}
    local swatchSize = 20
    for index, hex in ipairs(presets) do
        local swatch = make("TextButton", {
            Position = UDim2.fromOffset(PADX + (index - 1) * (INNER - swatchSize) / (#presets - 1), PRE_Y + 1),
            Size = UDim2.fromOffset(swatchSize, swatchSize),
            BackgroundColor3 = hexToColor(hex),
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 182
        }, popup)
        corner(swatch, 6)
        stroke(swatch, GLASS_LINE, 1, 0.65)
        swatch.MouseButton1Click:Connect(function()
            local ph, ps, pv = hexToColor(hex):ToHSV()
            if ps < 0.01 then ph = h end
            h, s, v = ph, ps, pv
            apply(true)
        end)
    end

    local dragging, dragObject = nil, nil
    local function pointerFraction(frame, input)

        local pointer
        if input.UserInputType == Enum.UserInputType.Touch then
            pointer = Vector2.new(input.Position.X, input.Position.Y)
        else
            pointer = UserInputService:GetMouseLocation()
        end

        local pos = frame.AbsolutePosition
        local size = frame.AbsoluteSize
        local width = math.max(size.X, 1)
        local height = math.max(size.Y, 1)
        local x = math.clamp((pointer.X - pos.X) / width, 0, 1)
        local y = math.clamp((pointer.Y - pos.Y) / height, 0, 1)
        return x, y
    end
    local function update(input)
        if dragging == "sv" then
            local fx, fy = pointerFraction(sv, input)
            s, v = fx, 1 - fy
            apply(true)
        elseif dragging == "hue" then
            local fx = pointerFraction(hue, input)
            h = fx
            apply(true)
        end
    end
    local function begin(kind)
        return function(input)
            local inputType = input.UserInputType
            if inputType ~= Enum.UserInputType.MouseButton1 and inputType ~= Enum.UserInputType.Touch then return end
            dragging = kind
            dragObject = input
            update(input)
        end
    end
    svHit.InputBegan:Connect(begin("sv"))
    hueHit.InputBegan:Connect(begin("hue"))

    local connections = {
        UserInputService.InputChanged:Connect(function(input)
            if not dragging then return end
            if input.UserInputType == Enum.UserInputType.MouseMovement
                or input.UserInputType == Enum.UserInputType.Touch then
                update(input)
            end
        end),
        UserInputService.InputEnded:Connect(function(input)
            if not dragging then return end
            if input == dragObject or input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging, dragObject = nil, nil
            end
        end)
    }
    activePopupCleanup = function()
        dragging, dragObject = nil, nil
        for _, connection in ipairs(connections) do
            pcall(function() connection:Disconnect() end)
        end
    end

    apply(false)
end

local function unloadUI()
    if unloading then return end
    unloading = true
    if controlState["Config|PREFERENCES & TOOLS|Auto Save"] == true then
        saveConfig(selectedConfig)
    end
    closePopup()
    AutoParry.Destroy()
    PlayerESP.Destroy()
    WorldESP:Stop()
    SkillBot.Destroy()
    SilentSpear.Destroy()
    WorldSettings.Destroy()
    SurvivorGameplay.Destroy()
    CameraSettings.Destroy()
    SilentGun.Destroy()
    SilentButcher.Destroy()
    KillerGameplay.Destroy()
    for _, connection in ipairs(globalConnections) do
        pcall(function() connection:Disconnect() end)
    end
    if runtimeEnvironment.EdgeHubRuntime and runtimeEnvironment.EdgeHubRuntime.Gui == gui then
        runtimeEnvironment.EdgeHubRuntime = nil
    end
    if gui and gui.Parent then gui:Destroy() end
end

actionHandlers.save = function()
    saveConfig(configName)
    renderPage()
end
actionHandlers.load = function()
    loadConfig(selectedConfig)
end
actionHandlers.delete = function()
    deleteConfig(selectedConfig)
end
actionHandlers.refresh = function()
    renderPage()
end
actionHandlers.reset = function()
    resetAllFeatures()
end
actionHandlers.unload = function()
    unloadUI()
end

local function copyText(text, labelText)
    if type(setclipboard) ~= "function" then
        notify("Clipboard not supported")
        return
    end
    local ok = pcall(setclipboard, tostring(text))
    notify(ok and (labelText .. " copied") or "Copy failed")
end
actionHandlers.copyPlace = function() copyText(game.PlaceId, "Place ID") end
actionHandlers.copyJob = function()
    if game.JobId == "" then notify("No server ID (Studio)") return end
    copyText(game.JobId, "Server ID")
end
actionHandlers.copyJoin = function()
    copyText(string.format('game:GetService("TeleportService"):TeleportToPlaceInstance(%d, "%s", game.Players.LocalPlayer)', game.PlaceId, game.JobId), "Join script")
end

local function teleportToServer(jobId)
    local ok, err = pcall(function()
        TeleportService:TeleportToPlaceInstance(game.PlaceId, jobId, player)
    end)
    notify(ok and "Teleporting..." or ("Failed: " .. tostring(err)))
end
actionHandlers.joinServer = function()
    local id = tostring(joinServerId or ""):match("(%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x)")
    if not id then notify("Invalid server ID") return end
    if id == game.JobId then notify("Already in this server") return end
    teleportToServer(id)
end
actionHandlers.rejoin = function()
    notify("Rejoining...")
    local ok, err = pcall(function()
        if #Players:GetPlayers() <= 1 then
            player:Kick("\nRejoining...")
            task.wait()
            TeleportService:Teleport(game.PlaceId, player)
        else
            TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player)
        end
    end)
    if not ok then notify("Failed: " .. tostring(err)) end
end
actionHandlers.serverHop = function()
    notify("Searching server...")
    task.spawn(function()
        local ok, result = pcall(function()
            local url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100", game.PlaceId)
            return HttpService:JSONDecode(game:HttpGet(url))
        end)
        if not ok or type(result) ~= "table" or type(result.data) ~= "table" then
            notify("Server list unavailable")
            return
        end
        local pool = {}
        for _, s in ipairs(result.data) do
            if s.id ~= game.JobId and tonumber(s.playing) and tonumber(s.maxPlayers) and s.playing < s.maxPlayers then
                pool[#pool + 1] = s.id
            end
        end
        if #pool == 0 then
            notify("No other server found")
            return
        end
        teleportToServer(pool[math.random(1, #pool)])
    end)
end

local function makeToggle(parent, x, value, onChanged)
    local button = make("TextButton", {
        Position = UDim2.new(1, -21, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5),
        Size = UDim2.fromOffset(58, 30),
        BackgroundColor3 = value and Color3.fromRGB(210, 212, 218) or Color3.fromRGB(51, 53, 59),
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 4
    }, parent)
    corner(button, 18)
    stroke(button, value and Color3.fromRGB(235, 237, 241) or Color3.fromRGB(105, 107, 114), 1, 0)

    local knob = make("Frame", {
        Position = value and UDim2.new(1, -27, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        Size = UDim2.fromOffset(24, 24),
        BackgroundColor3 = value and Color3.fromRGB(43, 44, 49) or Color3.fromRGB(226, 228, 233),
        BorderSizePixel = 0,
        ZIndex = 5
    }, button)
    corner(knob, 14)

    button.MouseButton1Click:Connect(function()
        value = not value
        button.BackgroundColor3 = value and Color3.fromRGB(210, 212, 218) or Color3.fromRGB(51, 53, 59)
        local outline = button:FindFirstChildOfClass("UIStroke")
        if outline then
            outline.Color = value and Color3.fromRGB(235, 237, 241) or Color3.fromRGB(105, 107, 114)
        end
        knob.BackgroundColor3 = value and Color3.fromRGB(43, 44, 49) or Color3.fromRGB(226, 228, 233)
        local goal = value and UDim2.new(1, -27, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
        TweenService:Create(knob, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = goal}):Play()
        onChanged(value)
    end)
end

local activeSliderDrag = nil

local function findScrollingAncestor(object)
    local ancestor = object.Parent
    while ancestor do
        if ancestor:IsA("ScrollingFrame") then
            return ancestor
        end
        ancestor = ancestor.Parent
    end
    return nil
end

local function finishSliderDrag(input)
    local drag = activeSliderDrag
    if not drag then
        return
    end

    local ended = false
    if drag.inputType == Enum.UserInputType.MouseButton1 then
        ended = input.UserInputType == Enum.UserInputType.MouseButton1
    elseif drag.inputType == Enum.UserInputType.Touch then
        ended = input.UserInputType == Enum.UserInputType.Touch and input == drag.inputObject
    end

    if not ended then
        return
    end

    if drag.scrollFrame and drag.scrollFrame.Parent then
        drag.scrollFrame.ScrollingEnabled = drag.previousScrollingEnabled
    end
    activeSliderDrag = nil
end

trackConnection(UserInputService.InputChanged:Connect(function(input)
    local drag = activeSliderDrag
    if not drag then
        return
    end

    local isMouseMove = drag.inputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseMovement
    local isTouchMove = drag.inputType == Enum.UserInputType.Touch
        and input.UserInputType == Enum.UserInputType.Touch
        and input == drag.inputObject

    if isMouseMove or isTouchMove then
        drag.update(input.Position.X)
    end
end))

trackConnection(UserInputService.InputEnded:Connect(function(input)
    finishSliderDrag(input)
end))

local function makeSlider(parent, x, width, current, minimum, maximum, onChanged)
    local range = maximum - minimum
    local function normalizedValue(value)
        if range == 0 then
            return 0
        end
        return math.clamp((value - minimum) / range, 0, 1)
    end

    local initialRatio = normalizedValue(current)
    local track = make("Frame", {
        Position = UDim2.new(1, -(21 + 36 + 12 + width), 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        Size = UDim2.fromOffset(width, 7),
        BackgroundColor3 = C.Track,
        BorderSizePixel = 0,
        ZIndex = 3
    }, parent)
    corner(track, 4)

    local fill = make("Frame", {
        Size = UDim2.new(initialRatio, 0, 1, 0),
        BackgroundColor3 = Color3.fromRGB(205, 207, 212),
        BorderSizePixel = 0,
        ZIndex = 4
    }, track)
    corner(fill, 4)

    local knob = make("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(initialRatio, 0, 0.5, 0),
        Size = UDim2.fromOffset(20, 20),
        BackgroundColor3 = C.White,
        BorderSizePixel = 0,
        ZIndex = 5
    }, track)
    corner(knob, 10)

    local hit = make("TextButton", {
        Name = "SliderInput",
        Position = UDim2.fromOffset(-10, -19),
        Size = UDim2.new(1, 20, 0, 45),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        Active = true,
        Selectable = false,
        ZIndex = 7
    }, track)

    local valueLabel = label(parent, tostring(current), 15, UDim2.new(1, -(21 + 36), 0.5, 0), UDim2.fromOffset(36, 26), Enum.Font.Gotham, C.Text, Enum.TextXAlignment.Center)
    valueLabel.AnchorPoint = Vector2.new(0, 0.5)

    local function updateFromX(screenX)
        if not track.Parent then
            return
        end
        local trackWidth = math.max(1, track.AbsoluteSize.X)
        local ratio = math.clamp((screenX - track.AbsolutePosition.X) / trackWidth, 0, 1)
        local value = minimum + range * ratio
        value = math.floor(value + 0.5)
        local normalized = normalizedValue(value)
        fill.Size = UDim2.new(normalized, 0, 1, 0)
        knob.Position = UDim2.new(normalized, 0, 0.5, 0)
        valueLabel.Text = tostring(value)
        onChanged(value)
    end

    hit.InputBegan:Connect(function(input)
        local inputType = input.UserInputType
        if inputType ~= Enum.UserInputType.MouseButton1 and inputType ~= Enum.UserInputType.Touch then
            return
        end
        if activeSliderDrag then
            return
        end

        local scrollFrame = findScrollingAncestor(hit)
        activeSliderDrag = {
            inputType = inputType,
            inputObject = inputType == Enum.UserInputType.Touch and input or nil,
            scrollFrame = scrollFrame,
            previousScrollingEnabled = scrollFrame and scrollFrame.ScrollingEnabled,
            update = updateFromX
        }

        if scrollFrame then
            scrollFrame.ScrollingEnabled = false
        end
        updateFromX(input.Position.X)
    end)
end

local HEAD_HEIGHT = 43
local ROW_HEIGHT = 49
local TILE_GAP = 8
local ACTION_TILE_HEIGHT = 46
local CONFIG_TILE_HEIGHT = 64
local BLOCK_PADDING = 20

local labelReserve = {toggle = 92, slider = 206, input = 140, dropdown = 160, multidrop = 160, button = 70, info = 190, color = 92}

local function resolveValue(value)
    if type(value) == "function" then
        local ok, result = pcall(value)
        if ok and result ~= nil then return tostring(result) end
        return "-"
    end
    return value
end

local function entryHeight(control, names)
    if control.type == "custom" then
        return control.height
    elseif control.type == "actions" then
        local rows = math.ceil(#control.actions / control.columns)
        return rows * ACTION_TILE_HEIGHT + (rows - 1) * TILE_GAP + BLOCK_PADDING
    elseif control.type == "tiles" then
        if #names == 0 then return 78 end
        local rows = math.ceil(#names / control.columns)
        return rows * CONFIG_TILE_HEIGHT + (rows - 1) * TILE_GAP + BLOCK_PADDING
    end
    return ROW_HEIGHT
end

local function buildGrid(row, columns, tileHeight)
    local grid = make("Frame", {
        Name = "Grid",
        Position = UDim2.fromOffset(16, BLOCK_PADDING / 2),
        Size = UDim2.new(1, -32, 1, -BLOCK_PADDING),
        BackgroundTransparency = 1,
        BorderSizePixel = 0
    }, row)
    make("UIGridLayout", {
        CellPadding = UDim2.fromOffset(TILE_GAP, TILE_GAP),
        CellSize = UDim2.new(1 / columns, -(TILE_GAP * (columns - 1) / columns) - 1, 0, tileHeight),
        SortOrder = Enum.SortOrder.LayoutOrder
    }, grid)
    return grid
end

local function buildActionTile(grid, action, index)
    local danger = action.danger == true
    local baseColor = danger and Color3.fromRGB(39, 32, 34) or C.Panel2
    local hoverColor = danger and Color3.fromRGB(54, 41, 44) or C.Selected
    local textColor = danger and Color3.fromRGB(228, 192, 197) or C.Text
    local tile = make("TextButton", {
        Name = "Action_" .. action.id,
        BackgroundColor3 = baseColor,
        BackgroundTransparency = T.Field,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = index,
        ZIndex = 4
    }, grid)
    corner(tile, 10)
    stroke(tile, danger and Color3.fromRGB(150, 100, 106) or GLASS_LINE, 1, danger and 0.5 or 0.82)
    local holder = make("Frame", {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 5
    }, tile)
    make("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 9),
        SortOrder = Enum.SortOrder.LayoutOrder
    }, holder)
    local icon = lucideIcon(holder, action.icon, 18, nil, textColor)
    icon.LayoutOrder = 1
    make("TextLabel", {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 24),
        Text = action.label,
        Font = Enum.Font.GothamMedium,
        TextSize = 15,
        TextColor3 = textColor,
        LayoutOrder = 2,
        ZIndex = 6
    }, holder)
    tile.MouseEnter:Connect(function() tile.BackgroundColor3 = hoverColor end)
    tile.MouseLeave:Connect(function() tile.BackgroundColor3 = baseColor end)
    tile.MouseButton1Click:Connect(function()
        local handler = actionHandlers[action.id]
        if handler then
            handler()
        else
        end
    end)
end

local function buildConfigTile(grid, name, index)
    local isSelected = name == selectedConfig
    local tile = make("TextButton", {
        Name = "Config_" .. name,
        BackgroundColor3 = isSelected and C.Selected or C.Panel2,
        BackgroundTransparency = isSelected and T.Select or T.Field,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = index,
        ZIndex = 4
    }, grid)
    corner(tile, 10)
    stroke(tile, GLASS_LINE, isSelected and 1.4 or 1, isSelected and 0.35 or 0.82)
    lucideIcon(tile, "file-text", 16, UDim2.fromOffset(12, 11), isSelected and C.White or C.Muted)
    label(tile, configHelpers.storage(name), 10, UDim2.fromOffset(34, 9), UDim2.new(1, -64, 0, 20), Enum.Font.Gotham, C.Muted)
    label(tile, name, 14, UDim2.fromOffset(12, 33), UDim2.new(1, -24, 0, 22), Enum.Font.GothamBold, isSelected and C.White or C.Text)
    if isSelected then
        lucideIcon(tile, "check", 16, UDim2.new(1, -20, 0, 19), C.White, Vector2.new(0.5, 0.5))
    end
    tile.MouseEnter:Connect(function()
        if not isSelected then tile.BackgroundColor3 = C.Selected end
    end)
    tile.MouseLeave:Connect(function()
        if not isSelected then tile.BackgroundColor3 = C.Panel2 end
    end)
    tile.MouseButton1Click:Connect(function()
        selectedConfig, configName = name, name
        controlState["Config|CONFIG MANAGER|Config Name"] = name
        if updateFileLabel then updateFileLabel() end
        renderPage()
    end)
end

local function buildSection(column, sectionData, sectionIndex, columnName)
    local sectionMatches = string.find(string.lower(sectionData.title), searchQuery, 1, true) ~= nil
    local matchingItems = {}
    for _, control in ipairs(sectionData.items) do
        if searchQuery == "" or sectionMatches or string.find(string.lower(control.label), searchQuery, 1, true) then
            table.insert(matchingItems, control)
        end
    end
    if #matchingItems == 0 then
        return
    end

    local tileNames = {}
    local heights = {}
    local totalHeight = 0
    for index, control in ipairs(matchingItems) do
        local names = {}
        if control.type == "tiles" then
            local source = tileSources[control.source]
            if source then
                local ok, result = pcall(source)
                if ok and type(result) == "table" then names = result end
            end
            tileNames[index] = names
        end
        heights[index] = entryHeight(control, names)
        totalHeight += heights[index]
    end

    local card = make("Frame", {
        Name = sectionData.title:gsub("%W", "") .. "Card",
        Size = UDim2.new(1, -8, 0, HEAD_HEIGHT + totalHeight),
        BackgroundColor3 = C.Panel,
        BackgroundTransparency = T.Card,
        BorderSizePixel = 0,
        LayoutOrder = sectionIndex
    }, column)
    corner(card, 15)
    stroke(card, GLASS_LINE, 1.1, 0.86)
    label(card, sectionData.title, 15, UDim2.fromOffset(22, 0), UDim2.new(1, -38, 0, HEAD_HEIGHT), Enum.Font.GothamBold, C.Muted)

    local y = HEAD_HEIGHT
    for index, control in ipairs(matchingItems) do
        local row = make("Frame", {
            Name = control.label:gsub("%W", "") .. "Row",
            Position = UDim2.fromOffset(0, y),
            Size = UDim2.new(1, 0, 0, heights[index]),
            BackgroundTransparency = 1,
            BorderSizePixel = 0
        }, card)
        y += heights[index]

        if control.type == "actions" then
            local grid = buildGrid(row, control.columns, ACTION_TILE_HEIGHT)
            for actionIndex, action in ipairs(control.actions) do
                buildActionTile(grid, action, actionIndex)
            end
        elseif control.type == "custom" then
            local okBuild, buildErr = pcall(control.build, row)
            if not okBuild then warn("[Ambient] custom block error: " .. tostring(buildErr)) end
        elseif control.type == "tiles" then
            local names = tileNames[index]
            if #names == 0 then
                local empty = make("Frame", {
                    Position = UDim2.fromOffset(16, BLOCK_PADDING / 2),
                    Size = UDim2.new(1, -32, 1, -BLOCK_PADDING),
                    BackgroundColor3 = C.Panel2,
                    BackgroundTransparency = T.Field,
                    BorderSizePixel = 0
                }, row)
                corner(empty, 10)
                stroke(empty, GLASS_LINE, 1, 0.85)
                local hint = label(empty, "No saved configs yet. Press Save to create one.", 13, UDim2.new(), UDim2.fromScale(1, 1), Enum.Font.Gotham, C.Dim, Enum.TextXAlignment.Center)
                hint.TextWrapped = true
            else
                local grid = buildGrid(row, control.columns, CONFIG_TILE_HEIGHT)
                for nameIndex, name in ipairs(names) do
                    buildConfigTile(grid, name, nameIndex)
                end
            end
        else
            if index < #matchingItems then
                make("Frame", {
                    Position = UDim2.new(0, 20, 1, -1),
                    Size = UDim2.new(1, -40, 0, 1),
                    BackgroundColor3 = Color3.fromRGB(255, 255, 255),
                    BackgroundTransparency = 0.9,
                    BorderSizePixel = 0
                }, row)
            end
            local reserve = labelReserve[control.type] or 100
            if control.colorLabel then reserve += 44 end
            if control.type == "input" and control.wide then reserve = 200 end
            label(row, control.label, 16, UDim2.fromOffset(22, 0), UDim2.new(1, -(22 + reserve), 1, 0), Enum.Font.Gotham, C.Text)

            local key = activeTab .. "|" .. sectionData.title .. "|" .. control.label
            if controlState[key] == nil and control.type ~= "info" and not control.transient then
                controlState[key] = control.value
            end
            local value = controlState[key]
            if control.transient and control.get then value = control.get() end

            if control.type == "toggle" then
                makeToggle(row, 0, value == true, function(newValue)
                    setControl(key, newValue)
                end)
                if control.colorLabel then
                    local colorKey = activeTab .. "|" .. sectionData.title .. "|" .. control.colorLabel
                    if controlState[colorKey] == nil then
                        controlState[colorKey] = control.colorDefault or "FFFFFF"
                    end
                    local swatch = make("TextButton", {
                        Name = "ColorSwatch",
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(1, -(21 + 58 + 12), 0.5, 0),
                        Size = UDim2.fromOffset(30, 30),
                        BackgroundColor3 = hexToColor(controlState[colorKey]),
                        BorderSizePixel = 0,
                        Text = "",
                        AutoButtonColor = false,
                        ZIndex = 4
                    }, row)
                    corner(swatch, 9)
                    stroke(swatch, GLASS_LINE, 1.2, 0.55)
                    swatch.MouseButton1Click:Connect(function()
                        showColorPicker(swatch, hexToColor(controlState[colorKey]), function(color)
                            swatch.BackgroundColor3 = color
                            setControl(colorKey, colorToHex(color))
                        end, control.colorLabel)
                    end)
                end
            elseif control.type == "color" then
                if controlState[key] == nil then
                    controlState[key] = control.value or "FFFFFF"
                end
                local swatch = make("TextButton", {
                    Name = "ColorSwatch_" .. tostring(control.label),
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -21, 0.5, 0),
                    Size = UDim2.fromOffset(30, 30),
                    BackgroundColor3 = hexToColor(controlState[key]),
                    BorderSizePixel = 0,
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 4
                }, row)
                corner(swatch, 9)
                stroke(swatch, GLASS_LINE, 1.2, 0.55)
                swatch.MouseButton1Click:Connect(function()
                    showColorPicker(swatch, hexToColor(controlState[key]), function(color)
                        swatch.BackgroundColor3 = color
                        setControl(key, colorToHex(color))
                    end, control.label)
                end)
            elseif control.type == "slider" then
                local minValue = control.min or 0
                local maxValue = control.max or 100
                makeSlider(row, 0, 125, tonumber(value) or minValue, minValue, maxValue, function(newValue)
                    setControl(key, newValue)
                end)
            elseif control.type == "info" then
                local infoLabel = label(row, tostring(resolveValue(control.value)), 15, UDim2.new(1, -22, 0.5, 0), UDim2.fromOffset(190, 26), Enum.Font.Gotham, C.White, Enum.TextXAlignment.Right)
                infoLabel.AnchorPoint = Vector2.new(1, 0.5)
                infoLabel.TextTruncate = Enum.TextTruncate.AtEnd
                liveLabels[#liveLabels + 1] = {label = infoLabel, control = control}
            elseif control.type == "input" then
                local inputBox = make("TextBox", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -17, 0.5, 0),
                    Size = UDim2.fromOffset(control.wide and 176 or 104, 35),
                    BackgroundColor3 = C.Panel2,
                    BackgroundTransparency = T.Field,
                    BorderSizePixel = 0,
                    Text = tostring(value or ""),
                    PlaceholderText = control.placeholder or "Value",
                    TextColor3 = C.Text,
                    PlaceholderColor3 = C.Dim,
                    Font = Enum.Font.Gotham,
                    TextSize = 15,
                    TextXAlignment = Enum.TextXAlignment.Center,
                    ClearTextOnFocus = false,
                    ZIndex = 4
                }, row)
                corner(inputBox, 8)
                stroke(inputBox, GLASS_LINE, 1, 0.85)
                inputBox.FocusLost:Connect(function()
                    if control.transient and control.set then
                        control.set(inputBox.Text)
                    else
                        setControl(key, inputBox.Text)
                    end
                    if control.label == "Config Name" then
                        configName = inputBox.Text
                        if updateFileLabel then updateFileLabel() end
                    end
                end)
            elseif control.type == "dropdown" or control.type == "multidrop" then
                local multi = control.type == "multidrop"
                local options = control.options or {"Select"}
                if multi and type(value) ~= "table" then value = {} end
                local function displayText(current)
                    if not multi then return tostring(current or "Select") end
                    local picked = 0
                    for _, option in ipairs(options) do
                        if type(current) == "table" and current[tostring(option)] then picked += 1 end
                    end
                    if picked == 0 then return "None" end
                    if picked == #options then return "All" end
                    return picked .. " selected"
                end
                local dropdownButton = make("TextButton", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -14, 0.5, 0),
                    Size = UDim2.fromOffset(134, 36),
                    BackgroundColor3 = C.Panel2,
                    BackgroundTransparency = T.Field,
                    BorderSizePixel = 0,
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 4
                }, row)
                corner(dropdownButton, 9)
                stroke(dropdownButton, GLASS_LINE, 1, 0.85)
                local valueLabel = label(dropdownButton, displayText(value), 15, UDim2.fromOffset(12, 0), UDim2.new(1, -38, 1, 0), Enum.Font.Gotham, C.Text, Enum.TextXAlignment.Left)
                lucideIcon(dropdownButton, "chevron-down", 16, UDim2.new(1, -16, 0.5, 0), C.Muted, Vector2.new(0.5, 0.5))
                dropdownButton.MouseEnter:Connect(function() dropdownButton.BackgroundTransparency = T.Select end)
                dropdownButton.MouseLeave:Connect(function() dropdownButton.BackgroundTransparency = T.Field end)
                dropdownButton.MouseButton1Click:Connect(function()
                    showDropdown(dropdownButton, options, function(selected)
                        setControl(key, selected)
                        valueLabel.Text = displayText(selected)
                    end, controlState[key], control.label, multi)
                end)
            elseif control.type == "button" then
                local actionButton = make("TextButton", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -15, 0.5, 0),
                    Size = UDim2.fromOffset(35, 38),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 4
                }, row)
                lucideIcon(actionButton, "chevron-right", 18, UDim2.new(0.5, 0, 0.5, 0), C.Text, Vector2.new(0.5, 0.5))
                actionButton.MouseButton1Click:Connect(function()
                end)
            end
        end
    end
end

local function hasContent(column)
    for _, child in ipairs(column:GetChildren()) do
        if child:IsA("Frame") then return true end
    end
    return false
end

renderPage = function()
    closePopup()
    table.clear(liveLabels)
    for _, column in ipairs({leftScroll, rightScroll}) do
        for _, child in ipairs(column:GetChildren()) do
            if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
                child:Destroy()
            end
        end
        column.CanvasPosition = Vector2.new(0, 0)
    end
    local page = pages[activeTab]
    if not page then
        return
    end
    for index, sectionData in ipairs(page.left or {}) do
        buildSection(leftScroll, sectionData, index, "Left")
    end
    for index, sectionData in ipairs(page.right or {}) do
        buildSection(rightScroll, sectionData, index, "Right")
    end
    if not hasContent(leftScroll) then
        label(leftScroll, "No results found", 15, UDim2.fromOffset(12, 18), UDim2.new(1, -24, 0, 30), Enum.Font.Gotham, C.Muted)
    end
    if not hasContent(rightScroll) then
        label(rightScroll, "No results found", 15, UDim2.fromOffset(12, 18), UDim2.new(1, -24, 0, 30), Enum.Font.Gotham, C.Muted)
    end
end

local suggestionsFrame
local function closeSuggestions()
    if suggestionsFrame then
        suggestionsFrame:Destroy()
        suggestionsFrame = nil
    end
end

local function updateSuggestions()
    closeSuggestions()
    if searchQuery == "" or not searchField.Visible then return end

    local matches = {}
    for _, navItem in ipairs(navItems) do
        local tabName = navItem[1]
        if string.find(string.lower(tabName), searchQuery, 1, true) then
            table.insert(matches, {tab = tabName, label = tabName, section = "TAB", isTab = true})
        end
    end
    for tabName, page in pairs(pages) do
        for _, side in ipairs({page.left or {}, page.right or {}}) do
            for _, section in ipairs(side) do
                for _, control in ipairs(section.items) do
                    if string.find(string.lower(control.label), searchQuery, 1, true) then
                        table.insert(matches, {tab = tabName, label = control.label, section = section.title})
                    end
                end
            end
        end
    end
    if #matches == 0 then return end

    local mainSize = main.AbsoluteSize / scale.Scale
    local fieldPos = toMainSpace(searchField.AbsolutePosition)
    local fieldSize = searchField.AbsoluteSize / scale.Scale
    local ROW = 52
    local width = math.max(fieldSize.X, 340)
    local x = math.clamp(fieldPos.X + fieldSize.X - width, 10, math.max(10, mainSize.X - width - 10))
    local y = fieldPos.Y + fieldSize.Y + 10
    local visibleCount = math.min(#matches, 6)
    local height = 42 + visibleCount * ROW + 8
    height = math.max(64, math.min(height, mainSize.Y - y - 12))

    suggestionsFrame = make("Frame", {
        Name = "SearchSuggestions",
        Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(width, height),
        BackgroundColor3 = Color3.fromRGB(20, 20, 23),
        BackgroundTransparency = T.Popup,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 175
    }, main)
    corner(suggestionsFrame, 14)
    stroke(suggestionsFrame, GLASS_LINE, 1.1, 0.8)
    label(suggestionsFrame, "SEARCH RESULTS", 12, UDim2.fromOffset(18, 0), UDim2.new(1, -36, 0, 38), Enum.Font.GothamBold, C.Muted)
    make("Frame", {
        Position = UDim2.new(0, 14, 0, 38),
        Size = UDim2.new(1, -28, 0, 1),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 0.9,
        BorderSizePixel = 0,
        ZIndex = 176
    }, suggestionsFrame)

    local results = make("ScrollingFrame", {
        Name = "Results",
        Position = UDim2.fromOffset(6, 42),
        Size = UDim2.new(1, -12, 0, math.max(32, height - 50)),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = #matches > visibleCount and 3 or 0,
        ScrollBarImageColor3 = C.Muted,
        CanvasSize = UDim2.fromOffset(0, #matches * ROW),
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ZIndex = 176
    }, suggestionsFrame)

    for i = 1, #matches do
        local match = matches[i]
        local pick = make("TextButton", {
            Position = UDim2.fromOffset(0, (i - 1) * ROW),
            Size = UDim2.new(1, -2, 0, ROW - 2),
            BackgroundColor3 = C.Selected,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 177
        }, results)
        corner(pick, 9)
        label(pick, match.label, 16, UDim2.fromOffset(14, 4), UDim2.new(1, -28, 0, 22), Enum.Font.GothamMedium, C.Text)
        label(pick, match.tab .. "  /  " .. match.section, 12, UDim2.fromOffset(14, 26), UDim2.new(1, -28, 0, 18), Enum.Font.Gotham, C.Muted)
        pick.MouseEnter:Connect(function() pick.BackgroundTransparency = T.Select end)
        pick.MouseLeave:Connect(function() pick.BackgroundTransparency = 1 end)
        pick.MouseButton1Click:Connect(function()
            activeTab = match.tab
            refreshNav()
            closeSearch()
        end)
    end
end

openSearch = function()
    searchButton.Visible = false
    searchField.Visible = true
    searchBox:CaptureFocus()
end

closeSearch = function()
    searchQuery = ""
    searchBox.Text = ""
    searchField.Visible = false
    searchButton.Visible = true
    closeSuggestions()
    renderPage()
end

searchButton.MouseButton1Click:Connect(openSearch)
searchClose.MouseButton1Click:Connect(closeSearch)

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
    searchQuery = string.lower(searchBox.Text)
    renderPage()
    updateSuggestions()
end)
searchBox.FocusLost:Connect(function(enterPressed)
    if enterPressed then
        updateSuggestions()
    end
    if searchBox.Text == "" then
        task.defer(function()
            if searchField.Visible and not searchBox:IsFocused() and searchBox.Text == "" then
                closeSearch()
            end
        end)
    end
end)

local dragging = false
local dragInput = nil
local dragStart = nil
local startPosition = nil
dragHandle.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)
dragHandle.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)
trackConnection(UserInputService.InputChanged:Connect(function(input)
    if dragging and input == dragInput then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
    end
end))

renderPage()
updateFileLabel()
SilentSpear.Sync()
WorldSettings.Sync()
SurvivorGameplay.Sync()
CameraSettings.Sync()
SilentGun.Sync()
SilentButcher.Sync()
KillerGameplay.Sync()

do
    local acc = 0
    trackConnection(RunService.Heartbeat:Connect(function(dt)
        acc += dt
        if acc < 0.5 then return end
        acc = 0
        if unloading or not main.Visible then return end
        for _, entry in ipairs(liveLabels) do
            local lbl = entry.label
            if lbl.Parent then
                local text = tostring(resolveValue(entry.control.value))
                if lbl.Text ~= text then lbl.Text = text end
            end
        end
    end))
end
if not Lucide then
    task.defer(function()
    end)
end

gui.Destroying:Connect(function()
    if controlState["Config|PREFERENCES & TOOLS|Auto Save"] == true then
        local name = safeConfigName(selectedConfig)
        if name then
            local payload = {version = "1.5.0", controls = controlState}
            if type(writefile) == "function" and ensureConfigFolder() then
                pcall(function() writefile(configPath(name), HttpService:JSONEncode(payload)) end)
            end
        end
    end
end)

local EdgeHubAPI = {
    Name = "Edge Hub",
    Version = "1.5",
    Gui = gui,
    Main = main,
    FloatingButton = floatingButton,
    AutoParryFloatingButton = autoParryFloatingButton,
    Unload = unloadUI,
    Toggle = toggleMainFromFloating,
    SetVisible = function(visible)
        if main and main.Parent then
            main.Visible = visible == true
        end
    end
}

runtimeEnvironment.EdgeHubRuntime = EdgeHubAPI
return EdgeHubAPI
