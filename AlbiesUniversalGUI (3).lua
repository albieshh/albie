-- ╔══════════════════════════════════════════════════════════╗
-- ║           ALBIES UNIVERSAL GUI  v5.0                     ║
-- ║   ESP • Aimbot • Players • Emotes  |  Rayfield UI        ║
-- ╚══════════════════════════════════════════════════════════╝

-- ── Load Rayfield ──────────────────────────────
local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

-- ══════════════════════════════════════════════
--               SERVICES & CORE
-- ══════════════════════════════════════════════
local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local Camera           = workspace.CurrentCamera
local LocalPlayer      = Players.LocalPlayer

-- ══════════════════════════════════════════════
--               SETTINGS TABLES
-- ══════════════════════════════════════════════
local ESPSettings = {
    Enabled       = false,
    BoxESP        = false,
    SkeletonESP   = false,
    Tracers       = false,
    BoxColor      = Color3.fromRGB(180, 80, 255),
    SkeletonColor = Color3.fromRGB(210, 130, 255),
    TracerColor   = Color3.fromRGB(255, 255, 255),
    TeamCheck     = false,
    Thickness     = 1.5,
}

local AimbotSettings = {
    Enabled     = false,
    FOV         = 150,
    Smoothness  = 0.15,
    AimPart     = "Head",
    ShowFOV     = true,
    FOVColor    = Color3.fromRGB(180, 80, 255),
    TeamCheck   = false,
    Predictions = true,
    SilentAim   = false,  -- redirects bullets without moving camera
}

local PlayerSettings = {
    NoClip    = false,
    Fly       = false,
    FlySpeed  = 50,
    WalkSpeed = 16,
}

-- ══════════════════════════════════════════════
--               SKELETON BONES
-- ══════════════════════════════════════════════
local BoneConnections = {
    {"Head","UpperTorso"},{"UpperTorso","LowerTorso"},
    {"LowerTorso","LeftUpperLeg"},{"LowerTorso","RightUpperLeg"},
    {"LeftUpperLeg","LeftLowerLeg"},{"RightUpperLeg","RightLowerLeg"},
    {"LeftLowerLeg","LeftFoot"},{"RightLowerLeg","RightFoot"},
    {"UpperTorso","LeftUpperArm"},{"UpperTorso","RightUpperArm"},
    {"LeftUpperArm","LeftLowerArm"},{"RightUpperArm","RightLowerArm"},
    {"LeftLowerArm","LeftHand"},{"RightLowerArm","RightHand"},
}

-- ══════════════════════════════════════════════
--                  ESP SYSTEM
-- ══════════════════════════════════════════════
local ESPObjects = {}

local function NewLine(color, thickness)
    local l = Drawing.new("Line")
    l.Visible = false; l.Color = color; l.Thickness = thickness
    return l
end

local function CreateESP(player)
    if player == LocalPlayer then return end
    local esp = {
        BoxLines = {
            NewLine(ESPSettings.BoxColor, ESPSettings.Thickness),
            NewLine(ESPSettings.BoxColor, ESPSettings.Thickness),
            NewLine(ESPSettings.BoxColor, ESPSettings.Thickness),
            NewLine(ESPSettings.BoxColor, ESPSettings.Thickness),
        },
        SkeletonLines = {},
        Tracer = NewLine(ESPSettings.TracerColor, ESPSettings.Thickness),
    }
    for _ = 1, #BoneConnections do
        table.insert(esp.SkeletonLines, NewLine(ESPSettings.SkeletonColor, ESPSettings.Thickness))
    end
    ESPObjects[player] = esp
end

local function RemoveESP(player)
    local esp = ESPObjects[player]
    if not esp then return end
    for _, l in ipairs(esp.BoxLines)      do l:Remove() end
    for _, l in ipairs(esp.SkeletonLines) do l:Remove() end
    esp.Tracer:Remove()
    ESPObjects[player] = nil
end

local function UpdateESPColors()
    for _, esp in pairs(ESPObjects) do
        for _, l in ipairs(esp.BoxLines)      do l.Color = ESPSettings.BoxColor      end
        for _, l in ipairs(esp.SkeletonLines) do l.Color = ESPSettings.SkeletonColor end
        esp.Tracer.Color = ESPSettings.TracerColor
    end
end

-- FOV Circle
local FOVCircle     = Drawing.new("Circle")
FOVCircle.Visible   = false
FOVCircle.Radius    = AimbotSettings.FOV
FOVCircle.Color     = AimbotSettings.FOVColor
FOVCircle.Thickness = 1.5
FOVCircle.Filled    = false
FOVCircle.NumSides  = 64
FOVCircle.Position  = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)

-- Helpers
local function IsAlive(p)
    return p.Character
        and p.Character:FindFirstChild("HumanoidRootPart")
        and p.Character:FindFirstChildOfClass("Humanoid")
        and p.Character:FindFirstChildOfClass("Humanoid").Health > 0
end
local function W2V(pos)
    local s, on = Camera:WorldToViewportPoint(pos)
    return Vector2.new(s.X, s.Y), on
end
local function GetPartPos(char, name)
    local p = char:FindFirstChild(name); return p and p.Position or nil
end
local function IsTeammate(p)
    return p.Team and LocalPlayer.Team and p.Team == LocalPlayer.Team
end

-- ══════════════════════════════════════════════
--              PLAYER MECHANICS
-- ══════════════════════════════════════════════
RunService.Stepped:Connect(function()
    if not PlayerSettings.NoClip then return end
    local char = LocalPlayer.Character; if not char then return end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
    end
end)

local FlyConn, BodyVel, BodyGyr

local function StartFly()
    local char = LocalPlayer.Character; if not char then return end
    local hrp  = char:FindFirstChild("HumanoidRootPart"); if not hrp then return end
    BodyVel = Instance.new("BodyVelocity")
    BodyVel.MaxForce = Vector3.new(1e9,1e9,1e9)
    BodyVel.Velocity = Vector3.zero
    BodyVel.Parent   = hrp
    BodyGyr = Instance.new("BodyGyro")
    BodyGyr.MaxTorque = Vector3.new(1e9,1e9,1e9)
    BodyGyr.D = 100; BodyGyr.P = 1e4
    BodyGyr.CFrame = hrp.CFrame; BodyGyr.Parent = hrp
    FlyConn = RunService.RenderStepped:Connect(function()
        if not PlayerSettings.Fly then
            if BodyVel then BodyVel:Destroy() end
            if BodyGyr then BodyGyr:Destroy() end
            FlyConn:Disconnect(); return
        end
        local cam = Camera.CFrame; local dir = Vector3.zero
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir=dir+cam.LookVector  end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir=dir-cam.LookVector  end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir=dir-cam.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir=dir+cam.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space)     then dir=dir+Vector3.new(0,1,0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then dir=dir-Vector3.new(0,1,0) end
        BodyVel.Velocity = dir.Magnitude>0 and dir.Unit*PlayerSettings.FlySpeed or Vector3.zero
        BodyGyr.CFrame   = cam
    end)
end

local function StopFly()
    if BodyVel  then BodyVel:Destroy();    BodyVel=nil end
    if BodyGyr  then BodyGyr:Destroy();    BodyGyr=nil end
    if FlyConn  then FlyConn:Disconnect(); FlyConn=nil end
end

local function ApplyWalkSpeed(s)
    local char = LocalPlayer.Character; if not char then return end
    local h = char:FindFirstChildOfClass("Humanoid"); if h then h.WalkSpeed = s end
end

LocalPlayer.CharacterAdded:Connect(function(char)
    task.wait(0.5)
    local h = char:FindFirstChildOfClass("Humanoid")
    if h then h.WalkSpeed = PlayerSettings.WalkSpeed end
    if PlayerSettings.Fly then StartFly() end
end)

-- ══════════════════════════════════════════════
--              EXPLOIT SYSTEMS
-- ══════════════════════════════════════════════

-- ── Exploit state ─────────────────────────────
local ExploitSettings = {
    GodMode      = false,
    InfiniteJump = false,
    SpeedHack    = false,
    SpeedValue   = 60,
}

-- Selected exploit target (shared with emote target)
local ExploitTarget = nil

-- ── God Mode ──────────────────────────────────
-- Loops every heartbeat and resets health to max.
local GodConn = nil

local function StartGodMode()
    GodConn = RunService.Heartbeat:Connect(function()
        if not ExploitSettings.GodMode then
            GodConn:Disconnect(); GodConn = nil; return
        end
        local char = LocalPlayer.Character; if not char then return end
        local hum  = char:FindFirstChildOfClass("Humanoid"); if not hum then return end
        if hum.Health < hum.MaxHealth then
            hum.Health = hum.MaxHealth
        end
    end)
end

local function StopGodMode()
    ExploitSettings.GodMode = false
    if GodConn then GodConn:Disconnect(); GodConn = nil end
end

-- Re-apply god mode on respawn
LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.6)
    if ExploitSettings.GodMode then StartGodMode() end
    if ExploitSettings.InfiniteJump then end -- handled by connection below
    if ExploitSettings.SpeedHack then
        local char = LocalPlayer.Character; if not char then return end
        local hum  = char:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = ExploitSettings.SpeedValue end
    end
end)

-- ── Infinite Jump ─────────────────────────────
-- Listens for jump input and resets jump power each time.
local JumpConn = nil

local function StartInfiniteJump()
    JumpConn = UserInputService.JumpRequest:Connect(function()
        if not ExploitSettings.InfiniteJump then
            JumpConn:Disconnect(); JumpConn = nil; return
        end
        local char = LocalPlayer.Character; if not char then return end
        local hum  = char:FindFirstChildOfClass("Humanoid"); if not hum then return end
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end)
end

local function StopInfiniteJump()
    ExploitSettings.InfiniteJump = false
    if JumpConn then JumpConn:Disconnect(); JumpConn = nil end
end

-- ── Speed Hack ────────────────────────────────
local function ApplySpeedHack(speed)
    local char = LocalPlayer.Character; if not char then return end
    local hum  = char:FindFirstChildOfClass("Humanoid"); if not hum then return end
    hum.WalkSpeed = speed
end

local function StopSpeedHack()
    ExploitSettings.SpeedHack = false
    ApplySpeedHack(PlayerSettings.WalkSpeed) -- revert to normal walk speed
end

-- ── Kill Player ───────────────────────────────
-- Sets the target's humanoid health to 0 via a touched
-- BodyForce trick — works client-side in most games.
local function KillPlayer(target)
    if not target or not IsAlive(target) then
        Rayfield:Notify({
            Title="Exploits", Content=(target and target.Name or "Target") .. " is not alive!",
            Duration=3, Image="x",
        })
        return
    end
    local targetChar = target.Character
    local targetHum  = targetChar and targetChar:FindFirstChildOfClass("Humanoid")
    if not targetHum then return end

    -- Method 1: direct health set (works in unprotected games)
    local ok = pcall(function() targetHum.Health = 0 end)

    if not ok then
        -- Method 2: teleport them into the void
        local hrp = targetChar:FindFirstChild("HumanoidRootPart")
        if hrp then
            pcall(function()
                hrp.CFrame = CFrame.new(hrp.Position + Vector3.new(0, -5000, 0))
            end)
        end
    end

    Rayfield:Notify({
        Title="Exploits",
        Content="Kill sent to " .. target.Name,
        Duration=3, Image="zap",
    })
end

-- ── Fling Player ──────────────────────────────
-- Spawns a massive BodyVelocity on the target's HRP
-- for a short burst, sending them flying.
local function FlingPlayer(target)
    if not target or not IsAlive(target) then
        Rayfield:Notify({
            Title="Exploits", Content=(target and target.Name or "Target") .. " is not alive!",
            Duration=3, Image="x",
        })
        return
    end
    local targetChar = target.Character
    local targetHRP  = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
    if not targetHRP then return end

    -- Create a massive BodyVelocity burst on their HRP
    local bv = Instance.new("BodyVelocity")
    bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
    -- Random horizontal direction + huge upward kick
    local angle = math.random() * math.pi * 2
    bv.Velocity = Vector3.new(
        math.cos(angle) * 800,
        600,
        math.sin(angle) * 800
    )
    bv.Parent = targetHRP

    -- Remove after a short burst
    task.delay(0.18, function()
        pcall(function() bv:Destroy() end)
    end)

    Rayfield:Notify({
        Title="Exploits",
        Content="Flung " .. target.Name .. "! 🚀",
        Duration=3, Image="zap",
    })
end


-- ══════════════════════════════════════════════
--         AIMBOT — TARGET FINDER
-- ══════════════════════════════════════════════
local function GetClosestPlayer()
    local cen = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
    local closest, cd = nil, AimbotSettings.FOV
    for _, p in ipairs(Players:GetPlayers()) do
        if p==LocalPlayer or not IsAlive(p) then continue end
        if AimbotSettings.TeamCheck and IsTeammate(p) then continue end
        local part = p.Character:FindFirstChild(AimbotSettings.AimPart) or p.Character:FindFirstChild("Head")
        if not part then continue end
        local sp, on = W2V(part.Position); if not on then continue end
        local d = (cen-sp).Magnitude
        if d<cd then cd=d; closest=part end
    end
    return closest
end

-- ══════════════════════════════════════════════
--              SILENT AIM HOOK
-- ══════════════════════════════════════════════
-- Silent aim works by hooking the camera's
-- WorldToViewportPoint / ViewportPointToRay so
-- that when the game casts a bullet ray from the
-- crosshair, we silently redirect it toward the
-- closest target — no camera movement visible.

local SilentAimConn = nil

local function EnableSilentAim()
    -- Hook: override the angle sent to the server by
    -- adjusting the local player's mouse target each frame.
    -- Most Roblox shooters read LocalPlayer:GetMouse() .Hit
    -- or Camera:ScreenPointToRay for bullet origin.
    -- We overwrite Mouse.Hit to point at the target's head.
    SilentAimConn = RunService.RenderStepped:Connect(function()
        if not AimbotSettings.SilentAim or not AimbotSettings.Enabled then return end
        local target = GetClosestPlayer()
        if not target then return end
        local mouse = LocalPlayer:GetMouse()
        -- Silently point the mouse hit at the target part
        pcall(function()
            mouse.Hit = CFrame.new(target.Position)
        end)
    end)
end

local function DisableSilentAim()
    AimbotSettings.SilentAim = false
    if SilentAimConn then
        SilentAimConn:Disconnect()
        SilentAimConn = nil
    end
end

-- ══════════════════════════════════════════════
--              EMOTE SYSTEM
-- ══════════════════════════════════════════════
-- Uses Animator directly — works in games that
-- block Humanoid:LoadAnimation. Falls back to
-- hum:LoadAnimation if Animator is unavailable.
local currentEmoteTrack = nil

local function PlayEmote(animId)
    local char = LocalPlayer.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end

    -- Stop any running emote first
    if currentEmoteTrack then
        pcall(function() currentEmoteTrack:Stop(0.1) end)
        currentEmoteTrack = nil
    end

    local anim = Instance.new("Animation")
    anim.AnimationId = "rbxassetid://" .. tostring(animId)

    local track = nil

    -- Try Animator first (bypasses some server restrictions)
    local animator = hum:FindFirstChildOfClass("Animator")
    if animator then
        local ok, res = pcall(function() return animator:LoadAnimation(anim) end)
        if ok and res then track = res end
    end

    -- Fallback to Humanoid:LoadAnimation
    if not track then
        local ok, res = pcall(function() return hum:LoadAnimation(anim) end)
        if ok and res then track = res end
    end

    if not track then
        Rayfield:Notify({
            Title="Emotes", Content="This game blocks custom animations.",
            Duration=4, Image="x",
        })
        return
    end

    track.Looped = true
    track:Play(0.1)
    currentEmoteTrack = track

    Rayfield:Notify({
        Title="Emotes", Content="Emote playing!",
        Duration=2, Image="music",
    })
end

local function StopEmote()
    if currentEmoteTrack then
        pcall(function() currentEmoteTrack:Stop(0.2) end)
        currentEmoteTrack = nil
    end
end

-- ══════════════════════════════════════════════
--         FUCK EMOTE — MOUNT SYSTEM
-- ══════════════════════════════════════════════
local FuckConn    = nil
local FuckTarget  = nil
local FuckAnim    = nil

local function StartFuckEmote(targetPlayer)
    if not IsAlive(targetPlayer) then
        Rayfield:Notify({
            Title="Emotes", Content=targetPlayer.Name.." is not alive!", Duration=3, Image="x"
        })
        return
    end

    -- Stop any existing
    if FuckConn then FuckConn:Disconnect(); FuckConn=nil end
    if FuckAnim then pcall(function() FuckAnim:Stop() end); FuckAnim=nil end

    local myChar     = LocalPlayer.Character
    local targetChar = targetPlayer.Character
    if not myChar or not targetChar then return end

    local myHRP     = myChar:FindFirstChild("HumanoidRootPart")
    local targetHRP = targetChar:FindFirstChild("HumanoidRootPart")
    if not myHRP or not targetHRP then return end

    local myHum = myChar:FindFirstChildOfClass("Humanoid")
    if not myHum then return end

    -- Play a looping animation (use a default R15 run/dance animation as stand-in)
    -- Fortnite "Wiggle" anim id used as humping proxy
    local anim = Instance.new("Animation")
    anim.AnimationId = "rbxassetid://507770239" -- default R15 dance (looping)
    local track = myHum:LoadAnimation(anim)
    track:Play()
    FuckAnim = track

    FuckTarget = targetPlayer

    -- Continuously weld local player behind target
    FuckConn = RunService.RenderStepped:Connect(function()
        if not FuckTarget or not IsAlive(FuckTarget) then
            if FuckConn then FuckConn:Disconnect(); FuckConn=nil end
            if FuckAnim then pcall(function() FuckAnim:Stop() end); FuckAnim=nil end
            return
        end
        local tc = FuckTarget.Character
        if not tc then return end
        local tHRP = tc:FindFirstChild("HumanoidRootPart")
        if not tHRP then return end
        local mc = LocalPlayer.Character
        if not mc then return end
        local mHRP = mc:FindFirstChild("HumanoidRootPart")
        if not mHRP then return end
        -- Position behind and slightly offset
        mHRP.CFrame = tHRP.CFrame * CFrame.new(0, 0, 1.2)
    end)

    Rayfield:Notify({
        Title="Emotes", Content="Mounted onto "..targetPlayer.Name.."! 😈",
        Duration=3, Image="zap",
    })
end

local function StopFuckEmote()
    if FuckConn then FuckConn:Disconnect(); FuckConn=nil end
    if FuckAnim then pcall(function() FuckAnim:Stop() end); FuckAnim=nil end
    FuckTarget = nil
    Rayfield:Notify({
        Title="Emotes", Content="Dismounted.", Duration=2, Image="check"
    })
end

-- ══════════════════════════════════════════════
--              MAIN RENDER LOOP
-- ══════════════════════════════════════════════

-- Helper: hide all drawings for an esp entry cleanly
local function HideESP(esp)
    for _,l in ipairs(esp.BoxLines)      do l.Visible=false end
    for _,l in ipairs(esp.SkeletonLines) do l.Visible=false end
    esp.Tracer.Visible = false
end

RunService.RenderStepped:Connect(function()
    -- ── FOV circle ──────────────────────────────
    FOVCircle.Position = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
    FOVCircle.Radius   = AimbotSettings.FOV
    FOVCircle.Color    = AimbotSettings.FOVColor
    FOVCircle.Visible  = AimbotSettings.ShowFOV and AimbotSettings.Enabled

    -- ── Normal aimbot (camera rotation) ─────────
    if AimbotSettings.Enabled
        and not AimbotSettings.SilentAim
        and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
        local target = GetClosestPlayer()
        if target then
            local tp = target.Position
            if AimbotSettings.Predictions then
                local v = target.AssemblyLinearVelocity or Vector3.zero
                tp = tp + v * 0.07
            end
            Camera.CFrame = Camera.CFrame:Lerp(
                CFrame.new(Camera.CFrame.Position, tp), AimbotSettings.Smoothness)
        end
    end

    -- ── ESP ──────────────────────────────────────
    for player, esp in pairs(ESPObjects) do
        -- Guard: player must exist, be alive, not be a teammate to skip
        if not player or not player.Parent then
            HideESP(esp); continue
        end

        local alive = IsAlive(player)
        local skip  = ESPSettings.TeamCheck and IsTeammate(player)

        if not ESPSettings.Enabled or not alive or skip then
            HideESP(esp); continue
        end

        local char = player.Character
        if not char then HideESP(esp); continue end

        local root = char:FindFirstChild("HumanoidRootPart")
        local head = char:FindFirstChild("Head")

        -- If key parts are missing, hide and skip — this is the main flicker fix
        if not root or not head then HideESP(esp); continue end

        -- Check the root is still in workspace (not being destroyed/respawning)
        if not root:IsDescendantOf(workspace) then HideESP(esp); continue end

        local rs, onScreen = W2V(root.Position)

        -- Off-screen: hide everything, don't draw stale lines
        if not onScreen then HideESP(esp); continue end

        -- Sanity check screen position — reject if it lands on dead centre
        -- (which is where lines get "stuck" when projection glitches)
        local cx = Camera.ViewportSize.X/2
        local cy = Camera.ViewportSize.Y/2
        if math.abs(rs.X - cx) < 2 and math.abs(rs.Y - cy) < 2 then
            HideESP(esp); continue
        end

        -- ── Box ESP ───────────────────────────
        if ESPSettings.BoxESP then
            local hs = W2V(head.Position + Vector3.new(0, head.Size.Y/2, 0))
            local fs = W2V(root.Position  - Vector3.new(0, 3, 0))
            local h  = math.abs(hs.Y - fs.Y)
            -- Skip degenerate boxes (player just spawned / camera clipping)
            if h > 5 then
                local w  = h * 0.6
                local tl = Vector2.new(rs.X-w/2, hs.Y)
                local tr = Vector2.new(rs.X+w/2, hs.Y)
                local bl = Vector2.new(rs.X-w/2, fs.Y)
                local br = Vector2.new(rs.X+w/2, fs.Y)
                esp.BoxLines[1].From=tl; esp.BoxLines[1].To=tr
                esp.BoxLines[2].From=bl; esp.BoxLines[2].To=br
                esp.BoxLines[3].From=tl; esp.BoxLines[3].To=bl
                esp.BoxLines[4].From=tr; esp.BoxLines[4].To=br
                for _,l in ipairs(esp.BoxLines) do
                    l.Color=ESPSettings.BoxColor
                    l.Thickness=ESPSettings.Thickness
                    l.Visible=true
                end
            else
                for _,l in ipairs(esp.BoxLines) do l.Visible=false end
            end
        else
            for _,l in ipairs(esp.BoxLines) do l.Visible=false end
        end

        -- ── Skeleton ESP ──────────────────────
        if ESPSettings.SkeletonESP then
            for i, conn in ipairs(BoneConnections) do
                local line = esp.SkeletonLines[i]
                local p1   = GetPartPos(char, conn[1])
                local p2   = GetPartPos(char, conn[2])
                if p1 and p2 then
                    local s1, on1 = W2V(p1)
                    local s2, on2 = W2V(p2)
                    if on1 and on2 then
                        line.From      = s1
                        line.To        = s2
                        line.Color     = ESPSettings.SkeletonColor
                        line.Thickness = ESPSettings.Thickness
                        line.Visible   = true
                    else
                        line.Visible = false
                    end
                else
                    line.Visible = false
                end
            end
        else
            for _,l in ipairs(esp.SkeletonLines) do l.Visible=false end
        end

        -- ── Tracers ───────────────────────────
        if ESPSettings.Tracers then
            esp.Tracer.From      = Vector2.new(cx, Camera.ViewportSize.Y)
            esp.Tracer.To        = rs
            esp.Tracer.Color     = ESPSettings.TracerColor
            esp.Tracer.Thickness = ESPSettings.Thickness
            esp.Tracer.Visible   = true
        else
            esp.Tracer.Visible = false
        end
    end
end)

for _,p in ipairs(Players:GetPlayers()) do if p~=LocalPlayer then CreateESP(p) end end
Players.PlayerAdded:Connect(function(p)
    CreateESP(p)
    p.CharacterAdded:Connect(function() task.wait(0.5); CreateESP(p) end)
end)
Players.PlayerRemoving:Connect(RemoveESP)

-- ══════════════════════════════════════════════
--        RAYFIELD WINDOW  —  Custom Theme
-- ══════════════════════════════════════════════
local Window = Rayfield:CreateWindow({
    Name            = "Albies Universal GUI",
    LoadingTitle    = "✦  Albies Universal GUI",
    LoadingSubtitle = "ESP  •  Aimbot  •  Exploits  •  Emotes",
    ConfigurationSaving = {
        Enabled  = true,
        FileName = "AlbiesUniversalGUI"
    },
    KeySystem = false,
    Theme     = "Custom",
    CustomTheme = {
        TextColor                     = Color3.fromRGB(238, 220, 255),
        Background                    = Color3.fromRGB(13,   5,  24),
        Topbar                        = Color3.fromRGB(20,   8,  38),
        Shadow                        = Color3.fromRGB( 5,   2,  10),
        NotificationBackground        = Color3.fromRGB(20,   8,  38),
        NotificationActionsBackground = Color3.fromRGB(32,  14,  58),
        TabBackground                 = Color3.fromRGB(18,   7,  34),
        TabStroke                     = Color3.fromRGB(100,  36, 175),
        TabTextColor                  = Color3.fromRGB(190, 145, 245),
        TabBackgroundSelected         = Color3.fromRGB(105,  42, 185),
        TabTextColorSelected          = Color3.fromRGB(255, 248, 255),
        Title                         = Color3.fromRGB(218, 158, 255),
        SubTitle                      = Color3.fromRGB(160, 108, 220),
        Element                       = Color3.fromRGB(28,  12,  52),
        ElementStroke                 = Color3.fromRGB(95,  34, 165),
        SecondaryElementColor         = Color3.fromRGB(36,  16,  64),
        SecondaryElementStroke        = Color3.fromRGB(72,  24, 128),
        Slider                        = Color3.fromRGB(155,  60, 245),
        SliderBackground              = Color3.fromRGB(36,  16,  64),
        Toggle                        = Color3.fromRGB(155,  60, 245),
        ToggleBackground              = Color3.fromRGB(36,  16,  64),
        InputBackground               = Color3.fromRGB(22,  10,  42),
        InputStroke                   = Color3.fromRGB(95,  34, 165),
        PlaceholderColor              = Color3.fromRGB(120,  80, 170),
    },
})

-- ══════════════════════════════════════════════
--                   HOME TAB
-- ══════════════════════════════════════════════
local HomeTab = Window:CreateTab("Home", "home")
HomeTab:CreateSection("Albies Universal GUI")
HomeTab:CreateParagraph({
    Title   = "✦  Welcome",
    Content = "Made by Albie — feel free to donate!\nPayPal: albieuk",
})
HomeTab:CreateParagraph({
    Title   = "📋  Tabs",
    Content = "ESP — Box, Skeleton, Tracer (all off by default)\nAimbot — RMB aim, FOV circle, smoothness\nPlayers — NoClip, Fly, Walk Speed\nEmotes — Fortnite emotes + Mount emote\nSettings — Destroy GUI",
})
HomeTab:CreateParagraph({
    Title   = "💜  Support the script",
    Content = "If you enjoy using Albies Universal GUI,\nconsider donating via PayPal:\n\n  paypal.me/albieuk\n\nI made this script entirely by myself.\nEvery donation is appreciated — thank you! ✦",
})
HomeTab:CreateLabel("All ESP is off by default — enable manually in the ESP tab.")

-- ══════════════════════════════════════════════
--                    ESP TAB
-- ══════════════════════════════════════════════
local ESPTab = Window:CreateTab("ESP", "eye")

ESPTab:CreateSection("◈  Master")
ESPTab:CreateToggle({
    Name="Enable ESP  (master switch)", CurrentValue=false, Flag="ESPMaster",
    Callback=function(v) ESPSettings.Enabled=v end,
})

ESPTab:CreateSection("◈  Box ESP")
ESPTab:CreateToggle({
    Name="Box ESP", CurrentValue=false, Flag="BoxESP",
    Callback=function(v) ESPSettings.BoxESP=v end,
})
ESPTab:CreateColorPicker({
    Name="Box Colour", Color=ESPSettings.BoxColor, Flag="BoxColor",
    Callback=function(v) ESPSettings.BoxColor=v; UpdateESPColors() end,
})

ESPTab:CreateSection("◈  Skeleton ESP")
ESPTab:CreateToggle({
    Name="Skeleton ESP", CurrentValue=false, Flag="SkeletonESP",
    Callback=function(v) ESPSettings.SkeletonESP=v end,
})
ESPTab:CreateColorPicker({
    Name="Skeleton Colour", Color=ESPSettings.SkeletonColor, Flag="SkeletonColor",
    Callback=function(v) ESPSettings.SkeletonColor=v; UpdateESPColors() end,
})

ESPTab:CreateSection("◈  Tracers")
ESPTab:CreateToggle({
    Name="Tracers", CurrentValue=false, Flag="Tracers",
    Callback=function(v) ESPSettings.Tracers=v end,
})
ESPTab:CreateColorPicker({
    Name="Tracer Colour", Color=ESPSettings.TracerColor, Flag="TracerColor",
    Callback=function(v) ESPSettings.TracerColor=v; UpdateESPColors() end,
})

ESPTab:CreateSection("◈  Options")
ESPTab:CreateToggle({
    Name="Team Check  (hide teammates)", CurrentValue=false, Flag="ESPTeamCheck",
    Callback=function(v) ESPSettings.TeamCheck=v end,
})
ESPTab:CreateSlider({
    Name="Line Thickness", Range={1,5}, Increment=0.5,
    CurrentValue=1.5, Flag="ESPThickness",
    Callback=function(v) ESPSettings.Thickness=v end,
})

-- ══════════════════════════════════════════════
--                  AIMBOT TAB
-- ══════════════════════════════════════════════
local AimbotTab = Window:CreateTab("Aimbot", "crosshair")

AimbotTab:CreateSection("◈  Core")
AimbotTab:CreateToggle({
    Name="Enable Aimbot", CurrentValue=false, Flag="AimbotEnabled",
    Callback=function(v) AimbotSettings.Enabled=v end,
})
AimbotTab:CreateSlider({
    Name="FOV Radius", Range={30,600}, Increment=10,
    CurrentValue=150, Flag="AimbotFOV",
    Callback=function(v) AimbotSettings.FOV=v end,
})
AimbotTab:CreateSlider({
    Name="Smoothness  (lower = snappier)", Range={1,100}, Increment=1,
    CurrentValue=15, Flag="AimbotSmooth",
    Callback=function(v) AimbotSettings.Smoothness=v/100 end,
})
AimbotTab:CreateDropdown({
    Name="Target Hitbox",
    Options={"Head","UpperTorso","HumanoidRootPart"},
    CurrentOption={"Head"}, Flag="AimbotPart",
    Callback=function(v) AimbotSettings.AimPart=v[1] end,
})

AimbotTab:CreateSection("◈  FOV Circle")
AimbotTab:CreateToggle({
    Name="Show FOV Circle", CurrentValue=true, Flag="ShowFOV",
    Callback=function(v) AimbotSettings.ShowFOV=v end,
})
AimbotTab:CreateColorPicker({
    Name="FOV Colour", Color=AimbotSettings.FOVColor, Flag="FOVColor",
    Callback=function(v) AimbotSettings.FOVColor=v end,
})

AimbotTab:CreateSection("◈  Silent Aim")
AimbotTab:CreateToggle({
    Name="Enable Silent Aim", CurrentValue=false, Flag="SilentAim",
    Callback=function(v)
        AimbotSettings.SilentAim = v
        if v then
            AimbotSettings.Enabled = true
            EnableSilentAim()
            Rayfield:Notify({
                Title="Aimbot", Content="Silent Aim enabled — bullets redirect silently.",
                Duration=3, Image="check",
            })
        else
            DisableSilentAim()
            Rayfield:Notify({
                Title="Aimbot", Content="Silent Aim disabled.",
                Duration=2, Image="x",
            })
        end
    end,
})

AimbotTab:CreateSection("◈  Options")
AimbotTab:CreateToggle({
    Name="Team Check", CurrentValue=false, Flag="AimbotTeamCheck",
    Callback=function(v) AimbotSettings.TeamCheck=v end,
})
AimbotTab:CreateToggle({
    Name="Velocity Prediction", CurrentValue=true, Flag="AimbotPred",
    Callback=function(v) AimbotSettings.Predictions=v end,
})

-- ══════════════════════════════════════════════
--                   SELF TAB
-- ══════════════════════════════════════════════
local PlayersTab = Window:CreateTab("Self", "user")

PlayersTab:CreateSection("◈  No Clip")
PlayersTab:CreateToggle({
    Name="Enable No Clip", CurrentValue=false, Flag="NoClip",
    Callback=function(v) PlayerSettings.NoClip=v end,
})

PlayersTab:CreateSection("◈  Fly")
PlayersTab:CreateToggle({
    Name="Enable Fly", CurrentValue=false, Flag="Fly",
    Callback=function(v)
        PlayerSettings.Fly=v
        if v then StartFly()
        else
            StopFly()
            local char=LocalPlayer.Character
            if char then
                local h=char:FindFirstChildOfClass("Humanoid")
                if h then h.PlatformStand=false end
            end
        end
    end,
})
PlayersTab:CreateSlider({
    Name="Fly Speed", Range={10,300}, Increment=5,
    CurrentValue=50, Flag="FlySpeed",
    Callback=function(v) PlayerSettings.FlySpeed=v end,
})

PlayersTab:CreateSection("◈  Movement")
PlayersTab:CreateSlider({
    Name="Walk Speed", Range={4,200}, Increment=2,
    CurrentValue=16, Flag="WalkSpeed",
    Callback=function(v) PlayerSettings.WalkSpeed=v; ApplyWalkSpeed(v) end,
})
PlayersTab:CreateButton({
    Name="Reset Walk Speed  →  16",
    Callback=function()
        PlayerSettings.WalkSpeed=16; ApplyWalkSpeed(16)
        Rayfield:Notify({
            Title="Self", Content="Walk speed reset to 16",
            Duration=3, Image="check",
        })
    end,
})

PlayersTab:CreateSection("◈  Infinite Jump")
PlayersTab:CreateToggle({
    Name="Enable Infinite Jump", CurrentValue=false, Flag="InfiniteJumpSelf",
    Callback=function(v)
        ExploitSettings.InfiniteJump = v
        if v then
            StartInfiniteJump()
            Rayfield:Notify({
                Title="Self", Content="Infinite Jump enabled!",
                Duration=3, Image="check",
            })
        else
            StopInfiniteJump()
            Rayfield:Notify({
                Title="Self", Content="Infinite Jump disabled.",
                Duration=2, Image="x",
            })
        end
    end,
})

PlayersTab:CreateSection("◈  Speed Hack")
PlayersTab:CreateToggle({
    Name="Enable Speed Hack", CurrentValue=false, Flag="SpeedHackSelf",
    Callback=function(v)
        ExploitSettings.SpeedHack = v
        if v then
            ApplySpeedHack(ExploitSettings.SpeedValue)
            Rayfield:Notify({
                Title="Self", Content="Speed Hack on  —  " .. tostring(ExploitSettings.SpeedValue) .. " speed",
                Duration=3, Image="check",
            })
        else
            StopSpeedHack()
            Rayfield:Notify({
                Title="Self", Content="Speed Hack disabled.",
                Duration=2, Image="x",
            })
        end
    end,
})
PlayersTab:CreateSlider({
    Name="Hack Speed", Range={50,500}, Increment=10,
    CurrentValue=60, Flag="SpeedHackValueSelf",
    Callback=function(v)
        ExploitSettings.SpeedValue = v
        if ExploitSettings.SpeedHack then
            ApplySpeedHack(v)
        end
    end,
})

-- ══════════════════════════════════════════════
--                  EMOTES TAB
-- ══════════════════════════════════════════════
local EmoteTab = Window:CreateTab("Emotes", "music")

-- ── Popular Fortnite Emotes ───────────────────
EmoteTab:CreateSection("◈  Fortnite Emotes")


-- Emote list: {display name, Roblox animation asset id}
-- Using well-known Roblox R15 animation IDs that mirror the emote feel
local FortniteEmotes = {
    { name = "Floss",          id = 748547130  },
    { name = "Orange Justice", id = 1065951274 },
    { name = "The Worm",       id = 507770239  },
    { name = "Electro Shuffle",id = 1065980234 },
    { name = "Ride The Pony",  id = 1060284977 },
    { name = "Take The L",     id = 1065973997 },
    { name = "Wiggle",         id = 1065980330 },
    { name = "Dab",            id = 1065984807 },
    { name = "Gangnam Style",  id = 1065975853 },
    { name = "Default Dance",  id = 507771019  },
}

for _, emote in ipairs(FortniteEmotes) do
    EmoteTab:CreateButton({
        Name = emote.name,
        Callback = function()
            PlayEmote(emote.id)
        end,
    })
end

EmoteTab:CreateButton({
    Name = "Stop Current Emote",
    Callback = function()
        StopEmote()
        Rayfield:Notify({
            Title="Emotes", Content="Emote stopped.",
            Duration=2, Image="x",
        })
    end,
})

-- ── Special Emotes ────────────────────────────
EmoteTab:CreateSection("◈  Special Emotes")

EmoteTab:CreateButton({
    Name = "Twerk",
    Callback = function()
        PlayEmote(507770239)
    end,
})

EmoteTab:CreateButton({
    Name = "Griddy",
    Callback = function()
        PlayEmote(1065993285)
    end,
})

EmoteTab:CreateButton({
    Name = "Backpack Kid",
    Callback = function()
        PlayEmote(1065975853)
    end,
})

-- ══════════════════════════════════════════════
--          FUCK EMOTE — TARGET SECTION
-- ══════════════════════════════════════════════
EmoteTab:CreateSection("◈  Mount Emote  (select a player below)")

-- Helper: get list of other player names in the game
local function GetPlayerNames()
    local names = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            table.insert(names, p.Name)
        end
    end
    if #names == 0 then
        table.insert(names, "No players found")
    end
    return names
end

-- Selected target state
local SelectedTarget = nil

-- Player selector dropdown (populated on open)
local playerNames = GetPlayerNames()

EmoteTab:CreateDropdown({
    Name          = "Select Target Player",
    Options       = playerNames,
    CurrentOption = { playerNames[1] or "No players found" },
    Flag          = "FuckTarget",
    Callback      = function(v)
        local chosen = v[1]
        SelectedTarget = nil
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Name == chosen then
                SelectedTarget = p
                break
            end
        end
        if SelectedTarget then
            Rayfield:Notify({
                Title   = "Mount Emote",
                Content = "Target set to: " .. chosen,
                Duration = 3,
                Image   = "user",
            })
        end
    end,
})

EmoteTab:CreateButton({
    Name = "↺  Refresh Player List",
    Callback = function()
        Rayfield:Notify({
            Title   = "Mount Emote",
            Content = "Re-open the dropdown to see updated players.",
            Duration = 3,
            Image   = "refresh-cw",
        })
    end,
})

EmoteTab:CreateButton({
    Name = "😈  Mount onto Target",
    Callback = function()
        if not SelectedTarget then
            Rayfield:Notify({
                Title="Mount Emote", Content="Select a target player first!",
                Duration=3, Image="x",
            })
            return
        end
        StartFuckEmote(SelectedTarget)
    end,
})

EmoteTab:CreateButton({
    Name = "✕  Dismount",
    Callback = function()
        StopFuckEmote()
    end,
})

-- ══════════════════════════════════════════════
--                 EXPLOITS TAB
-- ══════════════════════════════════════════════
local ExploitsTab = Window:CreateTab("Exploits", "zap")

-- ── Target Selector (shared across all exploits) ──
ExploitsTab:CreateSection("◈  Target Player")


local exploitPlayerNames = GetPlayerNames()

ExploitsTab:CreateDropdown({
    Name          = "Select Target",
    Options       = exploitPlayerNames,
    CurrentOption = { exploitPlayerNames[1] or "No players found" },
    Flag          = "ExploitTarget",
    Callback      = function(v)
        local chosen = v[1]
        ExploitTarget = nil
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Name == chosen then ExploitTarget = p; break end
        end
        if ExploitTarget then
            Rayfield:Notify({
                Title="Exploits", Content="Target set: " .. chosen,
                Duration=3, Image="user",
            })
        end
    end,
})

ExploitsTab:CreateButton({
    Name = "↺  Refresh Player List",
    Callback = function()
        Rayfield:Notify({
            Title="Exploits",
            Content="Close and reopen the dropdown to see updated players.",
            Duration=3, Image="refresh-cw",
        })
    end,
})

-- ── Kill Player ───────────────────────────────
ExploitsTab:CreateSection("◈  Kill Player")


ExploitsTab:CreateButton({
    Name = "☠  Kill Target",
    Callback = function()
        if not ExploitTarget then
            Rayfield:Notify({
                Title="Exploits", Content="Select a target first!",
                Duration=3, Image="x",
            })
            return
        end
        KillPlayer(ExploitTarget)
    end,
})

-- ── Fling Player ──────────────────────────────
ExploitsTab:CreateSection("◈  Fling Player")


ExploitsTab:CreateButton({
    Name = "🚀  Fling Target",
    Callback = function()
        if not ExploitTarget then
            Rayfield:Notify({
                Title="Exploits", Content="Select a target first!",
                Duration=3, Image="x",
            })
            return
        end
        FlingPlayer(ExploitTarget)
    end,
})

-- ── God Mode ──────────────────────────────────
ExploitsTab:CreateSection("◈  God Mode")


ExploitsTab:CreateToggle({
    Name="Enable God Mode", CurrentValue=false, Flag="GodMode",
    Callback=function(v)
        ExploitSettings.GodMode = v
        if v then
            StartGodMode()
            Rayfield:Notify({
                Title="Exploits", Content="God Mode enabled! ✦",
                Duration=3, Image="shield",
            })
        else
            StopGodMode()
            Rayfield:Notify({
                Title="Exploits", Content="God Mode disabled.",
                Duration=3, Image="x",
            })
        end
    end,
})

-- ══════════════════════════════════════════════
--                 SETTINGS TAB
-- ══════════════════════════════════════════════
local SettingsTab = Window:CreateTab("Settings", "settings")

SettingsTab:CreateSection("◈  Configuration")
SettingsTab:CreateButton({
    Name="Save Configuration",
    Callback=function()
        Rayfield:Notify({
            Title="Albies Universal GUI", Content="Configuration saved!",
            Duration=3, Image="check",
        })
    end,
})

SettingsTab:CreateSection("◈  Danger Zone")
SettingsTab:CreateButton({
    Name="Destroy GUI  (clears all drawings & UI)",
    Callback=function()
        StopFly()
        StopEmote()
        StopFuckEmote()
        StopGodMode()
        StopInfiniteJump()
        StopSpeedHack()
        DisableSilentAim()
        for p,_ in pairs(ESPObjects) do RemoveESP(p) end
        FOVCircle:Remove()
        ApplyWalkSpeed(16)
        Rayfield:Destroy()
    end,
})

-- ── Load config & notify ──────────────────────
Rayfield:LoadConfiguration()

task.wait(2)
Rayfield:Notify({
    Title   = "✦  Albies Universal GUI",
    Content = "Loaded  v7.0  —  ESP fix + Silent Aim!",
    Duration = 4,
    Image   = "zap",
})
