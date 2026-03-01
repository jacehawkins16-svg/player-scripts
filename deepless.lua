-- Deepless Full - Silent Aimbot (Sticky Lock + Smoothness Slider) + FOV + FPS + Hitbox + ESP
-- Sticky lock: Locks target until Q toggled off
-- ESP: Grey outline box (scales with hitbox) + bigger grey name/HP
-- Keys: Q = aimbot toggle (sticky), L = ESP, Y = hitbox, P = FPS, INSERT = GUI toggle

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting         = game:GetService("Lighting")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local mouse  = player:GetMouse()

local Deepless = {
    Enabled = true,
    ShowGUI = true,

    Aimbot = {
        Enabled     = false,
        LockedTarget = nil,          -- for sticky lock
        FOV         = 135,
        Smoothness  = 0.3,           -- 0 = instant, 1 = very slow
        ToggleKey   = Enum.KeyCode.Q
    },

    FOVCircle = {
        Enabled      = true,
        Radius       = 135,
        Thickness    = 2.5,
        Transparency = 0.8,
        Color        = Color3.fromRGB(255, 90, 90)
    },

    FPSBoost = {
        Enabled   = false,
        ToggleKey = Enum.KeyCode.P
    },

    HitboxExpander = {
        Enabled = false,
        Size    = 12,
        ToggleKey = Enum.KeyCode.Y
    },

    ESP = {
        Enabled   = false,
        ToggleKey = Enum.KeyCode.L
    },

    Drawings = {}
}

-- ───────────────────────────────────────────────
--              FOV Circle
-- ───────────────────────────────────────────────

local circle = Drawing.new("Circle")
circle.NumSides      = 100
circle.Filled        = false
circle.Transparency  = Deepless.FOVCircle.Transparency
circle.Color         = Deepless.FOVCircle.Color
circle.Visible       = false

-- ───────────────────────────────────────────────
--              Find closest target (for initial lock)
-- ───────────────────────────────────────────────

local function findClosestTarget()
    local center = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
    local closest, bestDist = nil, math.huge

    for _, p in Players:GetPlayers() do
        if p ~= player and p.Character and p.Character:FindFirstChild("Head") then
            local head = p.Character.Head
            local screen, onScreen = camera:WorldToViewportPoint(head.Position)
            if onScreen then
                local dist = (Vector2.new(screen.X, screen.Y) - center).Magnitude
                if dist < Deepless.Aimbot.FOV and dist < bestDist then
                    bestDist = dist
                    closest = head
                end
            end
        end
    end

    return closest
end

-- ───────────────────────────────────────────────
--              Silent aim (raycast hook + sticky lock)
-- ───────────────────────────────────────────────

local oldNamecall
pcall(function()
    local mt = getrawmetatable(game)
    oldNamecall = mt.__namecall
    setreadonly(mt, false)

    mt.__namecall = newcclosure(function(self, ...)
        local args = {...}
        local method = getnamecallmethod()

        if Deepless.Aimbot.Enabled and method == "Raycast" then
            local target = Deepless.Aimbot.LockedTarget or findClosestTarget()
            if target then
                local origin = args[1]
                local dir = (target.Position - origin.Position).Unit * 10000
                args[2] = Ray.new(origin.Position, dir)
            end
        end

        return oldNamecall(self, unpack(args))
    end)

    setreadonly(mt, true)
end)

-- Main loop: sticky lock logic + smoothness + ESP + circle
RunService.RenderStepped:Connect(function()
    if not Deepless.Enabled then return end

    -- FOV circle
    circle.Position     = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
    circle.Radius       = Deepless.Aimbot.FOV * 0.42
    circle.Thickness    = Deepless.FOVCircle.Thickness
    circle.Transparency = Deepless.FOVCircle.Transparency
    circle.Color        = Deepless.FOVCircle.Color
    circle.Visible      = Deepless.FOVCircle.Enabled and Deepless.Aimbot.Enabled

    -- Sticky aimbot
    if Deepless.Aimbot.Enabled then
        if not Deepless.Aimbot.LockedTarget then
            -- Find new target only if no lock yet
            Deepless.Aimbot.LockedTarget = findClosestTarget()
        end

        local target = Deepless.Aimbot.LockedTarget
        if target and target.Parent then  -- check if still exists
            local goal = CFrame.lookAt(camera.CFrame.Position, target.Position)
            camera.CFrame = camera.CFrame:Lerp(goal, 1 - Deepless.Aimbot.Smoothness)  -- smoothness
        else
            -- Lost target → reset lock
            Deepless.Aimbot.LockedTarget = nil
        end
    else
        -- Toggle off → clear lock
        Deepless.Aimbot.LockedTarget = nil
    end

    -- ESP update (grey box scales with hitbox)
    if Deepless.ESP.Enabled then
        for _, p in Players:GetPlayers() do
            if p ~= player and p.Character and p.Character:FindFirstChild("HumanoidRootPart") and p.Character:FindFirstChild("Head") then
                local root = p.Character.HumanoidRootPart
                local head = p.Character.Head

                local root2D, rootVis = camera:WorldToViewportPoint(root.Position)
                local head2D, headVis = camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))

                if rootVis or headVis then
                    local boxSize = Deepless.HitboxExpander.Enabled and Deepless.HitboxExpander.Size or 5
                    local height = math.abs(head2D.Y - root2D.Y) * 1.3
                    local width  = height * 0.5 * (boxSize / 5)

                    local drawings = Deepless.Drawings[p] or {}
                    if not Deepless.Drawings[p] then
                        drawings.box = Drawing.new("Square")
                        drawings.box.Thickness = 1.8
                        drawings.box.Color = Color3.fromRGB(170, 170, 170)
                        drawings.box.Transparency = 1
                        drawings.box.Filled = false

                        drawings.name = Drawing.new("Text")
                        drawings.name.Size = 16          -- bigger
                        drawings.name.Center = true
                        drawings.name.Outline = true
                        drawings.name.Color = Color3.fromRGB(180, 180, 180)
                        drawings.name.Font = 2

                        drawings.hp = Drawing.new("Text")
                        drawings.hp.Size = 15
                        drawings.hp.Center = true
                        drawings.hp.Outline = true
                        drawings.hp.Color = Color3.fromRGB(180, 180, 180)
                        drawings.hp.Font = 2

                        Deepless.Drawings[p] = drawings
                    end

                    drawings.box.Size = Vector2.new(width, height)
                    drawings.box.Position = Vector2.new(root2D.X - width/2, root2D.Y - height/2)
                    drawings.box.Visible = true

                    drawings.name.Text = p.Name
                    drawings.name.Position = Vector2.new(root2D.X, root2D.Y - height/2 - 22)
                    drawings.name.Visible = true

                    local hp = p.Character:FindFirstChild("Humanoid") and math.floor(p.Character.Humanoid.Health) or "?"
                    drawings.hp.Text = "HP: " .. hp
                    drawings.hp.Position = Vector2.new(root2D.X, root2D.Y - height/2 - 38)
                    drawings.hp.Visible = true
                else
                    if Deepless.Drawings[p] then
                        for _, d in pairs(Deepless.Drawings[p]) do d.Visible = false end
                    end
                end
            end
        end
    end
end)

-- Hitbox expander
RunService.Heartbeat:Connect(function()
    if not Deepless.HitboxExpander.Enabled then return end

    for _, p in Players:GetPlayers() do
        if p ~= player and p.Character and p.Character:FindFirstChild("Head") then
            local head = p.Character.Head
            head.Size = Vector3.new(Deepless.HitboxExpander.Size, Deepless.HitboxExpander.Size, Deepless.HitboxExpander.Size)
            head.Transparency = 0.75
            head.CanCollide = false
        end
    end
end)

-- GUI
local sg = Instance.new("ScreenGui")
sg.Name = "DeeplessGUI"
sg.ResetOnSpawn = false
sg.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size       = UDim2.new(0, 340, 0, 420)
frame.Position   = UDim2.new(0.5, -170, 0.5, -210)
frame.BackgroundColor3 = Color3.fromRGB(24, 24, 34)
frame.BorderSizePixel = 0
frame.Active     = true
frame.Draggable  = true
frame.Parent     = sg

local uicorner = Instance.new("UICorner")
uicorner.CornerRadius = UDim.new(0, 12)
uicorner.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 40)
title.BackgroundTransparency = 1
title.Text = "Deepless"
title.TextColor3 = Color3.fromRGB(200, 160, 255)
title.TextSize = 24
title.Font = Enum.Font.GothamBold
title.Parent = frame

local close = Instance.new("TextButton")
close.Size = UDim2.new(0, 30, 0, 30)
close.Position = UDim2.new(1, -35, 0, 5)
close.BackgroundTransparency = 1
close.Text = "×"
close.TextColor3 = Color3.fromRGB(255, 100, 100)
close.TextSize = 22
close.Font = Enum.Font.GothamBold
close.Parent = frame

close.MouseButton1Click:Connect(function()
    Deepless.ShowGUI = not Deepless.ShowGUI
    frame.Visible = Deepless.ShowGUI
end)

-- Aimbot toggle
local aimBtn = Instance.new("TextButton")
aimBtn.Size = UDim2.new(0.88, 0, 0, 45)
aimBtn.Position = UDim2.new(0.06, 0, 0.12, 0)
aimBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 65)
aimBtn.Text = "Sticky Aimbot [Q]: OFF"
aimBtn.TextColor3 = Color3.new(1,1,1)
aimBtn.TextSize = 17
aimBtn.Font = Enum.Font.GothamSemibold
aimBtn.Parent = frame

local aimc = Instance.new("UICorner")
aimc.CornerRadius = UDim.new(0, 9)
aimc.Parent = aimBtn

aimBtn.MouseButton1Click:Connect(function()
    Deepless.Aimbot.Enabled = not Deepless.Aimbot.Enabled
    aimBtn.Text = "Sticky Aimbot [Q]: " .. (Deepless.Aimbot.Enabled and "ON" or "OFF")
    aimBtn.BackgroundColor3 = Deepless.Aimbot.Enabled and Color3.fromRGB(50, 180, 50) or Color3.fromRGB(45, 45, 65)
    if not Deepless.Aimbot.Enabled then
        Deepless.Aimbot.LockedTarget = nil  -- clear lock when off
    end
end)

-- Smoothness slider
local smoothTxt = Instance.new("TextLabel")
smoothTxt.Size = UDim2.new(0.88, 0, 0, 25)
smoothTxt.Position = UDim2.new(0.06, 0, 0.26, 0)
smoothTxt.BackgroundTransparency = 1
smoothTxt.Text = "Smoothness: 0.3"
smoothTxt.TextColor3 = Color3.new(1,1,1)
smoothTxt.TextSize = 16
smoothTxt.Font = Enum.Font.Gotham
smoothTxt.Parent = frame

local smoothBar = Instance.new("Frame")
smoothBar.Size = UDim2.new(0.88, 0, 0, 10)
smoothBar.Position = UDim2.new(0.06, 0, 0.33, 0)
smoothBar.BackgroundColor3 = Color3.fromRGB(50, 50, 70)
smoothBar.Parent = frame

local smoothFill = Instance.new("Frame")
smoothFill.Size = UDim2.new(0.3, 0, 1, 0)
smoothFill.BackgroundColor3 = Color3.fromRGB(160, 110, 255)
smoothFill.Parent = smoothBar

local smoothDragging = false

smoothBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        smoothDragging = true
        frame.Draggable = false
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        smoothDragging = false
        frame.Draggable = true
    end
end)

RunService.RenderStepped:Connect(function()
    if smoothDragging then
        local rel = math.clamp((mouse.X - smoothBar.AbsolutePosition.X) / smoothBar.AbsoluteSize.X, 0, 1)
        smoothFill.Size = UDim2.new(rel, 0, 1, 0)
        local val = rel * 1
        Deepless.Aimbot.Smoothness = val
        smoothTxt.Text = "Smoothness: " .. string.format("%.2f", val)
    end
end)

-- FOV slider (same fix)
local fovTxt = Instance.new("TextLabel")
fovTxt.Size = UDim2.new(0.88, 0, 0, 25)
fovTxt.Position = UDim2.new(0.06, 0, 0.40, 0)
fovTxt.BackgroundTransparency = 1
fovTxt.Text = "FOV: 135"
fovTxt.TextColor3 = Color3.new(1,1,1)
fovTxt.TextSize = 16
fovTxt.Font = Enum.Font.Gotham
fovTxt.Parent = frame

local fovBar = Instance.new("Frame")
fovBar.Size = UDim2.new(0.88, 0, 0, 10)
fovBar.Position = UDim2.new(0.06, 0, 0.47, 0)
fovBar.BackgroundColor3 = Color3.fromRGB(50, 50, 70)
fovBar.Parent = frame

local fovFill = Instance.new("Frame")
fovFill.Size = UDim2.new(0.35, 0, 1, 0)
fovFill.BackgroundColor3 = Color3.fromRGB(160, 110, 255)
fovFill.Parent = fovBar

local fovDragging = false

fovBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        fovDragging = true
        frame.Draggable = false
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        fovDragging = false
        frame.Draggable = true
    end
end)

RunService.RenderStepped:Connect(function()
    if fovDragging then
        local rel = math.clamp((mouse.X - fovBar.AbsolutePosition.X) / fovBar.AbsoluteSize.X, 0, 1)
        fovFill.Size = UDim2.new(rel, 0, 1, 0)
        local val = 60 + rel * 340
        Deepless.Aimbot.FOV = val
        fovTxt.Text = "FOV: " .. math.floor(val)
    end
end)

-- FPS toggle
local fpsBtn = Instance.new("TextButton")
fpsBtn.Size = UDim2.new(0.88, 0, 0, 45)
fpsBtn.Position = UDim2.new(0.06, 0, 0.58, 0)
fpsBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 65)
fpsBtn.Text = "FPS Booster [P]: OFF"
fpsBtn.TextColor3 = Color3.new(1,1,1)
fpsBtn.TextSize = 17
fpsBtn.Font = Enum.Font.GothamSemibold
fpsBtn.Parent = frame

local fpsc = Instance.new("UICorner")
fpsc.CornerRadius = UDim.new(0, 9)
fpsc.Parent = fpsBtn

fpsBtn.MouseButton1Click:Connect(function()
    Deepless.FPSBoost.Enabled = not Deepless.FPSBoost.Enabled
    fpsBtn.Text = "FPS Booster [P]: " .. (Deepless.FPSBoost.Enabled and "ON" or "OFF")
    fpsBtn.BackgroundColor3 = Deepless.FPSBoost.Enabled and Color3.fromRGB(50, 180, 50) or Color3.fromRGB(45, 45, 65)
    Lighting.GlobalShadows = not Deepless.FPSBoost.Enabled
    settings().Rendering.QualityLevel = Deepless.FPSBoost.Enabled and Enum.QualityLevel.Level01 or Enum.QualityLevel.Automatic
end)

-- Hitbox expander toggle
local hitBtn = Instance.new("TextButton")
hitBtn.Size = UDim2.new(0.88, 0, 0, 45)
hitBtn.Position = UDim2.new(0.06, 0, 0.72, 0)
hitBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 65)
hitBtn.Text = "Hitbox Expander [Y]: OFF"
hitBtn.TextColor3 = Color3.new(1,1,1)
hitBtn.TextSize = 17
hitBtn.Font = Enum.Font.GothamSemibold
hitBtn.Parent = frame

local hitc = Instance.new("UICorner")
hitc.CornerRadius = UDim.new(0, 9)
hitc.Parent = hitBtn

hitBtn.MouseButton1Click:Connect(function()
    Deepless.HitboxExpander.Enabled = not Deepless.HitboxExpander.Enabled
    hitBtn.Text = "Hitbox Expander [Y]: " .. (Deepless.HitboxExpander.Enabled and "ON" or "OFF")
    hitBtn.BackgroundColor3 = Deepless.HitboxExpander.Enabled and Color3.fromRGB(50, 180, 50) or Color3.fromRGB(45, 45, 65)
end)

-- ESP toggle
local espBtn = Instance.new("TextButton")
espBtn.Size = UDim2.new(0.88, 0, 0, 45)
espBtn.Position = UDim2.new(0.06, 0, 0.86, 0)
espBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 65)
espBtn.Text = "ESP Grey Box [L]: OFF"
espBtn.TextColor3 = Color3.new(1,1,1)
espBtn.TextSize = 17
espBtn.Font = Enum.Font.GothamSemibold
espBtn.Parent = frame

local espc = Instance.new("UICorner")
espc.CornerRadius = UDim.new(0, 9)
espc.Parent = espBtn

espBtn.MouseButton1Click:Connect(function()
    Deepless.ESP.Enabled = not Deepless.ESP.Enabled
    espBtn.Text = "ESP Grey Box [L]: " .. (Deepless.ESP.Enabled and "ON" or "OFF")
    espBtn.BackgroundColor3 = Deepless.ESP.Enabled and Color3.fromRGB(50, 180, 50) or Color3.fromRGB(45, 45, 65)
end)

-- Keybinds
UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end

    if input.KeyCode == Enum.KeyCode.Insert then
        Deepless.ShowGUI = not Deepless.ShowGUI
        frame.Visible = Deepless.ShowGUI
    elseif input.KeyCode == Deepless.Aimbot.ToggleKey then
        Deepless.Aimbot.Enabled = not Deepless.Aimbot.Enabled
        aimBtn.Text = "Sticky Aimbot [Q]: " .. (Deepless.Aimbot.Enabled and "ON" or "OFF")
        aimBtn.BackgroundColor3 = Deepless.Aimbot.Enabled and Color3.fromRGB(50, 180, 50) or Color3.fromRGB(45, 45, 65)
        if not Deepless.Aimbot.Enabled then
            Deepless.Aimbot.LockedTarget = nil
        end
    elseif input.KeyCode == Deepless.FPSBoost.ToggleKey then
        Deepless.FPSBoost.Enabled = not Deepless.FPSBoost.Enabled
        fpsBtn.Text = "FPS Booster [P]: " .. (Deepless.FPSBoost.Enabled and "ON" or "OFF")
        fpsBtn.BackgroundColor3 = Deepless.FPSBoost.Enabled and Color3.fromRGB(50, 180, 50) or Color3.fromRGB(45, 45, 65)
        Lighting.GlobalShadows = not Deepless.FPSBoost.Enabled
        settings().Rendering.QualityLevel = Deepless.FPSBoost.Enabled and Enum.QualityLevel.Level01 or Enum.QualityLevel.Automatic
    elseif input.KeyCode == Deepless.HitboxExpander.ToggleKey then
        Deepless.HitboxExpander.Enabled = not Deepless.HitboxExpander.Enabled
        hitBtn.Text = "Hitbox Expander [Y]: " .. (Deepless.HitboxExpander.Enabled and "ON" or "OFF")
        hitBtn.BackgroundColor3 = Deepless.HitboxExpander.Enabled and Color3.fromRGB(50, 180, 50) or Color3.fromRGB(45, 45, 65)
    elseif input.KeyCode == Deepless.ESP.ToggleKey then
        Deepless.ESP.Enabled = not Deepless.ESP.Enabled
        espBtn.Text = "ESP Grey Box [L]: " .. (Deepless.ESP.Enabled and "ON" or "OFF")
        espBtn.BackgroundColor3 = Deepless.ESP.Enabled and Color3.fromRGB(50, 180, 50) or Color3.fromRGB(45, 45, 65)
    end
end)

-- Cleanup
Players.PlayerRemoving:Connect(function(p)
    if Deepless.Drawings[p] then
        for _, d in pairs(Deepless.Drawings[p]) do d:Remove() end
        Deepless.Drawings[p] = nil
    end
end)

print("[Deepless] Loaded - Sticky aimbot + smoothness slider + grey ESP")
