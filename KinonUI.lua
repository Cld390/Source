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

local LOGO_URL = "https://raw.githubusercontent.com/Cld390/Source/refs/heads/main/file_00000000e7288207b913a102b4848444.png"
local LOGO_URL_FALLBACK = "https://raw.githubusercontent.com/Cld390/Source/main/file_00000000e7288207b913a102b4848444.png"
local LOGO_FILE = "KINON_HUB_Logo.png"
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
corner(main, 0)
stroke(main, GLASS_LINE, 1.2, 0.82)

local scale = make("UIScale", {Scale = 1}, main)
local apiScaleMultiplier = 1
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
        scale.Scale = math.min(fit, (viewport.Y - 16) / height) * apiScaleMultiplier
        main.Size = UDim2.fromOffset(DESIGN_W, height)
    else
        local fitX = math.max(0.35, (viewport.X - 20) / DESIGN_W)
        local fitY = math.max(0.35, (viewport.Y - 20) / DESIGN_H)
        scale.Scale = math.min(1, fitX, fitY) * apiScaleMultiplier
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

local headerTitle = label(header, "KINON HUB", 28, UDim2.fromOffset(86, 27), UDim2.fromOffset(220, 36), Enum.Font.GothamBold, C.White)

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
local activeBoundControls = {}
local keybindCapture = nil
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

local function item(labelText, kind, value, minimum, maximum, options, step)
    return {
        label = labelText,
        type = kind,
        value = value,
        min = minimum,
        max = maximum,
        options = options,
        step = step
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
        Url = TOTAL_EXECUTIONS_URL .. (method == "GET" and ("?nocache=" .. tostring(os.time()) .. tostring(math.random(1000, 9999))) or ""),
        Method = method,
        Headers = { ["Content-Type"] = "application/json" },
        Body = type(body) == "number" and tostring(body) or (body ~= nil and statsHttp:JSONEncode(body) or nil)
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
        local currentTotal = totalExecutionsRequest("GET")
        totalExecutionsRequest("PUT", (tonumber(currentTotal) or 0) + 1)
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
        local dailySum = 0
        for _, value in pairs(daily) do dailySum = dailySum + (tonumber(value) or 0) end
        if dailySum > (tonumber(totalValue) or 0) then
            Live.total = fmtNum(dailySum)
            anyOk = true
        end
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

local function sliceWorkspaceScan(visit, cancelled)
    local camera = workspace.CurrentCamera
    local stack = {}
    for _, top in ipairs(workspace:GetChildren()) do
        if top.ClassName ~= "Terrain" and top ~= camera and not Players:GetPlayerFromCharacter(top) then
            stack[#stack + 1] = top
        end
    end
    local sliceStart = os.clock()
    while #stack > 0 do
        if cancelled and cancelled() then return false end
        local node = table.remove(stack)
        if node.Parent then
            local descend = visit(node)
            if descend and (node:IsA("Model") or node:IsA("Folder")) then
                for _, child in ipairs(node:GetChildren()) do
                    stack[#stack + 1] = child
                end
            end
        end
        if os.clock() - sliceStart > 0.003 then
            task.wait()
            sliceStart = os.clock()
        end
    end
    return true
end

local FEATURE_CORE_FILE = "Edge_Hub_Features_Core.lua"
local FEATURE_CORE_URL = ""

local function loadFeatureCoreSource()
    local source
    if type(readfile) == "function" then
        local ok, cached = pcall(readfile, FEATURE_CORE_FILE)
        if ok and type(cached) == "string" and #cached > 100 then
            source = cached
        end
    end
    if not source and type(FEATURE_CORE_URL) == "string" and FEATURE_CORE_URL:match("^https?://") then
        local ok, downloaded = pcall(function() return game:HttpGet(FEATURE_CORE_URL) end)
        if ok and type(downloaded) == "string" and #downloaded > 100 then
            source = downloaded
        end
    end
    assert(source, "KINON HUB Feature Core tidak ditemukan. Simpan file Edge_Hub_Features_Core.lua atau isi FEATURE_CORE_URL dengan URL raw GitHub.")
    return source
end

local featureChunk, featureCompileError = loadstring(loadFeatureCoreSource())
assert(type(featureChunk) == "function", "Gagal compile Feature Core: " .. tostring(featureCompileError))
local createFeatureCore = featureChunk()
assert(type(createFeatureCore) == "function", "Feature Core harus mengembalikan factory function")

local FeatureAPI = createFeatureCore({
    Players = Players,
    UserInputService = UserInputService,
    TweenService = TweenService,
    RunService = RunService,
    TeleportService = TeleportService,
    GuiService = GuiService,
    runtimeEnvironment = runtimeEnvironment,
    C = C,
    T = T,
    GLASS_LINE = GLASS_LINE,
    trackConnection = trackConnection,
    make = make,
    LOGO_IMAGE = LOGO_IMAGE,
    player = player,
    playerGui = playerGui,
    parentGui = parentGui,
    gui = gui,
    main = main,
    autoParryFloatingButton = autoParryFloatingButton,
    autoParryFloatingDot = autoParryFloatingDot,
    autoParryFloatingState = autoParryFloatingState,
    autoParryFloatingOutline = autoParryFloatingOutline,
    controlState = controlState,
    hexToColor = hexToColor,
    sliceWorkspaceScan = sliceWorkspaceScan,
    corner = corner,
    stroke = stroke,
    label = label,
    scale = scale,
    camera = camera,
    logo = logo,
    avatar = avatar,
    item = item,
    getPing = getPing,
})

local AutoParry = FeatureAPI.AutoParry
local PlayerESP = FeatureAPI.PlayerESP
local WorldESP = FeatureAPI.WorldESP
local SkillBot = FeatureAPI.SkillBot
local UtilityMods = FeatureAPI.UtilityMods
local SilentSpear = FeatureAPI.SilentSpear
local WorldSettings = FeatureAPI.WorldSettings
local WeatherTheme = FeatureAPI.WeatherTheme
local KillerCooldown = FeatureAPI.KillerCooldown
local LowGraphics = FeatureAPI.LowGraphics
local CameraSettings = FeatureAPI.CameraSettings
local SurvivorGameplay = FeatureAPI.SurvivorGameplay
local SilentGun = FeatureAPI.SilentGun
local SilentButcher = FeatureAPI.SilentButcher
local KillerGameplay = FeatureAPI.KillerGameplay
local WorldESPDefaults = FeatureAPI.WorldESPDefaults

local function withColor(controlItem, colorLabel, colorDefault)
    controlItem.colorLabel = colorLabel
    controlItem.colorDefault = colorDefault
    return controlItem
end

local pages = {
    ["Information"] = {
        left = {
            {title = "ABOUT", items = {
                item("Script", "info", "KINON HUB"),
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
                item("Auto Dodge Abys", "toggle", false),
                item("Dodge Veil", "toggle", false),
                item("Auto Drop Pallet", "toggle", false),
                item("Pallet Drop Range", "slider", 14, 5, 40),
                item("Flowstate No CD", "toggle", false),
                item("No Slow Down Fall", "toggle", false),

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
                item("Spear Trail", "toggle", true)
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
                item("Hook Counter", "toggle", PlayerESP.Defaults.hookCount),
                item("Killer Skill CD", "toggle", false),
                item("Streamer Mode", "toggle", false)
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
                item("Theme", "dropdown", "None", nil, nil, {"None", "Rain", "Snow"}),
                item("Fullbright", "toggle", false),
                item("Custom Daytime", "toggle", false),
                item("Daytime", "slider", 14, 0, 24),
                withColor(item("Custom Fog", "toggle", false), "Fog Color", "CDD7E6"),
                item("Fog Start", "slider", 45, 0, 20000),
                item("Fog End", "slider", 850, 1, 50000),
                item("No Fog", "toggle", false),
                item("No Shadow", "toggle", false),
                item("Remove Trees", "toggle", false),
                item("Remove Grass", "toggle", false),
                item("Clean Sky", "toggle", false),
                item("Low Texture", "toggle", false),
                item("Low Graphics", "toggle", false),
            }},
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
    SurvivorGameplay.Sync()
    KillerCooldown.Sync()
    LowGraphics.Sync()
    UtilityMods.Sync()
    WeatherTheme.Sync()
    WorldSettings.Sync()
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
    FeatureAPI.SetControlState(controlState)
    AutoParry.Sync()
    PlayerESP.Sync()
    WorldESP.Sync()
    SkillBot.Sync()
    SilentSpear.Sync()
    SurvivorGameplay.Sync()
    KillerCooldown.Sync()
    LowGraphics.Sync()
    UtilityMods.Sync()
    WeatherTheme.Sync()
    WorldSettings.Sync()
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
    FeatureAPI.SetControlState(controlState)
    controlState["Config|PREFERENCES & TOOLS|Auto Save"] = wasAutoSave
    AutoParry.Sync()
    PlayerESP.Sync()
    WorldESP.Sync()
    SkillBot.Sync()
    SilentSpear.Sync()
    SurvivorGameplay.Sync()
    KillerCooldown.Sync()
    LowGraphics.Sync()
    UtilityMods.Sync()
    WeatherTheme.Sync()
    WorldSettings.Sync()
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
    FeatureAPI.SetUnloading(true)
    if controlState["Config|PREFERENCES & TOOLS|Auto Save"] == true then
        saveConfig(selectedConfig)
    end
    closePopup()
    AutoParry.Destroy()
    PlayerESP.Destroy()
    WorldESP:Stop()
    SkillBot.Destroy()
    SilentSpear.Destroy()
    WeatherTheme.Destroy()
    WorldSettings.Destroy()
    SurvivorGameplay.Destroy()
    KillerCooldown.Destroy()
    LowGraphics.Destroy()
    UtilityMods.Destroy()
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
    local outline = stroke(button, value and Color3.fromRGB(235, 237, 241) or Color3.fromRGB(105, 107, 114), 1, 0)

    local knob = make("Frame", {
        Position = value and UDim2.new(1, -27, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        Size = UDim2.fromOffset(24, 24),
        BackgroundColor3 = value and Color3.fromRGB(43, 44, 49) or Color3.fromRGB(226, 228, 233),
        BorderSizePixel = 0,
        ZIndex = 5
    }, button)
    corner(knob, 14)

    local function applyValue(newValue, notifyChanged)
        value = newValue == true
        button.BackgroundColor3 = value and Color3.fromRGB(210, 212, 218) or Color3.fromRGB(51, 53, 59)
        outline.Color = value and Color3.fromRGB(235, 237, 241) or Color3.fromRGB(105, 107, 114)
        knob.BackgroundColor3 = value and Color3.fromRGB(43, 44, 49) or Color3.fromRGB(226, 228, 233)
        local goal = value and UDim2.new(1, -27, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
        TweenService:Create(knob, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = goal}):Play()
        if notifyChanged then
            onChanged(value)
        end
        return value
    end

    button.MouseButton1Click:Connect(function()
        applyValue(not value, true)
    end)
    return applyValue
end

local function keybindCaption(keyName)
    if type(keyName) ~= "string" or keyName == "" then
        return "Bind"
    end
    return keyName:gsub("Left", "L"):gsub("Right", "R")
end

local function makeKeybind(parent, rightOffset, controlKey)
    local stateKey = controlKey .. "|Keybind"
    local button = make("TextButton", {
        Name = "ControlKeybind",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -rightOffset, 0.5, 0),
        Size = UDim2.fromOffset(50, 30),
        BackgroundColor3 = C.Panel2,
        BackgroundTransparency = T.Field,
        BorderSizePixel = 0,
        Text = keybindCaption(controlState[stateKey]),
        TextColor3 = C.Muted,
        TextSize = 12,
        Font = Enum.Font.GothamMedium,
        TextTruncate = Enum.TextTruncate.AtEnd,
        AutoButtonColor = false,
        ZIndex = 5
    }, parent)
    corner(button, 7)
    stroke(button, GLASS_LINE, 1, 0.86)
    button.MouseButton1Click:Connect(function()
        if keybindCapture and keybindCapture.button and keybindCapture.button.Parent then
            keybindCapture.button.Text = keybindCaption(controlState[keybindCapture.stateKey])
            keybindCapture.button.TextColor3 = C.Muted
        end
        keybindCapture = {stateKey = stateKey, button = button}
        button.Text = "..."
        button.TextColor3 = C.White
    end)
    return button
end

trackConnection(UserInputService.InputBegan:Connect(function(input)
    if input.UserInputType ~= Enum.UserInputType.Keyboard then
        return
    end

    local keyName = input.KeyCode.Name
    if keybindCapture then
        local capture = keybindCapture
        keybindCapture = nil
        if keyName == "Escape" then
            if capture.button and capture.button.Parent then
                capture.button.Text = keybindCaption(controlState[capture.stateKey])
                capture.button.TextColor3 = C.Muted
            end
        elseif keyName == "Backspace" or keyName == "Delete" then
            setControl(capture.stateKey, "")
            if capture.button and capture.button.Parent then
                capture.button.Text = "Bind"
                capture.button.TextColor3 = C.Muted
            end
        elseif keyName ~= "Unknown" then
            setControl(capture.stateKey, keyName)
            if capture.button and capture.button.Parent then
                capture.button.Text = keybindCaption(keyName)
                capture.button.TextColor3 = C.White
            end
        end
        return
    end

    if UserInputService:GetFocusedTextBox() or keyName == "Unknown" then
        return
    end

    local reverseSlider = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
        or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
    for _, bound in pairs(activeBoundControls) do
        if controlState[bound.stateKey] == keyName then
            if bound.kind == "toggle" and bound.trigger then
                bound.trigger()
            elseif bound.kind == "slider" and bound.adjust then
                bound.adjust(reverseSlider and -1 or 1)
            end
        end
    end
end))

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

local function makeSlider(parent, x, width, current, minimum, maximum, onChanged, step)
    local range = maximum - minimum
    local stepSize = math.max(tonumber(step) or 1, 0.000001)
    local function snapValue(value)
        value = math.clamp(tonumber(value) or minimum, minimum, maximum)
        local steps = math.floor(((value - minimum) / stepSize) + 0.5)
        local snapped = math.clamp(minimum + steps * stepSize, minimum, maximum)
        if stepSize < 1 then
            return tonumber(string.format("%.1f", snapped)) or snapped
        end
        return math.floor(snapped + 0.5)
    end
    local function displayValue(value)
        if stepSize < 1 then
            return string.format("%.1f", snapValue(value))
        end
        return tostring(snapValue(value))
    end
    local function normalizedValue(value)
        if range == 0 then
            return 0
        end
        return math.clamp((value - minimum) / range, 0, 1)
    end

    current = snapValue(current)
    local initialRatio = normalizedValue(current)
    local bindWidth, valueWidth, compactGap = 50, 42, 6
    local trackRightOffset = 21 + bindWidth + compactGap + valueWidth + compactGap + width
    local track = make("Frame", {
        Position = UDim2.new(1, -trackRightOffset, 0.5, 0),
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
        Name = "SliderDragArea",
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

    local valueInput = make("TextBox", {
        Name = "SliderValueInput",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -(21 + bindWidth + compactGap), 0.5, 0),
        Size = UDim2.fromOffset(valueWidth, 30),
        BackgroundColor3 = C.Panel2,
        BackgroundTransparency = T.Field,
        BorderSizePixel = 0,
        Text = displayValue(current),
        PlaceholderText = tostring(minimum),
        TextColor3 = C.Text,
        PlaceholderColor3 = C.Dim,
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Center,
        ClearTextOnFocus = false,
        ZIndex = 5
    }, parent)
    corner(valueInput, 7)
    stroke(valueInput, GLASS_LINE, 1, 0.86)

    local function setSliderValue(nextValue, notifyChanged)
        current = snapValue(nextValue)
        local normalized = normalizedValue(current)
        fill.Size = UDim2.new(normalized, 0, 1, 0)
        knob.Position = UDim2.new(normalized, 0, 0.5, 0)
        valueInput.Text = displayValue(current)
        if notifyChanged then
            onChanged(current)
        end
        return current
    end

    local function updateFromX(screenX)
        if not track.Parent then
            return
        end
        local trackWidth = math.max(1, track.AbsoluteSize.X)
        local ratio = math.clamp((screenX - track.AbsolutePosition.X) / trackWidth, 0, 1)
        setSliderValue(minimum + range * ratio, true)
    end

    valueInput.FocusLost:Connect(function()
        local typedText = tostring(valueInput.Text or ""):gsub(",", ".")
        local typedValue = tonumber(typedText)
        if typedValue then
            setSliderValue(typedValue, true)
        else
            valueInput.Text = displayValue(current)
        end
    end)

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

    return setSliderValue, stepSize
end

local HEAD_HEIGHT = 43
local ROW_HEIGHT = 49
local TILE_GAP = 8
local ACTION_TILE_HEIGHT = 46
local CONFIG_TILE_HEIGHT = 64
local BLOCK_PADDING = 20

local labelReserve = {toggle = 156, slider = 216, input = 140, dropdown = 160, multidrop = 160, button = 70, info = 190, color = 92}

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
    local sectionTitle = string.lower(tostring(sectionData.title or ""))
    local sectionMatches = searchQuery ~= "" and string.find(sectionTitle, searchQuery, 1, true) ~= nil
    local matchingItems = {}
    for _, control in ipairs(sectionData.items) do
        local controlLabel = string.lower(tostring(control.label or ""))
        if searchQuery == "" or sectionMatches or string.find(controlLabel, searchQuery, 1, true) ~= nil then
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

            local key = control.apiKey or (activeTab .. "|" .. sectionData.title .. "|" .. control.label)
            if controlState[key] == nil and control.type ~= "info" and not control.transient then
                controlState[key] = control.value
            end
            local value = controlState[key]
            if control.transient and control.get then value = control.get() end

            if control.type == "toggle" then
                local applyToggle = makeToggle(row, 0, value == true, function(newValue)
                    setControl(key, newValue)
                    if type(control.callback) == "function" then
                        local ok, err = pcall(control.callback, newValue)
                        if not ok then warn("[KINON HUB] Toggle callback error: " .. tostring(err)) end
                    end
                end)
                local bindOffset = control.colorLabel and 127 or 87
                makeKeybind(row, bindOffset, key)
                activeBoundControls[key] = {
                    stateKey = key .. "|Keybind",
                    kind = "toggle",
                    trigger = function()
                        applyToggle(not (controlState[key] == true), true)
                    end
                }
                if control.colorLabel then
                    local colorKey = activeTab .. "|" .. sectionData.title .. "|" .. control.colorLabel
                    if controlState[colorKey] == nil then
                        controlState[colorKey] = control.colorDefault or "FFFFFF"
                    end
                    local swatch = make("TextButton", {
                        Name = "ColorSwatch",
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(1, -(21 + 58 + 10), 0.5, 0),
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
                local setSliderValue, stepSize = makeSlider(row, 0, 74, tonumber(value) or minValue, minValue, maxValue, function(newValue)
                    setControl(key, newValue)
                    if type(control.callback) == "function" then
                        local ok, err = pcall(control.callback, newValue)
                        if not ok then warn("[KINON HUB] Slider callback error: " .. tostring(err)) end
                    end
                end, control.step or 1)
                makeKeybind(row, 21, key)
                activeBoundControls[key] = {
                    stateKey = key .. "|Keybind",
                    kind = "slider",
                    adjust = function(direction)
                        local baseValue = tonumber(controlState[key]) or minValue
                        setSliderValue(math.clamp(baseValue + stepSize * direction, minValue, maxValue), true)
                    end
                }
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
                    Size = UDim2.fromOffset(82, 34),
                    BackgroundColor3 = C.Panel2,
                    BackgroundTransparency = T.Field,
                    BorderSizePixel = 0,
                    Text = control.buttonText or "Run",
                    TextColor3 = C.Text,
                    Font = Enum.Font.GothamMedium,
                    TextSize = 13,
                    AutoButtonColor = false,
                    ZIndex = 4
                }, row)
                corner(actionButton, 9)
                stroke(actionButton, GLASS_LINE, 1, 0.82)
                actionButton.MouseEnter:Connect(function() actionButton.BackgroundTransparency = T.Select end)
                actionButton.MouseLeave:Connect(function() actionButton.BackgroundTransparency = T.Field end)
                actionButton.MouseButton1Click:Connect(function()
                    if type(control.callback) == "function" then
                        local ok, err = pcall(control.callback)
                        if not ok then warn("[KINON HUB] Button callback error: " .. tostring(err)) end
                    end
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
    keybindCapture = nil
    table.clear(activeBoundControls)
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

local KINONWindowHandle
local apiRenderQueued = false
local function queueApiRender()
    if apiRenderQueued then return end
    apiRenderQueued = true
    task.defer(function()
        apiRenderQueued = false
        if not unloading and renderPage then
            renderPage()
        end
    end)
end

local function addApiNavigationTab(tabName, iconName)
    if navButtons[tabName] then return navButtons[tabName] end
    iconName = tostring(iconName or "box")
    local button = make("TextButton", {
        Name = tabName:gsub("%W", "") .. "Tab",
        Size = UDim2.new(1, 0, 0, 49),
        BackgroundColor3 = C.Selected,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = #navItems + 1
    }, navScroll)
    corner(button, 10)
    lucideIcon(button, iconName, 22, UDim2.new(0, 17, 0.5, 0), C.Text, Vector2.new(0, 0.5))
    label(button, tabName, 17, UDim2.fromOffset(55, 0), UDim2.new(1, -65, 1, 0), Enum.Font.Gotham, C.Text)
    navButtons[tabName] = button
    table.insert(navItems, {tabName, iconName})
    button.MouseButton1Click:Connect(function()
        activeTab = tabName
        refreshNav()
        if renderPage then renderPage() end
    end)
    return button
end

local function addApiControl(tabName, controlType, options)
    options = type(options) == "table" and options or {}
    local page = pages[tabName]
    if not page then
        page = {left = {}, right = {}}
        pages[tabName] = page
    end

    local side = string.lower(tostring(options.Side or options.Column or "Left"))
    local columnName = (side == "right" and "right") or "left"
    local sectionName = tostring(options.Section or "CUSTOM CONTROLS")
    local sections = page[columnName]
    local section
    for _, currentSection in ipairs(sections) do
        if currentSection.title == sectionName then
            section = currentSection
            break
        end
    end
    if not section then
        section = {title = sectionName, items = {}}
        table.insert(sections, section)
    end

    local controlName = tostring(options.Name or options.Title or options.Text or controlType)
    local flag = tostring(options.Flag or (tabName .. "_" .. sectionName .. "_" .. controlName))
    local apiKey = "API|" .. tabName .. "|" .. flag
    local defaultValue = options.Default
    if defaultValue == nil then defaultValue = options.CurrentValue end
    if defaultValue == nil then defaultValue = options.Value end
    if controlType == "toggle" and defaultValue == nil then defaultValue = false end
    if controlType == "slider" and defaultValue == nil then defaultValue = tonumber(options.Min) or 0 end

    local minimum = tonumber(options.Min)
    local maximum = tonumber(options.Max)
    local step = tonumber(options.Increment or options.Step) or 1
    local control = item(controlName, controlType, defaultValue, minimum, maximum, nil, step)
    control.apiKey = apiKey
    control.callback = options.Callback or options.Function
    control.buttonText = options.ButtonText or options.ActionText or "Run"
    table.insert(section.items, control)
    if controlType ~= "button" and controlState[apiKey] == nil then
        controlState[apiKey] = defaultValue
    end

    local handle = {
        Name = controlName,
        Flag = flag,
        Type = controlType,
        Control = control
    }
    function handle:GetValue()
        return controlState[apiKey]
    end
    function handle:SetValue(value, fireCallback)
        if controlType == "toggle" then
            value = value == true
        elseif controlType == "slider" then
            local minValue = minimum or 0
            local maxValue = maximum or 100
            value = math.clamp(tonumber(value) or minValue, minValue, maxValue)
            local stepValue = math.max(step, 0.000001)
            value = minValue + math.floor(((value - minValue) / stepValue) + 0.5) * stepValue
        end
        controlState[apiKey] = value
        if controlType ~= "button" then setControl(apiKey, value) end
        if fireCallback == true and type(control.callback) == "function" then
            local ok, err = pcall(control.callback, value)
            if not ok then warn("[KINON HUB] API callback error: " .. tostring(err)) end
        end
        queueApiRender()
        return value
    end
    function handle:Destroy()
        for index, candidate in ipairs(section.items) do
            if candidate == control then
                table.remove(section.items, index)
                break
            end
        end
        controlState[apiKey] = nil
        queueApiRender()
    end
    control.Handle = handle
    queueApiRender()
    return handle
end

local function createApiTab(tabOptions)
    tabOptions = type(tabOptions) == "table" and tabOptions or {Name = tostring(tabOptions or "Tab")}
    local tabName = tostring(tabOptions.Name or tabOptions.Title or "Tab")
    if not pages[tabName] then
        pages[tabName] = {left = {}, right = {}}
    end
    addApiNavigationTab(tabName, tabOptions.Icon)

    local tabHandle = {Name = tabName}
    function tabHandle:CreateToggle(options)
        return addApiControl(tabName, "toggle", options)
    end
    function tabHandle:CreateSlider(options)
        return addApiControl(tabName, "slider", options)
    end
    function tabHandle:CreateButton(options)
        return addApiControl(tabName, "button", options)
    end
    function tabHandle:CreateLabel(options)
        options = type(options) == "table" and options or {Name = tostring(options or "Info"), Text = tostring(options or "")}
        local handle = addApiControl(tabName, "info", {
            Name = options.Name or options.Title or "Info",
            Side = options.Side,
            Column = options.Column,
            Section = options.Section,
            Flag = options.Flag
        })
        handle.Control.value = options.Text or options.Value or ""
        queueApiRender()
        return handle
    end
    return tabHandle
end

local KINONUI = {}
function KINONUI:CreateWindow(options)
    options = type(options) == "table" and options or {}
    if KINONWindowHandle then
        return KINONWindowHandle
    end
    local windowName = options.Name or options.Title
    if type(windowName) == "string" and windowName ~= "" then
        headerTitle.Text = windowName
    end
    if typeof(options.Size) == "UDim2" then
        local requestedWidth = options.Size.X.Offset
        local requestedHeight = options.Size.Y.Offset
        if requestedWidth <= 0 then requestedWidth = DESIGN_W * options.Size.X.Scale end
        if requestedHeight <= 0 then requestedHeight = DESIGN_H * options.Size.Y.Scale end
        if requestedWidth > 0 and requestedHeight > 0 then
            apiScaleMultiplier = math.clamp(math.min(requestedWidth / DESIGN_W, requestedHeight / DESIGN_H), 0.3, 1)
            resizeToViewport()
        end
    end
    if options.Visible ~= nil then
        main.Visible = options.Visible == true
    end

    KINONWindowHandle = {
        Name = tostring(windowName or "KINON HUB"),
        Subtitle = options.Subtitle,
        Gui = gui,
        Main = main,
        Size = main.Size
    }
    function KINONWindowHandle:CreateTab(tabOptions)
        return createApiTab(tabOptions)
    end
    function KINONWindowHandle:GetTab(name)
        local tabName = tostring(name or "")
        if not pages[tabName] then return nil end
        return createApiTab({Name = tabName})
    end
    function KINONWindowHandle:SetVisible(visible)
        main.Visible = visible == true
    end
    function KINONWindowHandle:Unload()
        unloadUI()
    end
    return KINONWindowHandle
end

KINONUI.Name = "KINON HUB UI"
KINONUI.Version = "1.0.0"
KINONUI.Gui = gui
KINONUI.Main = main
KINONUI.CreateTab = function(_, options)
    local window = KINONUI:CreateWindow({})
    return window:CreateTab(options)
end

local suggestionsFrame
local function closeSuggestions()
    if suggestionsFrame then
        suggestionsFrame:Destroy()
        suggestionsFrame = nil
    end
end

local function normalizeSearch(value)
    local text = string.lower(tostring(value or ""))
    return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function containsSearch(value, query)
    return query ~= "" and string.find(normalizeSearch(value), query, 1, true) ~= nil
end

local function updateSuggestions()
    closeSuggestions()
    if searchQuery == "" or not searchField.Visible then return end

    local matches = {}
    -- Follow the visible tab order so the result order is stable between searches.
    for _, navItem in ipairs(navItems) do
        local tabName = navItem[1]
        local page = pages[tabName]
        if containsSearch(tabName, searchQuery) then
            table.insert(matches, {tab = tabName, label = tabName, section = "TAB", isTab = true})
        end
        if page then
            for _, side in ipairs({page.left or {}, page.right or {}}) do
                for _, section in ipairs(side) do
                    if containsSearch(section.title, searchQuery) then
                        table.insert(matches, {
                            tab = tabName,
                            label = section.title,
                            section = "SECTION",
                            isSection = true
                        })
                    end
                    for _, control in ipairs(section.items or {}) do
                        if containsSearch(control.label, searchQuery) then
                            table.insert(matches, {
                                tab = tabName,
                                label = tostring(control.label or "Control"),
                                section = section.title,
                                isControl = true
                            })
                        end
                    end
                end
            end
        end
    end

    local mainSize = main.AbsoluteSize / scale.Scale
    local fieldPos = toMainSpace(searchField.AbsolutePosition)
    local fieldSize = searchField.AbsoluteSize / scale.Scale
    local ROW = 52
    local width = math.min(math.max(fieldSize.X, 340), math.max(200, mainSize.X - 20))
    local x = math.clamp(fieldPos.X + fieldSize.X - width, 10, math.max(10, mainSize.X - width - 10))
    local y = fieldPos.Y + fieldSize.Y + 10
    local visibleCount = math.max(1, math.min(#matches, 6))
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
        CanvasSize = UDim2.fromOffset(0, math.max(1, #matches) * ROW),
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ZIndex = 176
    }, suggestionsFrame)

    if #matches == 0 then
        label(results, "No matching tabs, sections, or controls", 14,
            UDim2.fromOffset(12, 0), UDim2.new(1, -24, 0, ROW),
            Enum.Font.Gotham, C.Muted, Enum.TextXAlignment.Center)
        return
    end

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
            if match.isTab then
                -- A tab result should open the complete tab rather than filter it by the tab name.
                searchQuery = ""
                searchBox.Text = ""
            end
            closeSuggestions()
            renderPage()
            searchBox:ReleaseFocus()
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
    searchQuery = normalizeSearch(searchBox.Text)
    renderPage()
    updateSuggestions()
end)
searchBox.FocusLost:Connect(function(enterPressed)
    if enterPressed and searchQuery ~= "" then
        updateSuggestions()
    end
end)

-- Drag from anywhere in the header except the search controls. Using global input
-- events avoids losing the drag when a touch/mouse pointer leaves the small handle.
local dragState = nil
local function pointInside(object, point)
    if not object or not object.Visible then return false end
    local pos, size = object.AbsolutePosition, object.AbsoluteSize
    return point.X >= pos.X and point.X <= pos.X + size.X
        and point.Y >= pos.Y and point.Y <= pos.Y + size.Y
end

trackConnection(UserInputService.InputBegan:Connect(function(input)
    local inputType = input.UserInputType
    if inputType ~= Enum.UserInputType.MouseButton1 and inputType ~= Enum.UserInputType.Touch then
        return
    end
    if not main.Visible or not header.Visible then return end

    local point = Vector2.new(input.Position.X, input.Position.Y)
    if not pointInside(header, point) then return end
    if pointInside(searchButton, point) or pointInside(searchField, point) then return end

    dragState = {
        inputType = inputType,
        inputObject = input,
        startPoint = point,
        startMainPosition = main.AbsolutePosition - gui.AbsolutePosition,
        startPosition = main.Position,
        mainSize = main.AbsoluteSize
    }
end))

trackConnection(UserInputService.InputChanged:Connect(function(input)
    local drag = dragState
    if not drag then return end

    local isMouseMove = drag.inputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseMovement
    local isTouchMove = drag.inputType == Enum.UserInputType.Touch
        and input.UserInputType == Enum.UserInputType.Touch
        and input == drag.inputObject
    if not isMouseMove and not isTouchMove then return end

    local point = Vector2.new(input.Position.X, input.Position.Y)
    local delta = point - drag.startPoint
    local guiSize = gui.AbsoluteSize
    local targetX = math.clamp(drag.startMainPosition.X + delta.X, 0, math.max(0, guiSize.X - drag.mainSize.X))
    local targetY = math.clamp(drag.startMainPosition.Y + delta.Y, 0, math.max(0, guiSize.Y - drag.mainSize.Y))
    -- Preserve the original scale components so the window stays centered
    -- correctly on resized/mobile viewports while still following pointer pixels.
    main.Position = UDim2.new(
        drag.startPosition.X.Scale,
        drag.startPosition.X.Offset + (targetX - drag.startMainPosition.X),
        drag.startPosition.Y.Scale,
        drag.startPosition.Y.Offset + (targetY - drag.startMainPosition.Y)
    )
end))

trackConnection(UserInputService.InputEnded:Connect(function(input)
    local drag = dragState
    if not drag then return end
    local endedMouse = drag.inputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseButton1
    local endedTouch = drag.inputType == Enum.UserInputType.Touch
        and input.UserInputType == Enum.UserInputType.Touch
        and input == drag.inputObject
    if endedMouse or endedTouch then
        dragState = nil
    end
end))

renderPage()
updateFileLabel()
SilentSpear.Sync()
WeatherTheme.Sync()
WorldSettings.Sync()
SurvivorGameplay.Sync()
KillerCooldown.Sync()
LowGraphics.Sync()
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
    Name = "KINON HUB",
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
    end,
    CreateWindow = function(self, options)
        return KINONUI:CreateWindow(options)
    end,
    CreateTab = function(self, options)
        local window = KINONUI:CreateWindow({})
        return window:CreateTab(options)
    end,
    UI = KINONUI
}

runtimeEnvironment.EdgeHubRuntime = EdgeHubAPI
return EdgeHubAPI
