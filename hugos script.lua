repeat task.wait() until game:IsLoaded()    
    
local plrs = game:GetService("Players")    
local player = plrs.LocalPlayer    
local playerGui = player:WaitForChild("PlayerGui")    
local Camera = workspace.CurrentCamera    
local ReplicatedStorage = game:GetService("ReplicatedStorage")    
local HttpService = game:GetService("HttpService")    
local run = game:GetService("RunService")    
local CoreGui = game:GetService("CoreGui")        
local UserInputService = game:GetService("UserInputService")    
local Workspace = game:GetService("Workspace")    
local TweenService = game:GetService("TweenService")    
    
local selectedSlot = 1    
local core = { AdminRemote = nil }    
    
-- Variables du personnage pour le nouveau système de Reset    
local character, hrp, hum        
local function setupCharacter(char)        
    character = char        
    hrp = character:WaitForChild("HumanoidRootPart")        
    hum = character:WaitForChild("Humanoid")        
end        
if player.Character then setupCharacter(player.Character) end        
player.CharacterAdded:Connect(setupCharacter)    
    
-- Nettoyage de l'ancien GUI de Reset si existant    
if CoreGui:FindFirstChild("GiantRagdollGui") then        
    CoreGui.GiantRagdollGui:Destroy()    
end    
    
-- Variables du Speed Boost Ultra Rapide    
local mover = nil    
local baseSpeed = 16    
local speedBoostValue = 150    
local isBoosting = false    
local currentTargetPos = nil    
    
task.spawn(function()    
    if not player.Character then player.CharacterAdded:Wait() end    
    task.wait(1)    
    local net = ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Net")    
    local children = net:GetChildren()    
    local byIdx, byName = {}, {}    
    for i, obj in ipairs(children) do     
        byIdx[i] = obj     
        byName[obj.Name] = i     
    end    
       
    local anchorIdx = byName["RF/a0e78691-cb9b-4efc-ac08-9c06fea70059"]    
    if anchorIdx then    
        local actual = byIdx[anchorIdx + 1]    
        if actual then core.AdminRemote = actual end    
    end    
end)    
    
-- ====================== CONFIG SAVE ======================    
local configFile = "HUGOS_CONFIG.txt"    
local configPath = "configs/" .. configFile    
    
local function loadConfig()    
    local config = {    
        autoBlock = false,    
        autoGrab = false,    
        autoGiant = false,    
        autoFlash = false,    
        bypassRagdoll = false,    
        resetOnBalloon = false,    
        resetOnTiny = false,    
        resetOnJail = false,    
        selectedSlot = 1,    
    }    
        
    pcall(function()    
        local content = readfile(configPath)    
        if content then    
            local data = game:GetService("HttpService"):JSONDecode(content)    
            for k, v in pairs(data) do    
                config[k] = v    
            end    
        end    
    end)    
        
    return config    
end    
    
local function saveConfig(cfg)    
    pcall(function()    
        if not isfolder("configs") then    
            makefolder("configs")    
        end    
        local data = HttpService:JSONEncode(cfg)    
        writefile(configPath, data)    
    end)    
end    
    
local configData = loadConfig()    
    
local settings = {    
    autoBlock = configData.autoBlock,    
    autoGrab = configData.autoGrab or false,    
    autoGiant = configData.autoGiant,    
    autoFlash = configData.autoFlash,    
    bypassRagdoll = configData.bypassRagdoll,    
    resetOnBalloon = configData.resetOnBalloon or false,    
    resetOnTiny = configData.resetOnTiny or false,    
    resetOnJail = configData.resetOnJail or false,    
    autoBalloon = configData.autoBalloon or false,    
}    
    
selectedSlot = configData.selectedSlot    
    
-- ====================== SOURCE AUTO GRAB INSTANTANÉ (VON SUPREME ACCÉLÉRÉ) ======================    
local stealDelay = 1.30     
local currentTargetPrompt = nil    
local isStealing = false    
    
local function isMyPlot(plot)    
    if not plot then return false end    
    local sign = plot:FindFirstChild("PlotSign")    
    if sign then    
        local yourBase = sign:FindFirstChild("YourBase")    
        if yourBase and yourBase:IsA("BillboardGui") and yourBase.Enabled then    
            return true    
        end    
    end    
    return false    
end    
    
local function getRootPart()    
    local char = player.Character    
    return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("UpperTorso"))    
end    
    
local function isValidStealPrompt(prompt)    
    if not prompt or not prompt.Parent or not prompt.Enabled then return false end    
    local state = prompt:GetAttribute("State")    
    local actionText = prompt.ActionText    
    if state == "Steal" or state == "Grab" or actionText == "Steal" or actionText == "Grab" then    
        return true    
    end    
    return false    
end    
    
local function firePromptConnections(prompt, signalName)    
    local connections = getconnections(prompt[signalName])    
    for _, conn in ipairs(connections) do    
        if conn.Function then    
            task.spawn(conn.Function)    
        end    
    end    
end    
    
-- ====================== INTERFACE VON SUPREME (AUTO GRAB STATUS) ======================    
local vGui = Instance.new("ScreenGui")    
vGui.Name = "VonSupreme"    
vGui.ResetOnSpawn = false    
vGui.DisplayOrder = 99999    
vGui.Parent = playerGui    
    
local vFrame = Instance.new("Frame")    
vFrame.Size = UDim2.new(0, 220, 0, 153)    
vFrame.Position = UDim2.new(0, 20, 0, 500)    
vFrame.BackgroundColor3 = Color3.fromRGB(10, 10, 12)    
vFrame.BorderSizePixel = 0    
vFrame.Parent = vGui    
    
Instance.new("UICorner", vFrame).CornerRadius = UDim.new(0, 10)    
local vStroke = Instance.new("UIStroke", vFrame)    
vStroke.Color = Color3.fromRGB(255, 0, 100)    
vStroke.Thickness = 2    
    
local vTitle = Instance.new("TextLabel", vFrame)    
vTitle.Text = "Von 1.3s Auto Grab"    
vTitle.Size = UDim2.new(1, -30, 0, 30)    
vTitle.Position = UDim2.new(0, 0, 0, 5)    
vTitle.BackgroundTransparency = 1    
vTitle.TextColor3 = Color3.fromRGB(255, 255, 255)    
vTitle.Font = Enum.Font.GothamBold    
vTitle.TextSize = 18    
    
local closeBtn = Instance.new("TextButton", vFrame)    
closeBtn.Size = UDim2.new(0, 24, 0, 24)    
closeBtn.Position = UDim2.new(1, -35, 0, 8)    
closeBtn.BackgroundColor3 = Color3.fromRGB(40, 15, 20)    
closeBtn.Text = "X"    
closeBtn.TextColor3 = Color3.fromRGB(255, 80, 100)    
closeBtn.Font = Enum.Font.GothamBold    
closeBtn.TextSize = 14    
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)    
    
local guiClosed = false    
closeBtn.MouseButton1Click:Connect(function()    
    guiClosed = true    
    settings.autoGrab = false    
    isStealing = false    
    vGui.Enabled = false    
end)    
    
local status = Instance.new("TextLabel", vFrame)    
status.Text = "IDLE"    
status.Size = UDim2.new(1, -20, 0, 20)    
status.Position = UDim2.new(0, 10, 0, 35)    
status.BackgroundTransparency = 1    
status.TextColor3 = Color3.fromRGB(200, 200, 200)    
status.Font = Enum.Font.GothamMedium    
status.TextSize = 12    
    
local progressBg = Instance.new("Frame", vFrame)    
progressBg.Size = UDim2.new(1, -20, 0, 6)    
progressBg.Position = UDim2.new(0, 10, 0, 60)    
progressBg.BackgroundColor3 = Color3.fromRGB(30, 30, 35)    
progressBg.BorderSizePixel = 0    
Instance.new("UICorner", progressBg).CornerRadius = UDim.new(1, 0)    
    
local progressFill = Instance.new("Frame", progressBg)    
progressFill.Size = UDim2.new(0, 0, 1, 0)    
progressFill.BackgroundColor3 = Color3.fromRGB(255, 0, 100)    
progressFill.BorderSizePixel = 0    
Instance.new("UICorner", progressFill).CornerRadius = UDim.new(1, 0)    
    
local vBtn = Instance.new("TextButton", vFrame)    
vBtn.Size = UDim2.new(1, -20, 0, 35)    
vBtn.Position = UDim2.new(0, 10, 0, 75)    
vBtn.BackgroundColor3 = settings.autoGrab and Color3.fromRGB(25, 25, 30) or Color3.fromRGB(50, 20, 20)    
vBtn.Text = settings.autoGrab and "RUNNING" or "PAUSED"    
vBtn.TextColor3 = Color3.fromRGB(255, 255, 255)    
vBtn.Font = Enum.Font.GothamBold    
vBtn.TextSize = 14    
Instance.new("UICorner", vBtn).CornerRadius = UDim.new(0, 6)    
    
local function executeSteal(prompt)    
    if isStealing or not prompt or not prompt.Parent then return end    
    isStealing = true    
        
    status.Text = "STEALING: " .. (prompt.ObjectText or "ITEM")    
    firePromptConnections(prompt, "PromptButtonHoldBegan")    
        
    progressFill.Size = UDim2.new(0, 0, 1, 0)    
    local tween = TweenService:Create(progressFill, TweenInfo.new(stealDelay, Enum.EasingStyle.Linear), {Size = UDim2.new(1, 0, 1, 0)})    
    tween:Play()    
        
    task.wait(stealDelay)    
        
    if prompt and prompt.Parent and prompt.Enabled then    
        firePromptConnections(prompt, "Triggered")    
    end    
        
    progressFill.Size = UDim2.new(0, 0, 1, 0)    
    isStealing = false    
end    
    
-- Synchronisation du bouton secondaire VonSupreme avec les paramètres principaux    
vBtn.MouseButton1Click:Connect(function()    
    settings.autoGrab = not settings.autoGrab    
    vBtn.Text = settings.autoGrab and "RUNNING" or "PAUSED"    
    vBtn.BackgroundColor3 = settings.autoGrab and Color3.fromRGB(25, 25, 30) or Color3.fromRGB(50, 20, 20)    
    if not settings.autoGrab then    
        status.Text = "SYSTEM PAUSED"    
        progressFill.Size = UDim2.new(0, 0, 1, 0)    
    end    
    configData.autoGrab = settings.autoGrab    
    saveConfig(configData)    
end)    
    
-- TECHNIQUE DE CAPTURE ULTRA RAPIDE : Scan instantané    
local function attemptInstantGrab()    
    if not settings.autoGrab or isStealing then return end    
    local root = getRootPart()    
    if not root then return end    
        
    local plots = Workspace:FindFirstChild("Plots")    
    if not plots then return end    
        
    local nearestPrompt = nil    
    local minDistance = 150    
        
    for _, plot in ipairs(plots:GetChildren()) do    
        if isMyPlot(plot) then continue end    
        local podiums = plot:FindFirstChild("AnimalPodiums")    
        if not podiums then continue end    
        for _, podium in ipairs(podiums:GetChildren()) do    
            local base = podium:FindFirstChild("Base")    
            local spawnPoint = base and base:FindFirstChild("Spawn")    
            local attachment = spawnPoint and spawnPoint:FindFirstChild("PromptAttachment")    
            if attachment then    
                for _, child in ipairs(attachment:GetChildren()) do    
                    if child:IsA("ProximityPrompt") and isValidStealPrompt(child) then    
                        local dist = (root.Position - child.Parent.WorldPosition).Magnitude    
                        if dist < minDistance then    
                            minDistance = dist    
                            nearestPrompt = child    
                        end    
                    end    
                end    
            end    
        end    
    end    
        
    if nearestPrompt then    
        currentTargetPrompt = nearestPrompt    
        executeSteal(nearestPrompt)    
    else    
        status.Text = "SCANNING RANGE (FAST)..."    
    end    
end    
    
run.Heartbeat:Connect(attemptInstantGrab)    
    
-- Déclencheur additionnel ultra agressif    
pcall(function()    
    local plots = Workspace:WaitForChild("Plots", 5)    
    if plots then    
        plots.DescendantAdded:Connect(function(descendant)    
            if descendant:IsA("ProximityPrompt") then    
                task.wait()    
                attemptInstantGrab()    
            end    
        end)    
    end    
end)    
    
local discordBtn = Instance.new("TextButton", vFrame)    
discordBtn.Size = UDim2.new(1, -20, 0, 28)    
discordBtn.Position = UDim2.new(0, 10, 0, 115)    
discordBtn.BackgroundColor3 = Color3.fromRGB(20, 20, 25)    
discordBtn.Text = "COPY DISCORD"    
discordBtn.TextColor3 = Color3.fromRGB(200, 200, 255)    
discordBtn.Font = Enum.Font.GothamBold    
discordBtn.TextSize = 12    
Instance.new("UICorner", discordBtn).CornerRadius = UDim.new(0, 6)    
    
discordBtn.MouseButton1Click:Connect(function()    
    pcall(function()    
        setclipboard("https://discord.gg/rNvAU6cjVB")    
    end)    
    discordBtn.Text = "COPIED!"    
    task.delay(1, function()    
        discordBtn.Text = "COPY DISCORD"    
    end)    
end)    
    
-- Draggable pour la fenêtre d'Auto Grab    
local draggingV, dragInputV, dragStartV, startPosV    
vFrame.InputBegan:Connect(function(input)    
    if input.UserInputType == Enum.UserInputType.MouseButton1 then    
        draggingV = true    
        dragStartV = input.Position    
        startPosV = vFrame.Position    
    end    
end)    
vFrame.InputChanged:Connect(function(input)    
    if input.UserInputType == Enum.UserInputType.MouseMovement then dragInputV = input end    
end)    
UserInputService.InputChanged:Connect(function(input)    
    if input == dragInputV and draggingV then    
        local delta = input.Position - dragStartV    
        vFrame.Position = UDim2.new(startPosV.X.Scale, startPosV.X.Offset + delta.X, startPosV.Y.Scale, startPosV.Y.Offset + delta.Y)    
    end    
end)    
vFrame.InputEnded:Connect(function(input)    
    if input.UserInputType == Enum.UserInputType.MouseButton1 then draggingV = false end    
end)    
    
-- ====================== COORDONNÉES ET SLOTS ======================    
local savedSpots = {    
    [1]  = {pos = Vector3.new(-344.32, -6.81, 7.10),  yaw = 146.3 + 180, pitch = -28.3},    
    [2]  = {pos = Vector3.new(-344.63, -6.81, 7.48),  yaw = 132.9 + 180, pitch = -25.7},    
    [3]  = {pos = Vector3.new(-345.16, -6.81, 6.55),  yaw = 122.9 + 180, pitch = -24.7},    
    [4]  = {pos = Vector3.new(-344.31, -6.81, 6.55),  yaw = 115.9 + 180, pitch = -23.2},    
    [5]  = {pos = Vector3.new(-343.18, -7.03, -8.37), yaw = 95.6  + 180, pitch = -19.7},    
    [6]  = {pos = Vector3.new(-342.95, -6.89, 23.44), yaw = 87.9  + 180, pitch = -15.9},    
    [7]  = {pos = Vector3.new(-347.82, -7.27, 23.42), yaw = 87.9  + 180, pitch = -15.9},    
    [8]  = {pos = Vector3.new(-343.06, -6.92, 21.92), yaw = 83.3  + 180, pitch = -26.1},    
    [9]  = {pos = Vector3.new(-343.06, -6.92, 21.92), yaw = 81.3  + 180, pitch = -30.3},    
    [10] = {pos = Vector3.new(-343.06, -6.93, 21.92), yaw = 70.3  + 180, pitch = -40.3},    
    [11] = {pos = Vector3.new(-348, -7, -36.7), yaw = -87.67, pitch = 33.71},    
    [12] = {pos = Vector3.new(-348, -7, -36.7), yaw = -87.67, pitch = 33.71},    
    [13] = {pos = Vector3.new(-348, -7, -36.7), yaw = -87.67, pitch = 33.71},    
    [14] = {pos = Vector3.new(-348, -7, -36.7), yaw = -87.67, pitch = 33.71},    
    [15] = {pos = Vector3.new(-348, -7, -36.7), yaw = -87.67, pitch = 33.71},    
    [16] = {pos = Vector3.new(-332.4, -6.6, 54.3), yaw = -29.41, pitch = 24.53},    
    [17] = {pos = Vector3.new(-332.4, -6.6, 54.3), yaw = -15.41, pitch = 26.60},    
    [18] = {pos = Vector3.new(-332.4, -6.6, 54.3), yaw = -2.41, pitch = 29.53},    
    [19] = {pos = Vector3.new(-329.46, 29.63, 31.28), yaw = 179.3 + 180, pitch = -17.1},    
    [20] = {pos = Vector3.new(-322.09, 29.63, 32.17), yaw = 179.3 + 180, pitch = -17.1},    
}    
    
local safeSpots = {    
    Vector3.new(-349.78, 68.77, 115.62),    
    Vector3.new(-345, 45, 75),    
}    
    
-- ====================== TOOLS ======================    
local function getTool(names)    
    local backpack = player:FindFirstChild("Backpack")    
    local char = player.Character    
    for _, name in ipairs(names) do    
        local lname = name:lower()    
        if char then    
            for _, t in ipairs(char:GetChildren()) do    
                if t:IsA("Tool") and t.Name:lower():find(lname) then return t end    
            end    
        end    
        if backpack then    
            for _, t in ipairs(backpack:GetChildren()) do    
                if t:IsA("Tool") and t.Name:lower():find(lname) then return t end    
            end    
        end    
    end    
    return nil    
end    
    
local function equipTool(names)    
    local tool = getTool(names)    
    if tool and tool.Parent ~= player.Character then    
        local humClass = player.Character and player.Character:FindFirstChildOfClass("Humanoid")    
        if humClass then humClass:EquipTool(tool) end    
    end    
end    
    
local function unequipTools()    
    local humClass = player.Character and player.Character:FindFirstChildOfClass("Humanoid")    
    if humClass then humClass:UnequipTools() end    
end    
    
-- ====================== LOGIQUE SPEED BOOST ======================    
local function makeMover(char, root)    
    if mover then mover:Destroy() end    
    mover = Instance.new("Part")    
    mover.Size = Vector3.new(2,1,2)    
    mover.Transparency = 1    
    mover.CanCollide = false    
    mover.Anchored = false    
    mover.Massless = true    
    mover.Name = "giga_mover"    
    mover.Parent = char    
    
    local w = Instance.new("Weld")    
    w.Part0 = root    
    w.Part1 = mover    
    w.C0 = CFrame.new(0,0,-3)    
    w.Parent = mover    
end    
    
local function stopMover(humanoid, root)    
    isBoosting = false    
    currentTargetPos = nil    
    if mover then    
        mover:Destroy()    
        mover = nil    
    end    
    if humanoid then    
        humanoid.WalkSpeed = baseSpeed    
    end    
    if root then    
        root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)    
    end    
end    
    
run.Heartbeat:Connect(function()    
    local char = player.Character    
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")    
    local root = char and char:FindFirstChild("HumanoidRootPart")    
        
    if not mover or not humanoid or not root or not isBoosting or not currentTargetPos then return end    
    
    local currentPos = root.Position    
    local targetPosFlattened = Vector3.new(currentTargetPos.X, currentPos.Y, currentTargetPos.Z)    
    local diff = (targetPosFlattened - currentPos)    
        
    if diff.Magnitude > 1.5 then    
        local dir = diff.Unit    
        humanoid.WalkSpeed = speedBoostValue    
        mover.Velocity = Vector3.new(dir.X * speedBoostValue, mover.Velocity.Y, dir.Z * speedBoostValue)    
    else    
        mover.Velocity = Vector3.new(0, mover.Velocity.Y, 0)    
    end    
end)    
    
player.CharacterAdded:Connect(function(c)    
    local humanoid = c:WaitForChild("Humanoid", 5)    
    local root = c:WaitForChild("HumanoidRootPart", 5)    
    if humanoid then baseSpeed = humanoid.WalkSpeed end    
    stopMover(humanoid, root)    
end)    
    
-- ====================== BLOCK FONCTION ======================    
local blockDelay = 1.0     
    
local function blockPlayerAuto(p)    
    pcall(function()    
        game:GetService("StarterGui"):SetCore("PromptBlockPlayer", p)    
    end)    
    task.wait(blockDelay)     
    local GuiService = game:GetService("GuiService")    
    local VirtualInputManager = game:GetService("VirtualInputManager")    
    local res = GuiService:GetScreenResolution()    
    local x = res.X * 0.5    
    local y = res.Y * 0.67    
        
    for i = 1, 12 do    
        VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 0)    
        VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 0)    
    end    
end    
    
local function getClosestPlayer()    
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")    
    if not root then return nil end    
    local closestPlayer = nil    
    local closestDistance = math.huge    
    for _, p in ipairs(plrs:GetPlayers()) do    
        if p ~= player and p.Character then    
            local targetRoot = p.Character:FindFirstChild("HumanoidRootPart")    
            if targetRoot then    
                local distance = (root.Position - targetRoot.Position).Magnitude    
                if distance < closestDistance then    
                    closestDistance = distance    
                    closestPlayer = p    
                end    
            end    
        end    
    end    
    return closestPlayer    
end    
    
-- ====================== LOGIQUE DU FAST RESPAWN / RESET ======================    
local function doReset()    
    if hrp and hum then    
        local cam = workspace.CurrentCamera    
        local oldCamCFrame = cam.CFrame    
                
        local connection    
        connection = player.CharacterAdded:Connect(function(newChar)    
            local newHum = newChar:WaitForChild("Humanoid")    
            task.wait(0.1)    
            cam.CameraSubject = newHum    
            cam.CameraType = Enum.CameraType.Custom    
            if connection then connection:Disconnect() end    
        end)    
                
        cam.CameraType = Enum.CameraType.Scriptable    
        cam.CFrame = oldCamCFrame    
                
        for _, part in ipairs(character:GetDescendants()) do    
            if part:IsA("BasePart") then    
                part.CanCollide = false    
            end    
        end    
                
        if hum then hum.Health = 0 end    
        hrp.Velocity = Vector3.new(0,0,0)    
        hrp.CFrame = CFrame.new(0, 999999, 0)    
        character:BreakJoints()    
                
        task.delay(6, function()    
            if cam.CameraType == Enum.CameraType.Scriptable then    
                cam.CameraType = Enum.CameraType.Custom    
                if connection then connection:Disconnect() end    
            end    
        end)    
    end    
end    
    
-- Raccourci touche 'R' pour le Reset    
UserInputService.InputBegan:Connect(function(input, gp)        
    if gp then return end        
    if input.KeyCode == Enum.KeyCode.R then        
        doReset()        
    end        
end)    
    
-- ====================== MONITORING PAR NETTOYAGE TEXTUEL INDESTRUCTIBLE (1 RESET UNIQUE) ======================    
local lastProcessedCleanMessage = ""  
  
task.spawn(function()    
    while task.wait(0.1) do    
        local needReset = false    
        local currentVisibleTrigger = nil  
            
        if settings.resetOnBalloon or settings.resetOnTiny or settings.resetOnJail then    
            for _, gui in ipairs(playerGui:GetDescendants()) do    
                if gui:IsA("TextLabel") or gui:IsA("TextBox") then    
                    local labelText = gui.Text    
                    if labelText and labelText ~= "" then    
                        local noQuotesText = string.gsub(labelText, '["\'""]', '')  
                        local cleanText = string.lower(noQuotesText)  
                          
                        if settings.resetOnBalloon and string.find(cleanText, "ran balloon on you") then    
                            currentVisibleTrigger = cleanText  
                            needReset = true    
                            break    
                        elseif settings.resetOnTiny and string.find(cleanText, "ran tiny on you") then    
                            currentVisibleTrigger = cleanText  
                            needReset = true    
                            break    
                        elseif settings.resetOnJail and string.find(cleanText, "ran jail on you") then    
                            currentVisibleTrigger = cleanText  
                            needReset = true    
                            break    
                        end    
                    end    
                end    
            end    
        end    
          
        if not currentVisibleTrigger then  
            lastProcessedCleanMessage = ""  
        end  
            
        if needReset and currentVisibleTrigger and currentVisibleTrigger ~= lastProcessedCleanMessage then    
            lastProcessedCleanMessage = currentVisibleTrigger  
            doReset()    
        end    
    end    
end)    
    
-- ====================== FLASH TP ======================    
local function useFlashTeleport()    
    local flash = getTool({"Flash TP", "Flash", "TP Flash", "Quantum"})    
    if not flash then return false end    
    local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")    
    if not humanoid then return false end    
    if flash.Parent == player:FindFirstChild("Backpack") then    
        humanoid:EquipTool(flash)    
        task.wait(0.03)    
    end    
    pcall(function() flash:Activate() end)    
    task.wait(0.06)    
    pcall(function() humanoid:UnequipTools() end)    
    return true    
end    
    
local function setCamera(spot)    
    if not spot then return end    
    Camera.CameraType = Enum.CameraType.Scriptable    
    local camCFrame = CFrame.new(spot.pos + Vector3.new(0, 5, 0))     
                    * CFrame.Angles(0, math.rad(spot.yaw), 0)     
                    * CFrame.Angles(math.rad(spot.pitch), 0, 0)    
    Camera.CFrame = camCFrame    
    task.wait(0.1)    
    Camera.CameraType = Enum.CameraType.Custom    
end    
    
local function applyPerfectTP(spot)    
    if not spot then return end    
        
    local char = player.Character    
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")    
    local root = char and char:FindFirstChild("HumanoidRootPart")    
        
    if humanoid and root then    
        baseSpeed = humanoid.WalkSpeed    
            
        equipTool({"Flying Carpet", "Carpet"})    
        task.wait(0.05)    
            
        makeMover(char, root)    
        currentTargetPos = spot.pos    
        isBoosting = true    
            
        humanoid:MoveTo(spot.pos)    
            
        local arrived = false    
        local timeout = 6    
        local start = tick()    
            
        while not arrived and (tick() - start) < timeout do    
            if (root.Position - spot.pos).Magnitude <= 3.8 then    
                arrived = true    
            end    
            task.wait(0.01)    
        end    
            
        stopMover(humanoid, root)    
        root.Anchored = true    
        unequipTools()    
            
        equipTool({"Flash TP", "Flash", "TP Flash", "Quantum"})    
        task.wait(0.05)    
            
        root.Anchored = false    
    end    
        
    setCamera(spot)    
end    
    
local function useGiantPotion()    
    local potion = getTool({"Giant", "Potion", "Giant Potion"})    
    if not potion then return false end    
    local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")    
    if not humanoid then return false end    
    if potion.Parent == player:FindFirstChild("Backpack") then    
        humanoid:EquipTool(potion)    
        task.wait(0.05)    
    end    
    pcall(function() potion:Activate() end)    
    task.wait(0.08)    
    pcall(function() humanoid:UnequipTools() end)    
    return true    
end    
    
local function doFlashTP()    
    local spot = savedSpots[selectedSlot]    
    if not spot then return end    
        
    -- ÉTAPE 1 : Tp de base aux premières coordonnées du slot
    applyPerfectTP(spot)    
    task.wait(0.06)    
        
    -- Logique alternative exclusive pour les slots 13, 14 et 15
    if selectedSlot >= 13 and selectedSlot <= 15 then    
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")    
        if root then    
            -- ÉTAPE 2 : Téléportation secondaire aux deuxièmes coordonnées demandées
            equipTool({"Flying Carpet", "Carpet"})    
            task.wait(0.03)    
            local targetCFrame = CFrame.new(-306.4, -7.0, -37.8)    
            for i = 1, 9 do    
                root.CFrame = targetCFrame    
                task.wait(0.02)    
            end    
            unequipTools()    
            task.wait(0.05)    
            
            -- ÉTAPE 3 : Potion géante ET Flash TP exécutés APRÈS cette deuxième tp
            if settings.autoGiant then    
                useGiantPotion()    
                task.wait(0.04)    
            end    
            
            useFlashTeleport()    
            task.wait(0.3)    
        end    
    else    
        -- Comportement classique pour tous les autres slots
        if settings.autoGiant then    
            useGiantPotion()    
            task.wait(0.04)    
        end    
            
        useFlashTeleport()    
        task.wait(0.3)    
    end    
        
    if settings.autoBlock then    
        task.wait(blockDelay)    
        local targetPlayer = getClosestPlayer()    
        if targetPlayer then    
            blockPlayerAuto(targetPlayer)    
        end    
    end    
end    
    
-- ====================== GUI MAIN COMPLET ======================    
local screenGui = Instance.new("ScreenGui")    
screenGui.Name = "HugoScript"    
screenGui.ResetOnSpawn = false    
screenGui.Parent = playerGui    
    
local main = Instance.new("Frame")    
main.Size = UDim2.new(0, 200, 0, 220)    
main.Position = UDim2.new(0.5, -100, 0.5, -110)    
main.BackgroundColor3 = Color3.fromRGB(20, 20, 20)    
main.Active = true    
main.Draggable = true    
main.Parent = screenGui    
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 10)    
    
local title = Instance.new("TextLabel")    
title.Size = UDim2.new(1, -35, 0, 30)    
title.BackgroundTransparency = 1    
title.Text = "HUGO'S SCRIPT"    
title.TextColor3 = Color3.fromRGB(180, 180, 180)    
title.Font = Enum.Font.GothamBold    
title.TextSize = 14    
title.Parent = main    
    
local settingsBtn = Instance.new("TextButton")    
settingsBtn.Size = UDim2.new(0, 25, 0, 25)    
settingsBtn.Position = UDim2.new(1, -30, 0, 2.5)    
settingsBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 60)    
settingsBtn.Text = "⚙"    
settingsBtn.TextColor3 = Color3.fromRGB(180, 180, 180)    
settingsBtn.TextSize = 16    
settingsBtn.Font = Enum.Font.GothamBold    
settingsBtn.Parent = main    
Instance.new("UICorner", settingsBtn).CornerRadius = UDim.new(0, 6)    
    
local settingsPanel = Instance.new("Frame")    
settingsPanel.Size = UDim2.new(0, 180, 0, 280)    
settingsPanel.Position = UDim2.new(1, -190, 0.5, -140)    
settingsPanel.BackgroundColor3 = Color3.fromRGB(20, 20, 20)    
settingsPanel.Visible = false    
settingsPanel.Parent = screenGui    
Instance.new("UICorner", settingsPanel).CornerRadius = UDim.new(0, 10)    
    
local settingsList = Instance.new("ScrollingFrame")    
settingsList.Size = UDim2.new(1, -20, 1, -50)    
settingsList.Position = UDim2.new(0, 10, 0, 40)    
settingsList.BackgroundTransparency = 1    
settingsList.ScrollBarThickness = 4    
settingsList.Parent = settingsPanel    
    
local settingsLayout = Instance.new("UIListLayout")    
settingsLayout.Padding = UDim.new(0, 8)    
settingsLayout.Parent = settingsList    
    
local function createToggle(name, key)    
    local toggleFrame = Instance.new("Frame")    
    toggleFrame.Size = UDim2.new(1, 0, 0, 35)    
    toggleFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 40)    
    toggleFrame.Parent = settingsList    
    Instance.new("UICorner", toggleFrame).CornerRadius = UDim.new(0, 8)    
    local label = Instance.new("TextLabel")    
    label.Size = UDim2.new(0.7, 0, 1, 0)    
    label.Position = UDim2.new(0, 10, 0, 0)    
    label.BackgroundTransparency = 1    
    label.Text = name    
    label.TextColor3 = Color3.fromRGB(180, 180, 180)    
    label.Font = Enum.Font.Gotham    
    label.TextSize = 11    
    label.TextXAlignment = Enum.TextXAlignment.Left    
    label.Parent = toggleFrame    
    local toggle = Instance.new("TextButton")    
    toggle.Size = UDim2.new(0, 40, 0, 20)    
    toggle.Position = UDim2.new(1, -45, 0.5, -10)    
    toggle.BackgroundColor3 = settings[key] and Color3.fromRGB(100, 100, 100) or Color3.fromRGB(50, 50, 50)    
    toggle.Text = settings[key] and "ON" or "OFF"    
    toggle.TextColor3 = Color3.fromRGB(180, 180, 180)    
    toggle.Font = Enum.Font.GothamBold    
    toggle.TextSize = 9    
    toggle.Parent = toggleFrame    
    Instance.new("UICorner", toggle).CornerRadius = UDim.new(0, 4)    
    toggle.MouseButton1Click:Connect(function()    
        settings[key] = not settings[key]    
        toggle.BackgroundColor3 = settings[key] and Color3.fromRGB(100, 100, 100) or Color3.fromRGB(50, 50, 50)    
        toggle.Text = settings[key] and "ON" or "OFF"    
            
        if key == "autoGrab" then    
            vBtn.Text = settings.autoGrab and "RUNNING" or "PAUSED"    
            vBtn.BackgroundColor3 = settings.autoGrab and Color3.fromRGB(25, 25, 30) or Color3.fromRGB(50, 20, 20)    
            if not settings.autoGrab then status.Text = "SYSTEM PAUSED" progressFill.Size = UDim2.new(0, 0, 1, 0) end    
        end    
    
        configData.autoBlock = settings.autoBlock    
        configData.autoGrab = settings.autoGrab    
        configData.autoGiant = settings.autoGiant    
        configData.autoFlash = settings.autoFlash    
        configData.bypassRagdoll = settings.bypassRagdoll    
        configData.resetOnBalloon = settings.resetOnBalloon    
        configData.resetOnTiny = settings.resetOnTiny    
        configData.resetOnJail = settings.resetOnJail    
        configData.autoBalloon = settings.autoBalloon    
        configData.selectedSlot = selectedSlot    
        saveConfig(configData)    
    end)    
end    
    
createToggle("Auto Block", "autoBlock")    
createToggle("Auto Grab", "autoGrab")    
createToggle("Auto Giant", "autoGiant")    
createToggle("Auto Flash", "autoFlash")    
createToggle("Bypass Ragdoll", "bypassRagdoll")    
createToggle("Reset on Balloon", "resetOnBalloon")    
createToggle("Reset on Tiny", "resetOnTiny")    
createToggle("Reset on Jail", "resetOnJail")    
createToggle("Auto Balloon", "autoBalloon")    
    
local delayFrame = Instance.new("Frame")    
delayFrame.Size = UDim2.new(1, 0, 0, 50)    
delayFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 40)    
delayFrame.Parent = settingsList    
Instance.new("UICorner", delayFrame).CornerRadius = UDim.new(0, 8)    
    
local delayLabel = Instance.new("TextLabel")    
delayLabel.Size = UDim2.new(0.6, 0, 0.5, 0)    
delayLabel.Position = UDim2.new(0, 10, 0, 0)    
delayLabel.BackgroundTransparency = 1    
delayLabel.Text = "Block Delay"    
delayLabel.TextColor3 = Color3.fromRGB(180, 180, 180)    
delayLabel.Font = Enum.Font.Gotham    
delayLabel.TextSize = 11    
delayLabel.TextXAlignment = Enum.TextXAlignment.Left    
delayLabel.Parent = delayFrame    
    
local delayDisplay = Instance.new("TextLabel")    
delayDisplay.Size = UDim2.new(0.3, 0, 0.5, 0)    
delayDisplay.Position = UDim2.new(0.65, 0, 0, 0)    
delayDisplay.BackgroundTransparency = 1    
delayDisplay.Text = "1.00"    
delayDisplay.TextColor3 = Color3.fromRGB(100, 100, 100)    
delayDisplay.Font = Enum.Font.GothamBold    
delayDisplay.TextSize = 11    
delayDisplay.Parent = delayFrame    
    
local function updateDelayDisplay()    
    delayDisplay.Text = string.format("%.2f", blockDelay)    
end    
    
updateDelayDisplay()    
    
local minusBtn = Instance.new("TextButton")    
minusBtn.Size = UDim2.new(0, 25, 0, 20)    
minusBtn.Position = UDim2.new(0, 10, 0.5, 0)    
minusBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 60)    
minusBtn.Text = "-"    
minusBtn.TextColor3 = Color3.fromRGB(200, 200, 200)    
minusBtn.Font = Enum.Font.GothamBold    
minusBtn.TextSize = 12    
minusBtn.Parent = delayFrame    
Instance.new("UICorner", minusBtn).CornerRadius = UDim.new(0, 4)    
    
local plusBtn = Instance.new("TextButton")    
plusBtn.Size = UDim2.new(0, 25, 0, 20)    
plusBtn.Position = UDim2.new(0, 40, 0.5, 0)    
plusBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 60)    
plusBtn.Text = "+"    
plusBtn.TextColor3 = Color3.fromRGB(200, 200, 200)    
plusBtn.Font = Enum.Font.GothamBold    
plusBtn.TextSize = 12    
plusBtn.Parent = delayFrame    
Instance.new("UICorner", plusBtn).CornerRadius = UDim.new(0, 4)    
    
minusBtn.MouseButton1Click:Connect(function()    
    if blockDelay > 0.10 then    
        blockDelay = blockDelay - 0.10    
        updateDelayDisplay()    
    end    
end)    
    
plusBtn.MouseButton1Click:Connect(function()    
    if blockDelay + 0.10 then    
        blockDelay = blockDelay + 0.10    
        updateDelayDisplay()    
    end    
end)    
    
local closeSettingsBtn = Instance.new("TextButton")    
closeSettingsBtn.Size = UDim2.new(1, -20, 0, 25)    
closeSettingsBtn.Position = UDim2.new(0, 10, 1, -35)    
closeSettingsBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 60)    
closeSettingsBtn.Text = "Fermer"    
closeSettingsBtn.TextColor3 = Color3.fromRGB(180, 180, 180)    
closeSettingsBtn.Font = Enum.Font.GothamBold    
closeSettingsBtn.TextSize = 11    
closeSettingsBtn.Parent = settingsPanel    
Instance.new("UICorner", closeSettingsBtn).CornerRadius = UDim.new(0, 6)    
    
settingsBtn.MouseButton1Click:Connect(function()    
    settingsPanel.Visible = not settingsPanel.Visible    
end)    
    
closeSettingsBtn.MouseButton1Click:Connect(function()    
    settingsPanel.Visible = false    
end)    
    
local function createBigButton(text, posX, callback)    
    local btn = Instance.new("TextButton")    
    btn.Size = UDim2.new(0, 55, 0, 35)    
    btn.Position = UDim2.new(0, posX, 0, 35)    
    btn.BackgroundColor3 = Color3.fromRGB(60, 60, 60)    
    btn.Text = text    
    btn.TextColor3 = Color3.fromRGB(200, 200, 200)    
    btn.Font = Enum.Font.GothamBold    
    btn.TextSize = 11    
    btn.Parent = main    
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)    
    btn.MouseEnter:Connect(function() btn.BackgroundColor3 = Color3.fromRGB(80, 80, 80) end)    
    btn.MouseLeave:Connect(function() btn.BackgroundColor3 = Color3.fromRGB(60, 60, 60) end)    
    btn.MouseButton1Click:Connect(callback)    
end    
    
createBigButton("RESET", 8, doReset)    
    
createBigButton("BLOCK", 72, function()    
    local targetPlayer = getClosestPlayer()    
    if targetPlayer then    
        blockPlayerAuto(targetPlayer)    
    else    
        print("❌ Aucun joueur trouvé à proximité")    
    end    
end)    
    
createBigButton("FLASH", 136, doFlashTP)    
    
local slotsList = Instance.new("ScrollingFrame")    
slotsList.Size = UDim2.new(1, -20, 0, 135)    
slotsList.Position = UDim2.new(0, 10, 0, 75)    
slotsList.BackgroundTransparency = 1    
slotsList.ScrollBarThickness = 0    
slotsList.CanvasSize = UDim2.new(0, 0, 0, 480)    
slotsList.Parent = main    
    
local listLayout = Instance.new("UIListLayout")    
listLayout.Padding = UDim.new(0, 3)    
listLayout.FillDirection = Enum.FillDirection.Vertical    
listLayout.SortOrder = Enum.SortOrder.LayoutOrder    
listLayout.Parent = slotsList    
    
for i = 1, 20 do    
    local btn = Instance.new("TextButton")    
    btn.Size = UDim2.new(1, -8, 0, 22)    
    btn.BackgroundColor3 = (i == selectedSlot) and Color3.fromRGB(100, 100, 100) or Color3.fromRGB(50, 50, 50)    
    btn.Text = string.format("%02d", i)    
    btn.TextColor3 = Color3.fromRGB(220, 220, 220)    
    btn.Font = Enum.Font.GothamBold    
    btn.TextSize = 12    
    btn.TextXAlignment = Enum.TextXAlignment.Center    
    btn.Parent = slotsList    
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)    
      
    btn.MouseButton1Click:Connect(function()    
        selectedSlot = i    
        updateDelayDisplay()    
            
        configData.selectedSlot = selectedSlot    
        saveConfig(configData)    
            
        for _, b in ipairs(slotsList:GetChildren()) do    
            if b:IsA("TextButton") then    
                b.BackgroundColor3 = (tonumber(b.Text) == i) and Color3.fromRGB(100, 100, 100) or Color3.fromRGB(50, 50, 50)    
            end    
        end    
    end)    
end    
    
-- ====================== AUTO BALLOON PROTECTION ======================    
local punishDebounce = {}    
local previousPlayerPositions = {}    
    
local function isStealingMessageVisible()    
    for _, gui in ipairs(playerGui:GetDescendants()) do    
        if gui:IsA("TextLabel") or gui:IsA("TextBox") then    
            if gui.Text and string.find(gui.Text, "Someone is stealing your") then    
                return true    
            end    
        end    
    end    
    return false    
end    
    
task.spawn(function()    
    while task.wait(0.1) do    
        if settings.autoBalloon and core.AdminRemote then    
            if isStealingMessageVisible() then    
                for _, plr in ipairs(plrs:GetPlayers()) do    
                    if plr == player then continue end    
                    if not plr.Character then continue end    
                        
                    local tRoot = plr.Character:FindFirstChild("HumanoidRootPart")    
                    if not tRoot then continue end    
                        
                    local currentZ = tRoot.Position.Z    
                    local previousZ = previousPlayerPositions[plr.UserId] or currentZ    
                
                    if previousZ > 37 and currentZ <= 37 then    
                        local lastPunish = punishDebounce[plr.UserId] or 0    
                        if tick() - lastPunish > 3 then    
                            punishDebounce[plr.UserId] = tick()    
                            pcall(function()    
                                core.AdminRemote:InvokeServer("f888ee6e-c86d-46e1-93d7-0639d6635d42", plr, "balloon")    
                            end)    
                        end    
                    end    
                 
                    previousPlayerPositions[plr.UserId] = currentZ    
                end    
            end    
        end    
    end    
end)    
    
print("✅ SCRIPT MODIFIÉ : LOGIQUE DE FIN INVERSÉE SUR LES SLOTS 13, 14 ET 15 (RE-TP -> POTION -> FLASH) !")
