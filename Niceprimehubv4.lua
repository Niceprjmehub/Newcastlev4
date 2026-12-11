-- =========================================================================
-- 🔐 Bảng Nhập Key 5D + Cộng Dồn Giờ Key + Limitedcodeadmin (5 Người / 30h / 1 Lần/Acc)
-- =========================================================================

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Stats = game:GetService("Stats")

local KEY_DURATION_SECONDS = 12 * 60 * 60 -- 12 giờ mặc định
local ADMIN_FREE_KEY_DURATION = 1 * 60 * 60 -- 1 giờ khi nhập Admincode
local LIMITED_CODE_DURATION = 30 * 60 * 60 -- 30 giờ khi nhập Limitedcodeadmin
local LIMITED_CODE_MAX_USERS = 5 -- Giới hạn 5 người
local GET_KEY_URL = "https://niceprime085.github.io/key_script/"
local ADMIN_CODE_SECRET = "Admincode"
local LIMITED_ADMIN_CODE = "Limitedcodeadmin"

local localPlayer = Players.LocalPlayer
local parentGui = (localPlayer and localPlayer:FindFirstChild("PlayerGui")) or CoreGui
local userId = (localPlayer and localPlayer.UserId) or 0

local memoryStore = {}
local limitedMemoryUsers = {}
local limitedMemoryCount = 0
local menuLaunched = false
local activeKeyGui = nil

-- [AX_STAGE_HOOK]: Chờ khi có ý tưởng mới sẽ cắm thẳng patch vào đây
local AX_PendingPatchRegistry = {}
local function AX_ApplyStagedPatches(ctx)
	for _, patchFn in ipairs(AX_PendingPatchRegistry) do
		if type(patchFn) == "function" then
			pcall(patchFn, ctx)
		end
	end
end

-- Đăng ký sẵn công cụ 1 thanh 5D (FPS • Ping • Hoạt động • Thời gian server) vào tab Cài Đặt
table.insert(AX_PendingPatchRegistry, function(ctx)
	local ScreenGui = ctx.ScreenGui
	local TabSettings = ctx.Tabs and ctx.Tabs.TabSettings
	if not ScreenGui or not TabSettings then return end

	local sessionStart = os.clock()
	local serverStartRef = workspace:GetServerTimeNow()
	local barVisible = false

	local function fmtDuration(sec)
		local s = math.max(0, math.floor(tonumber(sec) or 0))
		local h = math.floor(s / 3600)
		local m = math.floor((s % 3600) / 60)
		local r = s % 60
		if h > 0 then
			return string.format("%02d:%02d:%02d", h, m, r)
		end
		return string.format("%02d:%02d", m, r)
	end

	local function readPingMs()
		local ok, val = pcall(function()
			local net = Stats and Stats:FindFirstChild("Network")
			local item = net and net:FindFirstChild("ServerStatsItem")
			local pingItem = item and item:FindFirstChild("Data Ping")
			return pingItem and pingItem:GetValue() or nil
		end)
		if ok and type(val) == "number" then
			return math.max(1, math.floor(val + 0.5))
		end
		local ok2, p = pcall(function()
			return Players.LocalPlayer and Players.LocalPlayer:GetNetworkPing()
		end)
		if ok2 and type(p) == "number" then
			return math.max(1, math.floor(p * 1000 + 0.5))
		end
		return 0
	end

	local w, h = 468, 40
	local depthBack = Instance.new("Frame")
	depthBack.Name = "NicePrime_5DInfo_Back"
	depthBack.Size = UDim2.new(0, w, 0, h)
	depthBack.Position = UDim2.new(0.5, -w / 2 + 7, 0, 19)
	depthBack.BackgroundColor3 = Color3.fromRGB(0, 175, 255)
	depthBack.BackgroundTransparency = 0.78
	depthBack.BorderSizePixel = 0
	depthBack.Visible = false
	depthBack.ZIndex = 58
	depthBack.Parent = ScreenGui
	Instance.new("UICorner", depthBack).CornerRadius = UDim.new(1, 0)

	local depthMid = Instance.new("Frame")
	depthMid.Name = "NicePrime_5DInfo_Mid"
	depthMid.Size = UDim2.new(0, w, 0, h)
	depthMid.Position = UDim2.new(0.5, -w / 2 + 3.5, 0, 15.5)
	depthMid.BackgroundColor3 = Color3.fromRGB(24, 34, 58)
	depthMid.BackgroundTransparency = 0.35
	depthMid.BorderSizePixel = 0
	depthMid.Visible = false
	depthMid.ZIndex = 59
	depthMid.Parent = ScreenGui
	Instance.new("UICorner", depthMid).CornerRadius = UDim.new(1, 0)

	local bar5D = Instance.new("Frame")
	bar5D.Name = "NicePrime_5DInfo_Bar"
	bar5D.Size = UDim2.new(0, w, 0, h)
	bar5D.Position = UDim2.new(0.5, -w / 2, 0, 12)
	bar5D.BackgroundColor3 = Color3.fromRGB(14, 18, 30)
	bar5D.BackgroundTransparency = 0.12
	bar5D.BorderSizePixel = 0
	bar5D.Visible = false
	bar5D.ZIndex = 60
	bar5D.Parent = ScreenGui
	Instance.new("UICorner", bar5D).CornerRadius = UDim.new(1, 0)

	local barGrad = Instance.new("UIGradient", bar5D)
	barGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(36, 48, 78)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(16, 20, 34)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(24, 38, 62))
	})
	barGrad.Rotation = 25

	local barStroke = Instance.new("UIStroke", bar5D)
	barStroke.Color = Color3.fromRGB(0, 215, 255)
	barStroke.Thickness = 1.5
	barStroke.Transparency = 0.2

	local infoLabel = Instance.new("TextLabel")
	infoLabel.Size = UDim2.new(1, -40, 1, 0)
	infoLabel.Position = UDim2.new(0, 14, 0, 0)
	infoLabel.BackgroundTransparency = 1
	infoLabel.Text = "FPS: -- | Ping: --ms | Hoạt động: 00:00 | Server: 00:00"
	infoLabel.TextColor3 = Color3.fromRGB(238, 248, 255)
	infoLabel.Font = Enum.Font.GothamBold
	infoLabel.TextSize = 11
	infoLabel.TextXAlignment = Enum.TextXAlignment.Left
	infoLabel.TextTruncate = Enum.TextTruncate.AtEnd
	infoLabel.ZIndex = 62
	infoLabel.Parent = bar5D

	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.new(0, 22, 0, 22)
	closeBtn.Position = UDim2.new(1, -28, 0.5, -11)
	closeBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	closeBtn.BackgroundTransparency = 0.88
	closeBtn.Text = "✕"
	closeBtn.TextColor3 = Color3.fromRGB(255, 130, 130)
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextSize = 11
	closeBtn.ZIndex = 63
	closeBtn.Parent = bar5D
	Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(1, 0)

	local function sync5DLayers()
		local vis = bar5D.Visible
		depthBack.Visible = vis
		depthMid.Visible = vis
		depthMid.Position = UDim2.new(bar5D.Position.X.Scale, bar5D.Position.X.Offset + 3.5, bar5D.Position.Y.Scale, bar5D.Position.Y.Offset + 3.5)
		depthBack.Position = UDim2.new(bar5D.Position.X.Scale, bar5D.Position.X.Offset + 7, bar5D.Position.Y.Scale, bar5D.Position.Y.Offset + 7)
	end

	local function set5DBarVisible(state)
		barVisible = (state == true)
		bar5D.Visible = barVisible
		sync5DLayers()
	end

	closeBtn.MouseButton1Click:Connect(function()
		set5DBarVisible(false)
	end)

	do
		local dragging, dragInput, dragStart, startPos
		bar5D.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStart = input.Position
				startPos = bar5D.Position
				input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then
						dragging = false
					end
				end)
			end
		end)
		bar5D.InputChanged:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				dragInput = input
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if dragging and input == dragInput then
				local delta = input.Position - dragStart
				bar5D.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
				sync5DLayers()
			end
		end)
	end

	task.spawn(function()
		local frames = 0
		local lastClock = os.clock()
		local fpsVal = 60

		RunService.RenderStepped:Connect(function()
			if not ScreenGui or not ScreenGui.Parent then return end
			frames += 1
			local now = os.clock()
			if now - lastClock >= 0.5 then
				fpsVal = math.max(1, math.floor(frames / (now - lastClock) + 0.5))
				frames = 0
				lastClock = now
			end
		end)

		while ScreenGui and ScreenGui.Parent do
			if barVisible then
				local pingMs = readPingMs()
				local activeSec = os.clock() - sessionStart
				local serverSec = math.max(0, workspace:GetServerTimeNow() - serverStartRef)
				infoLabel.Text = string.format(
					"FPS: %d  |  Ping: %dms  |  Hoạt động: %s  |  Server: %s",
					fpsVal,
					pingMs,
					fmtDuration(activeSec),
					fmtDuration(serverSec)
				)
			end
			task.wait(0.5)
		end
	end)

	TabSettings:Section("sec_5d_bar")
	TabSettings:Button("btn_toggle_5d_bar", nil, function()
		set5DBarVisible(not barVisible)
		if ctx.Notify then
			ctx.Notify("Nice Prime Hub V4", barVisible and "Đã mở thanh 5D (FPS/Ping/Hoạt động/Server)" or "Đã ẩn thanh 5D")
		end
	end)
end)

local function digestToken(raw)
    local s = tostring(raw or "")
    local h1 = 2166136261
    local h2 = 16777619
    for i = 1, #s do
        local b = string.byte(s, i)
        h1 = bit32.bxor(h1, b)
        h1 = (h1 * 16777619) % 4294967296
        h2 = bit32.bxor(bit32.band(bit32.lshift(h2, 5) + h2 + b, 4294967295), bit32.rshift(h1, 3))
    end
    return string.format("%08x%08x", h1, h2)
end

local function isAdminFreeCode(input)
    if type(input) ~= "string" then return false end
    return string.gsub(input, "%s+", "") == ADMIN_CODE_SECRET
end

local function isLimitedAdminCode(input)
    if type(input) ~= "string" then return false end
    return string.gsub(input, "%s+", "") == LIMITED_ADMIN_CODE
end

local EXPECTED_PREFIX = string.char(78, 105, 99, 101, 112, 114, 105, 109, 101, 104, 117, 98, 95)

local function isValidKey(input)
    if isAdminFreeCode(input) or isLimitedAdminCode(input) then
        return true
    end
    if type(input) ~= "string" then
        return false
    end
    local cleaned = string.gsub(input, "%s+", "")
    if #cleaned < 14 or #cleaned > 128 then
        return false
    end

    local actualPrefix = string.sub(cleaned, 1, #EXPECTED_PREFIX)
    if string.lower(actualPrefix) ~= string.lower(EXPECTED_PREFIX) then
        return false
    end

    local suffix = string.sub(cleaned, #EXPECTED_PREFIX + 1)
    if #suffix < 1 or string.match(suffix, "^[%w_%-]+$") == nil then
        return false
    end

    return true
end

local function copyGetKeyLinkToClipboard()
    local copied = false
    local clipFn = (type(setclipboard) == "function" and setclipboard)
        or (type(toclipboard) == "function" and toclipboard)
        or (type(set_clipboard) == "function" and set_clipboard)
        or (type(Clipboard) == "table" and type(Clipboard.set) == "function" and Clipboard.set)

    if clipFn then
        copied = pcall(clipFn, GET_KEY_URL)
    end

    if not copied then
        pcall(function()
            if UserInputService.SetClipboard then
                UserInputService:SetClipboard(GET_KEY_URL)
                copied = true
            end
        end)
    end

    return copied
end

local CurrentLang = "vi"
local LangListeners = {}

local KeyText = {
    title = { vi = "NICE PRIME • KHÓA 5D", en = "NICE PRIME • KEY 5D" },
    title_add = { vi = "NICE PRIME • THÊM GIỜ KEY", en = "NICE PRIME • ADD KEY TIME" },
    lang_btn = { vi = "Ngôn ngữ: Tiếng Việt", en = "Language: English" },
    expiry_prefix = { vi = "Thời hạn Key :", en = "Key Duration :" },
    expiry_none = { vi = "Chưa kích hoạt", en = "Not active" },
    expiry_expired = { vi = "Đã hết hạn", en = "Expired" },
    sub_checking = { vi = "Đang kiểm tra trạng thái tài khoản...", en = "Checking account key status..." },
    sub_saved = { vi = "Tài khoản đã được lưu mã khóa hợp lệ", en = "Account has a saved valid key" },
    sub_enter = { vi = "Vui lòng Lấy Key và nhập mã xác thực để mở menu", en = "Please Get Key and enter your verification code to unlock" },
    sub_add_time = { vi = "Nhập mã key để cộng dồn thêm thời gian cho tài khoản này", en = "Enter a key code to stack more duration onto this account" },
    sub_re_getkey = { vi = "Hết thời hạn mã khóa, vui lòng Lấy Key mới và nhập lại", en = "Key expired, please Get Key again and enter a new one" },
    admin_hint = { vi = "Admincode = +1h | Limitedcodeadmin = +30h (5 người, 1 lần/acc)", en = "Admincode = +1h | Limitedcodeadmin = +30h (5 users, 1x/acc)" },
    placeholder = { vi = "Dán mã key của bạn vào đây...", en = "Paste your key here..." },
    getkey_btn = { vi = "Lấy Key", en = "Get Key" },
    verify_btn = { vi = "Xác Nhận Key", en = "Verify Key" },
    add_verify_btn = { vi = "Cộng Thêm Giờ", en = "Add Duration" },
    verifying_btn = { vi = "Đang Xác Nhận...", en = "Verifying..." },
    getkey_copied = { vi = "Đã sao chép liên kết Lấy Key! Dán vào trình duyệt để lấy mã.", en = "Get Key link copied! Paste in browser to get your key." },
    getkey_fallback = { vi = "Liên kết Lấy Key: " .. GET_KEY_URL, en = "Get Key Link: " .. GET_KEY_URL },
    valid_msg = { vi = "Xác thực thành công • Đang mở menu...", en = "Verified • Opening menu..." },
    added_msg = { vi = "Đã cộng thêm thời gian key thành công!", en = "Added extra key duration successfully!" },
    admin_free_msg = { vi = "Đã kích hoạt & cộng +1 giờ Free Key!", en = "Activated & added +1h Free Key!" },
    limited_success_msg = { vi = "Đã kích hoạt Limitedcodeadmin (+30 giờ) thành công!", en = "Activated Limitedcodeadmin (+30h) successfully!" },
    limited_used_acc = { vi = "Tài khoản này đã sử dụng Limitedcodeadmin rồi (mỗi acc 1 lần).", en = "This account already used Limitedcodeadmin (1x per account)." },
    limited_full_msg = { vi = "Limitedcodeadmin đã đủ giới hạn 5 người sử dụng!", en = "Limitedcodeadmin reached the 5-user limit!" },
    invalid_msg = { vi = "Mã key không hợp lệ, vui lòng kiểm tra lại.", en = "Invalid key code, please check again." },
    expired_alert = { vi = "Đã hết thời gian key. Vui lòng Lấy Key mới!", en = "Key duration ended. Please Get Key again!" },
}

local function T(key)
    local entry = KeyText[key]
    if not entry then return key end
    return entry[CurrentLang] or entry.vi
end

local function formatRemainingTime(secondsLeft)
    local sec = math.max(0, math.floor(secondsLeft))
    local h = math.floor(sec / 3600)
    local m = math.floor((sec % 3600) / 60)
    local s = sec % 60
    if CurrentLang == "vi" then
        return string.format("%02d giờ %02d phút %02d giây", h, m, s)
    end
    return string.format("%02dh %02dm %02ds", h, m, s)
end

local function formatCompactCountdown(secondsLeft)
    local sec = math.max(0, math.floor(secondsLeft))
    local h = math.floor(sec / 3600)
    local m = math.floor((sec % 3600) / 60)
    local s = sec % 60
    return string.format("%02d:%02d:%02d", h, m, s)
end

local function registerLangCallback(fn)
    table.insert(LangListeners, fn)
    pcall(fn, CurrentLang)
end

local function applyLanguageToAll(newLang)
    CurrentLang = (newLang == "en") and "en" or "vi"
    for _, fn in ipairs(LangListeners) do
        pcall(fn, CurrentLang)
    end
end

local function getStorageFileName()
    return "np_auth_" .. digestToken("acc_" .. tostring(userId)) .. ".dat"
end

local function getLimitedAccountFileName()
    return "np_lim_acc_" .. digestToken("lim_acc_" .. tostring(userId)) .. ".dat"
end

local LIMITED_GLOBAL_FILE = "np_lim_global_v1.dat"

local function safeReadFile(path)
    if type(isfile) == "function" and type(readfile) == "function" then
        local ok, content = pcall(function()
            return isfile(path) and readfile(path) or nil
        end)
        if ok then return content end
    end
    return nil
end

local function safeWriteFile(path, content)
    if type(writefile) == "function" then
        pcall(writefile, path, tostring(content))
    end
end

local function hasUsedLimitedCodeOnAccount()
    if limitedMemoryUsers[userId] == true then return true end
    local raw = safeReadFile(getLimitedAccountFileName())
    if raw and string.match(tostring(raw), "USED_1") then
        limitedMemoryUsers[userId] = true
        return true
    end
    return false
end

local function markLimitedCodeUsedOnAccount()
    limitedMemoryUsers[userId] = true
    safeWriteFile(getLimitedAccountFileName(), "USED_1")
end

local function getLimitedGlobalCount()
    local count = limitedMemoryCount
    local raw = safeReadFile(LIMITED_GLOBAL_FILE)
    if raw then
        local num = tonumber(string.match(tostring(raw), "(%d+)"))
        if num and num > count then count = num end
    end
    return count
end

local function incrementLimitedGlobalCount()
    local nextCount = getLimitedGlobalCount() + 1
    limitedMemoryCount = math.max(limitedMemoryCount, nextCount)
    safeWriteFile(LIMITED_GLOBAL_FILE, tostring(limitedMemoryCount))
    return limitedMemoryCount
end

local function clearSavedKey()
    memoryStore[userId] = nil
    if type(isfile) == "function" and type(delfile) == "function" then
        local path = getStorageFileName()
        pcall(function()
            if isfile(path) then delfile(path) end
        end)
    end
end

local function saveKeyForAccount(keyText, customDuration, currentRecord)
    local duration = customDuration or KEY_DURATION_SECONDS
    local now = os.time()
    local baseTime = now
    if currentRecord and tonumber(currentRecord.expiresAt) and tonumber(currentRecord.expiresAt) > now then
        baseTime = tonumber(currentRecord.expiresAt)
    end
    local expireAt = baseTime + duration
    local sig = digestToken(tostring(userId) .. ":" .. tostring(expireAt) .. ":" .. keyText)
    local record = {
        sig = sig,
        userId = userId,
        expiresAt = expireAt
    }
    memoryStore[userId] = record
    safeWriteFile(getStorageFileName(), string.format("%d|%s", expireAt, sig))
    return record
end

local function loadSavedKeyForAccount()
    local now = os.time()
    local raw = safeReadFile(getStorageFileName())
    if type(raw) == "string" and raw ~= "" then
        local expStr, savedSig = string.match(raw, "^(%d+)|([0-9a-fA-F]+)$")
        local expNum = tonumber(expStr)
        if expNum and savedSig and #savedSig == 16 then
            if now < expNum then
                return { sig = savedSig, userId = userId, expiresAt = expNum }
            else
                clearSavedKey()
            end
        end
    end

    local mem = memoryStore[userId]
    if mem and mem.userId == userId and mem.expiresAt and mem.sig then
        if now < mem.expiresAt then
            return mem
        else
            clearSavedKey()
        end
    end

    return nil
end

local create5DKeySystem
local activeExpiryWatcherToken = 0
local sharedActiveRecord = nil

local function startExpiryWatcher(record)
    activeExpiryWatcherToken += 1
    local myToken = activeExpiryWatcherToken
    task.spawn(function()
        while record and record.expiresAt and myToken == activeExpiryWatcherToken do
            if (record.expiresAt - os.time()) <= 0 then
                clearSavedKey()
                sharedActiveRecord = nil
                menuLaunched = false
                if activeKeyGui and activeKeyGui.Parent then
                    activeKeyGui:Destroy()
                    activeKeyGui = nil
                end
                create5DKeySystem(nil, true, false)
                break
            end
            task.wait(1)
        end
    end)
end

local function runNicePrimeOnce(activeKeyRecord)
    sharedActiveRecord = activeKeyRecord or sharedActiveRecord
    if menuLaunched then return end
    menuLaunched = true

    task.spawn(function()
        local V3_Players = game:GetService("Players")
        local V3_RunService = game:GetService("RunService")
        local V3_TweenService = game:GetService("TweenService")
        local V3_UserInputService = game:GetService("UserInputService")
        local V3_ReplicatedStorage = game:GetService("ReplicatedStorage")
        local V3_TeleportService = game:GetService("TeleportService")
        local V3_HttpService = game:GetService("HttpService")
        local V3_Workspace = game:GetService("Workspace")
        local V3_VirtualUser = game:GetService("VirtualUser")
        local V3_Camera = V3_Workspace.CurrentCamera

        local V3_LocalPlayer = V3_Players.LocalPlayer
        local V3_PlayerGui = (V3_LocalPlayer and (V3_LocalPlayer:FindFirstChildOfClass("PlayerGui") or V3_LocalPlayer:WaitForChild("PlayerGui", 10))) or CoreGui

        if V3_PlayerGui and V3_PlayerGui:FindFirstChild("NicePrimeHub_BF_V3") then
            V3_PlayerGui.NicePrimeHub_BF_V3:Destroy()
        end

        local TOGGLE_IMAGE_URL = "https://raw.githubusercontent.com/NicePrime085/thelimebro78j/refs/heads/main/genshin-impact-18-nhan-vat-fontaine-3.jpg"
        local TOGGLE_FILE_NAME = "NicePrimeHub_Toggle_Fontaine3.jpg"
        local TOGGLE_FRAME_URL = "https://raw.githubusercontent.com/NicePrime085/new/refs/heads/main/images%20(21).jpeg"
        local TOGGLE_FRAME_FILE_NAME = "NicePrimeHub_ToggleFrame_21.jpeg"
        local BG_IMAGE_URL = "https://raw.githubusercontent.com/NicePrime085/thelimebro78/refs/heads/main/images%20(20).jpeg"
        local BG_FILE_NAME = "NicePrimeHub_BG_20.jpeg"

        local function resolveCustomImageAsset(url, fileName)
            local ok, assetId = pcall(function()
                local getAsset = getcustomasset or getsynasset
                if not getAsset or not writefile or not isfile then return "" end
                if not isfile(fileName) then
                    local rawData = game:HttpGet(url)
                    if rawData and #rawData > 0 then writefile(fileName, rawData) end
                end
                return isfile(fileName) and getAsset(fileName) or ""
            end)
            return (ok and type(assetId) == "string") and assetId or ""
        end

        local LangTranslations = {
            ["loading_title"] = { vi = "Nice Prime Hub | Blox Fruit V4", en = "Nice Prime Hub | Blox Fruit V4" },
            ["loading_init"] = { vi = "Đang khởi tạo giao diện & dữ liệu...", en = "Initializing interface & data..." },
            ["loading_20"] = { vi = "Đang khởi tạo giao diện & Ảnh đại diện...", en = "Initializing interface & Avatar..." },
            ["loading_50"] = { vi = "Đang nạp hệ thống Cày cấp & Danh sách...", en = "Loading Farm system & Dropdowns..." },
            ["loading_80"] = { vi = "Đang hiệu chuẩn điều hướng Sự kiện Biển & Tộc V4...", en = "Calibrating Sea Events & Race V4..." },
            ["loading_100"] = { vi = "Tải hoàn tất 100%!", en = "Loaded 100% complete!" },
            ["post_header"] = { vi = "Nhà phát triển - Quản trị viên", en = "Developer - Script Admin" },
            ["post_admin"] = { vi = "Quản trị viên Nice Prime", en = "Admin Nice Prime" },
            ["post_tiktok"] = { vi = "TikTok: Niceprime.gg", en = "TikTok: Niceprime.gg" },
            ["understood"] = { vi = "Đã hiểu", en = "Understood" },
            ["key_countdown"] = { vi = "⏳ %s", en = "⏳ %s" },
            ["search_ph"] = { vi = "🔍 Tìm chức năng...", en = "🔍 Search features..." },
            ["confirm_title"] = { vi = "Xác nhận", en = "Confirm" },
            ["confirm_desc"] = { vi = "Bạn có chắc muốn chạy hành động này?", en = "Are you sure you want to run this action?" },
            ["confirm_yes"] = { vi = "Xác nhận", en = "Confirm" },
            ["confirm_no"] = { vi = "Hủy", en = "Cancel" },
            ["hub_name"] = { vi = "Nice Prime Hub V4", en = "Nice Prime Hub V4" },
            ["top_title_base"] = { vi = "Nice Prime Hub | Blox Fruit", en = "Nice Prime Hub | Blox Fruit" },
            ["top_version_tag"] = { vi = "V4", en = "V4" },
            ["welcome_msg"] = { vi = "Chào mừng tới Nice Prime Hub | Blox Fruit V4!", en = "Welcome to Nice Prime Hub | Blox Fruit V4!" },
            ["state_on"] = { vi = "BẬT", en = "ON" },
            ["state_off"] = { vi = "TẮT", en = "OFF" },
            ["activated_prefix"] = { vi = "Đã kích hoạt: ", en = "Activated: " },
            ["ran_prefix"] = { vi = "Đã chạy: ", en = "Executed: " },
            ["tab_autofarm"] = { vi = "Tự Động Cày", en = "Auto Farm" },
            ["tab_pvp"] = { vi = "Chiến Đấu PvP", en = "PvP Combat" },
            ["tab_sea"] = { vi = "Sự Kiện Biển", en = "Sea Events" },
            ["tab_racev4"] = { vi = "Tộc V4", en = "Race V4" },
            ["tab_hop"] = { vi = "Chuyển Server", en = "Server Hop" },
            ["tab_raid"] = { vi = "Đột Kích (Raid)", en = "Raid" },
            ["tab_combat"] = { vi = "Kỹ Năng & Haki", en = "Combat & Haki" },
            ["tab_fruit"] = { vi = "Trái & Chỉ Số", en = "Fruit & Stats" },
            ["tab_tp"] = { vi = "Dịch Chuyển", en = "Teleport" },
            ["tab_vis"] = { vi = "Hiển Thị & FPS", en = "Visuals & FPS" },
            ["tab_settings"] = { vi = "Cài Đặt", en = "Settings" },
            ["elite_status_yes"] = { vi = "Thợ Săn Tinh Anh: ✅ Có mục tiêu", en = "Elite Hunter: ✅ Available" },
            ["elite_status_no"] = { vi = "Thợ Săn Tinh Anh: ❌ Chưa có", en = "Elite Hunter: ❌ Unavailable" },
            ["profile_sub"] = { vi = "Chế độ: %s | Cấp %s", en = "Mode: %s | Lv.%s" },
            ["fps_pill"] = { vi = "Khung hình: %s", en = "FPS: %s" },
            ["sec_select_farm"] = { vi = "Chọn Chế Độ & Cày Cấp", en = "Select Mode & Farm" },
            ["dd_farm"] = { vi = "Chế độ cày", en = "Farm Mode" },
            ["mode_katakuri"] = { vi = "Katakuri", en = "Katakuri" },
            ["mode_bone"] = { vi = "Cày Xương", en = "Bones" },
            ["mode_level"] = { vi = "Cày Cấp", en = "Level" },
            ["mode_elite"] = { vi = "Thợ Săn Tinh Anh", en = "Elite Hunter" },
            ["tog_autofarm"] = { vi = "Tự Động Cày (Auto Farm)", en = "Auto Farm" },
            ["tog_autoquest"] = { vi = "Tự Động Nhận & Trả Nhiệm Vụ", en = "Auto Accept & Turn In Quest" },
            ["tog_autoboss"] = { vi = "Tự Động Đánh Trùm (Boss)", en = "Auto Farm Boss" },
            ["tog_autochest"] = { vi = "Tự Động Nhặt Rương", en = "Auto Collect Chests" },
            ["sec_mastery_farm"] = { vi = "Thông Thạo & Tùy Chỉnh Cày", en = "Mastery & Farm Settings" },
            ["tog_mast_fruit"] = { vi = "Tự Động Cày Thông Thạo Trái Ác Quỷ", en = "Auto Blox Fruit Mastery" },
            ["tog_mast_sword"] = { vi = "Tự Động Cày Thông Thạo Kiếm", en = "Auto Sword Mastery" },
            ["tog_fast_atk"] = { vi = "Đánh Nhanh Liên Tục", en = "Fast Attack" },
            ["tog_bring_mob"] = { vi = "Gom Quái (Từ 4 Con Trở Lên)", en = "Bring Mob (Group 4+)" },
            ["sld_farm_dist"] = { vi = "Khoảng cách đứng đánh", en = "Farm Distance" },
            ["sec_pvp_esp"] = { vi = "Định Vị Người Chơi (Đường Kẻ + Khung + Máu)", en = "Player ESP (Line + Box + HP + Dist)" },
            ["tog_pvp_esp"] = { vi = "Bật Định Vị Người Chơi", en = "Enable Player ESP" },
            ["sec_pvp_aim"] = { vi = "Khóa Mục Tiêu & Vòng Chiêu Thức", en = "Aimlock & Skill Circle" },
            ["tog_aimlock"] = { vi = "Khóa Mục Tiêu (Vòng Sáng Quanh Địch)", en = "Aimlock (Ring Around Target)" },
            ["tog_pov"] = { vi = "Vòng Tròn Dính Chiêu (POV)", en = "Skill Lock Circle (POV)" },
            ["sld_pov_rad"] = { vi = "Bán Kính Vòng Tròn", en = "Circle Radius" },
            ["sec_sea"] = { vi = "Săn Sự Kiện Biển & Thuyền (Bến Tiki)", en = "Sea Events & Boat Hunt (Tiki Outpost)" },
            ["dd_boat"] = { vi = "Loại Thuyền", en = "Boat Type" },
            ["tog_sea"] = { vi = "Tự Động Săn Sự Kiện Biển", en = "Auto Hunt Sea Events" },
            ["sld_boat_spd"] = { vi = "Tốc Độ Lái Thuyền", en = "Boat Sail Speed" },
            ["btn_tiki_dock"] = { vi = "Bay Tới Bến Cảng Tiki", en = "Fly to Tiki Outpost Dock" },
            ["btn_buy_boat"] = { vi = "Mua Thuyền Ngay Tại Bến", en = "Buy Boat at Dock Now" },
            ["sec_racev4_auto"] = { vi = "Tự Động Thức Tỉnh & Thử Thách Tộc V4", en = "Auto Race V4 Awakening & Trials" },
            ["tog_v4_mirage"] = { vi = "Tự Động Bay Tới Đảo Bí Ẩn (Mirage)", en = "Auto Fly to Mirage Island" },
            ["tog_v4_moon"] = { vi = "Tự Động Nhìn Trăng & Kích Hoạt Tộc V4", en = "Auto Look at Moon & Awaken V4" },
            ["tog_v4_trial"] = { vi = "Tự Động Hoàn Thành Thử Thách Tộc V4", en = "Auto Complete Race V4 Trials" },
            ["tog_v4_gear"] = { vi = "Tự Động Nâng Cấp / Luyện Bánh Răng V4", en = "Auto Train / Upgrade Gear" },
            ["sec_racev4_tp"] = { vi = "Dịch Chuyển Nhanh Tộc V4", en = "Race V4 Quick Teleport" },
            ["btn_v4_temple"] = { vi = "Dịch Chuyển Tới Đền Thời Gian (Temple of Time)", en = "Teleport to Temple of Time" },
            ["btn_v4_mirage"] = { vi = "Bay Tới Đảo Bí Ẩn (Mirage Island)", en = "Fly to Mirage Island" },
            ["btn_v4_awaken"] = { vi = "Kích Hoạt Biến Hình Tộc (Awaken Race)", en = "Trigger Race Awakening" },
            ["sec_hop"] = { vi = "Tự Động Chuyển Máy Chủ (Server Hop)", en = "Automatic Server Hop" },
            ["tog_hop_low"] = { vi = "Tự Động Tìm Server Ít Người (1-2 Người)", en = "Auto Hop Low Player Server (1-2 Players)" },
            ["tog_hop_katakuri"] = { vi = "Tự Động Tìm Server Có Katakuri", en = "Auto Hop Server with Katakuri" },
            ["tog_hop_rip"] = { vi = "Tự Động Tìm Server Có Rip_indra", en = "Auto Hop Server with Rip_indra" },
            ["btn_hop_now"] = { vi = "Đổi Server Ngay Bây Giờ", en = "Hop Server Right Now" },
            ["hop_scanning"] = { vi = "Đang quét máy chủ phù hợp...", en = "Scanning matching servers..." },
            ["hop_found_boss"] = { vi = "Đã tìm thấy %s trong máy chủ hiện tại!", en = "Found %s in current server!" },
            ["hop_no_match"] = { vi = "Chưa thấy máy chủ khớp điều kiện, đang thử lại...", en = "No matching server found yet, retrying..." },
            ["sec_raid_main"] = { vi = "Tự Động Đột Kích & Bay Đúng Đảo Raid", en = "Auto Raid & Accurate Raid Island Flight" },
            ["tog_auto_raid"] = { vi = "Tự Động Đột Kích (Bay Đúng Đảo + Đánh Quái)", en = "Auto Raid (Exact Island + Kill Mobs)" },
            ["btn_tp_exact_raid"] = { vi = "Bay Đúng Tới Đảo Raid Hiện Tại", en = "Fly to Current Raid Island" },
            ["btn_raid_next_isl"] = { vi = "Chuyển Sang Đảo Raid Tiếp Theo", en = "Move to Next Raid Island" },
            ["raid_found_isl"] = { vi = "Đã khóa chuẩn tọa độ đảo Raid: %s", en = "Locked exact Raid island: %s" },
            ["raid_fallback_isl"] = { vi = "Không thấy đảo Raid động, bay tới tọa độ Raid dự phòng.", en = "No dynamic Raid island found, using fallback Raid spot." },
            ["sec_combat"] = { vi = "Chiến Đấu & Haki", en = "Combat & Haki" },
            ["tog_haki"] = { vi = "Tự Động Bật Haki Vũ Trang", en = "Auto Buso Haki" },
            ["tog_ken"] = { vi = "Tự Động Bật Haki Quan Sát", en = "Auto Observation Haki" },
            ["tog_killaura"] = { vi = "Vùng Sát Thương (Đánh 2 Mục Tiêu)", en = "Kill Aura (Hit 2 Targets)" },
            ["sld_aura_rng"] = { vi = "Tầm Quét Vùng Sát Thương", en = "Kill Aura Range" },
            ["sld_ws"] = { vi = "Tốc Độ Chạy", en = "Walk Speed" },
            ["sld_jp"] = { vi = "Độ Cao Nhảy", en = "Jump Power" },
            ["sec_fruit"] = { vi = "Trái Ác Quỷ", en = "Blox Fruits" },
            ["btn_rand_fruit"] = { vi = "Quay Ngẫu Nhiên Trái Ác Quỷ", en = "Random Blox Fruit (Gacha)" },
            ["conf_rand_fruit"] = { vi = "Mua ngẫu nhiên một trái ác quỷ?", en = "Buy a random Blox Fruit?" },
            ["btn_store_fruit"] = { vi = "Cất Trái Đang Cầm Vào Kho", en = "Store Equipped Fruit in Inventory" },
            ["sec_stats"] = { vi = "Tự Động Cộng Điểm Chỉ Số", en = "Auto Assign Stat Points" },
            ["tog_st_melee"] = { vi = "Tự Động Cộng Cận Chiến (Melee)", en = "Auto Stats Melee" },
            ["tog_st_def"] = { vi = "Tự Động Cộng Phòng Thủ (Defense)", en = "Auto Stats Defense" },
            ["tog_st_sword"] = { vi = "Tự Động Cộng Kiếm (Sword)", en = "Auto Stats Sword" },
            ["tog_st_gun"] = { vi = "Tự Động Cộng Súng (Gun)", en = "Auto Stats Gun" },
            ["tog_st_fruit"] = { vi = "Tự Động Cộng Trái Ác Quỷ", en = "Auto Stats Blox Fruit" },
            ["sec_world_tp"] = { vi = "Chuyển Vùng Biển (Sea)", en = "Sea Travel (World)" },
            ["btn_sea1"] = { vi = "Dịch Chuyển Sang Sea 1", en = "Travel to First Sea (Sea 1)" },
            ["conf_sea1"] = { vi = "Chuyển sang Sea 1?", en = "Travel to First Sea?" },
            ["btn_sea2"] = { vi = "Dịch Chuyển Sang Sea 2", en = "Travel to Second Sea (Sea 2)" },
            ["conf_sea2"] = { vi = "Chuyển sang Sea 2?", en = "Travel to Second Sea?" },
            ["btn_sea3"] = { vi = "Dịch Chuyển Sang Sea 3", en = "Travel to Third Sea (Sea 3)" },
            ["conf_sea3"] = { vi = "Chuyển sang Sea 3?", en = "Travel to Third Sea?" },
            ["sec_quick_tp"] = { vi = "Điểm Đến Nhanh & Đảo", en = "Quick Spots & Islands" },
            ["btn_tp_tiki"] = { vi = "Bay Tới Đảo Tiki", en = "Fly to Tiki Outpost" },
            ["btn_tp_raid"] = { vi = "Bay Tới Đảo Đột Kích (Raid)", en = "Fly to Raid Island" },
            ["btn_respawn"] = { vi = "Về Điểm Hồi Sinh", en = "Return to Spawn / Respawn" },
            ["btn_rejoin"] = { vi = "Vào Lại Máy Chủ Mới", en = "Join Another Server" },
            ["conf_rejoin"] = { vi = "Tìm máy chủ khác?", en = "Find another server?" },
            ["sec_esp"] = { vi = "Định Vị Vật Thể (ESP)", en = "Object Visuals (ESP)" },
            ["tog_esp_plr"] = { vi = "Định Vị Người Chơi", en = "Player ESP" },
            ["tog_esp_fruit"] = { vi = "Định Vị Trái Ác Quỷ Rơi", en = "Dropped Fruit ESP" },
            ["tog_esp_isl"] = { vi = "Định Vị Đảo & Sự Kiện", en = "Island & Event ESP" },
            ["sec_glass_fps"] = { vi = "Giao Diện Kính Mờ & Hiệu Năng", en = "Liquid Glass UI & Performance" },
            ["sld_glass"] = { vi = "Độ Mờ Nền Kính (%)", en = "Glass Opacity (%)" },
            ["btn_fps"] = { vi = "Tối Ưu Khung Hình (Tăng FPS)", en = "Boost FPS (Optimize Graphics)" },
            ["conf_fps"] = { vi = "Giảm hiệu ứng đồ họa để tăng khung hình?", en = "Reduce visual effects to boost FPS?" },
            ["sec_key_mgr"] = { vi = "Quản Lý & Cộng Dồn Thời Gian Key", en = "Key Duration & Stacking" },
            ["btn_add_key_time"] = { vi = "Thêm Giờ Key (+ Cộng Dồn)", en = "Add Key Time (+ Stack)" },
            ["sec_5d_bar"] = { vi = "Thanh Hiển Thị 5D (FPS • Ping • Server)", en = "5D Telemetry Bar (FPS • Ping • Server)" },
            ["btn_toggle_5d_bar"] = { vi = "Bật / Tắt Thanh 5D (FPS, Ping, Hoạt Động, Server)", en = "Toggle 5D Bar (FPS, Ping, Uptime, Server)" },
            ["sec_menu_cfg"] = { vi = "Cài Đặt Menu & Tiện Ích", en = "Menu & Utility Settings" },
            ["tog_anti_afk"] = { vi = "Tự Động Chống Treo Máy (Anti-AFK)", en = "Auto Anti-AFK" },
            ["btn_reset_toggle_pos"] = { vi = "Đặt Lại Vị Trí Nút Bật/Tắt", en = "Reset Toggle Button Position" },
        }

        local V3_Lang = CurrentLang
        local V3_LangListeners = {}

        local function L(key, ...)
            local entry = LangTranslations[key]
            local raw = entry and (entry[V3_Lang] or entry.vi) or key
            if select("#", ...) > 0 then
                return string.format(raw, ...)
            end
            return raw
        end

        local function getModeLocalizedLabel(modeVal)
            if modeVal == "Katakuri" then return L("mode_katakuri") end
            if modeVal == "Xương" then return L("mode_bone") end
            if modeVal == "Elite Hunter" then return L("mode_elite") end
            return L("mode_level")
        end

        local function RegisterLang(fn)
            table.insert(V3_LangListeners, fn)
            pcall(fn, V3_Lang)
        end

        local Theme = {
            GlassBg = Color3.fromRGB(20, 15, 20),
            GlassTransparency = 0.24,
            CardBg = Color3.fromRGB(34, 25, 34),
            CardTransparency = 0.34,
            Accent = Color3.fromRGB(248, 170, 38),
            AccentSoft = Color3.fromRGB(255, 215, 125),
            Stroke = Color3.fromRGB(255, 215, 135),
            TextPrimary = Color3.fromRGB(255, 255, 255),
            TextSecondary = Color3.fromRGB(218, 206, 214),
            Success = Color3.fromRGB(72, 222, 136),
            Danger = Color3.fromRGB(255, 95, 95)
        }

        local ScreenGui = Instance.new("ScreenGui")
        ScreenGui.Name = "NicePrimeHub_BF_V3"
        ScreenGui.ResetOnSpawn = false
        ScreenGui.DisplayOrder = 999
        ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        ScreenGui.Parent = V3_PlayerGui

        local ToastHolder = Instance.new("Frame")
        ToastHolder.Size = UDim2.new(0, 275, 1, -24)
        ToastHolder.Position = UDim2.new(1, -289, 0, 12)
        ToastHolder.BackgroundTransparency = 1
        ToastHolder.ZIndex = 50
        ToastHolder.Parent = ScreenGui

        local ToastLayout = Instance.new("UIListLayout")
        ToastLayout.Padding = UDim.new(0, 8)
        ToastLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
        ToastLayout.Parent = ToastHolder

        local function Notify(title, msg)
            local Toast = Instance.new("Frame")
            Toast.Size = UDim2.new(1, 0, 0, 56)
            Toast.BackgroundColor3 = Color3.fromRGB(28, 21, 28)
            Toast.BackgroundTransparency = 0.14
            Toast.ZIndex = 51
            Toast.Parent = ToastHolder
            Instance.new("UICorner", Toast).CornerRadius = UDim.new(0, 12)

            local st = Instance.new("UIStroke", Toast)
            st.Color = Theme.Stroke
            st.Transparency = 0.4

            local t1 = Instance.new("TextLabel")
            t1.Size = UDim2.new(1, -16, 0, 20)
            t1.Position = UDim2.new(0, 10, 0, 6)
            t1.BackgroundTransparency = 1
            t1.Text = title
            t1.TextColor3 = Theme.AccentSoft
            t1.Font = Enum.Font.GothamBold
            t1.TextSize = 12
            t1.TextXAlignment = Enum.TextXAlignment.Left
            t1.ZIndex = 52
            t1.Parent = Toast

            local t2 = Instance.new("TextLabel")
            t2.Size = UDim2.new(1, -16, 0, 22)
            t2.Position = UDim2.new(0, 10, 0, 26)
            t2.BackgroundTransparency = 1
            t2.Text = msg
            t2.TextColor3 = Theme.TextPrimary
            t2.Font = Enum.Font.Gotham
            t2.TextSize = 11
            t2.TextXAlignment = Enum.TextXAlignment.Left
            t2.TextTruncate = Enum.TextTruncate.AtEnd
            t2.ZIndex = 52
            t2.Parent = Toast

            task.delay(2.6, function()
                if Toast and Toast.Parent then
                    local fade = V3_TweenService:Create(Toast, TweenInfo.new(0.25), {BackgroundTransparency = 1})
                    fade:Play()
                    fade.Completed:Wait()
                    if Toast.Parent then Toast:Destroy() end
                end
            end)
        end

        local LoadingFrame = Instance.new("Frame")
        LoadingFrame.Name = "LoadingFrame"
        LoadingFrame.Size = UDim2.new(0, 390, 0, 185)
        LoadingFrame.Position = UDim2.new(0.5, -195, 0.5, -92)
        LoadingFrame.BackgroundColor3 = Theme.GlassBg
        LoadingFrame.BackgroundTransparency = 0.1
        LoadingFrame.BorderSizePixel = 0
        LoadingFrame.ClipsDescendants = true
        LoadingFrame.ZIndex = 80
        LoadingFrame.Parent = ScreenGui
        Instance.new("UICorner", LoadingFrame).CornerRadius = UDim.new(0, 20)

        local LoadStroke = Instance.new("UIStroke", LoadingFrame)
        LoadStroke.Color = Theme.Stroke
        LoadStroke.Thickness = 1.6
        LoadStroke.Transparency = 0.25

        local LoadBgImg = Instance.new("ImageLabel")
        LoadBgImg.Size = UDim2.new(1, 0, 1, 0)
        LoadBgImg.BackgroundTransparency = 1
        LoadBgImg.Image = ""
        LoadBgImg.ImageTransparency = 0.32
        LoadBgImg.ScaleType = Enum.ScaleType.Crop
        LoadBgImg.ZIndex = 80
        LoadBgImg.Parent = LoadingFrame
        Instance.new("UICorner", LoadBgImg).CornerRadius = UDim.new(0, 20)

        local LoadDarkMask = Instance.new("Frame")
        LoadDarkMask.Size = UDim2.new(1, 0, 1, 0)
        LoadDarkMask.BackgroundColor3 = Color3.fromRGB(16, 12, 18)
        LoadDarkMask.BackgroundTransparency = 0.36
        LoadDarkMask.BorderSizePixel = 0
        LoadDarkMask.ZIndex = 81
        LoadDarkMask.Parent = LoadingFrame
        Instance.new("UICorner", LoadDarkMask).CornerRadius = UDim.new(0, 20)

        local LoadTitle = Instance.new("TextLabel")
        LoadTitle.Size = UDim2.new(1, -32, 0, 30)
        LoadTitle.Position = UDim2.new(0, 16, 0, 22)
        LoadTitle.BackgroundTransparency = 1
        LoadTitle.Text = L("loading_title")
        LoadTitle.TextColor3 = Theme.TextPrimary
        LoadTitle.Font = Enum.Font.GothamBold
        LoadTitle.TextSize = 18
        LoadTitle.ZIndex = 82
        LoadTitle.Parent = LoadingFrame

        local LoadSub = Instance.new("TextLabel")
        LoadSub.Size = UDim2.new(1, -32, 0, 20)
        LoadSub.Position = UDim2.new(0, 16, 0, 54)
        LoadSub.BackgroundTransparency = 1
        LoadSub.Text = L("loading_init")
        LoadSub.TextColor3 = Theme.TextSecondary
        LoadSub.Font = Enum.Font.Gotham
        LoadSub.TextSize = 12
        LoadSub.ZIndex = 82
        LoadSub.Parent = LoadingFrame

        local LoadPercent = Instance.new("TextLabel")
        LoadPercent.Size = UDim2.new(1, -32, 0, 26)
        LoadPercent.Position = UDim2.new(0, 16, 0, 88)
        LoadPercent.BackgroundTransparency = 1
        LoadPercent.Text = "0%"
        LoadPercent.TextColor3 = Theme.AccentSoft
        LoadPercent.Font = Enum.Font.GothamBold
        LoadPercent.TextSize = 20
        LoadPercent.ZIndex = 82
        LoadPercent.Parent = LoadingFrame

        local LoadTrack = Instance.new("Frame")
        LoadTrack.Size = UDim2.new(1, -48, 0, 10)
        LoadTrack.Position = UDim2.new(0, 24, 0, 126)
        LoadTrack.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        LoadTrack.BackgroundTransparency = 0.82
        LoadTrack.BorderSizePixel = 0
        LoadTrack.ZIndex = 82
        LoadTrack.Parent = LoadingFrame
        Instance.new("UICorner", LoadTrack).CornerRadius = UDim.new(1, 0)

        local LoadFill = Instance.new("Frame")
        LoadFill.Size = UDim2.new(0, 0, 1, 0)
        LoadFill.BackgroundColor3 = Theme.Accent
        LoadFill.BorderSizePixel = 0
        LoadFill.ZIndex = 83
        LoadFill.Parent = LoadTrack
        Instance.new("UICorner", LoadFill).CornerRadius = UDim.new(1, 0)

        local LoadGrad = Instance.new("UIGradient", LoadFill)
        LoadGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Theme.Accent),
            ColorSequenceKeypoint.new(1, Theme.AccentSoft)
        })

        local PostLoadPopup = Instance.new("Frame")
        PostLoadPopup.Name = "PostLoadInfoPopup"
        PostLoadPopup.Size = UDim2.new(0, 350, 0, 200)
        PostLoadPopup.Position = UDim2.new(0.5, -175, 0.5, -100)
        PostLoadPopup.BackgroundColor3 = Color3.fromRGB(26, 20, 26)
        PostLoadPopup.BackgroundTransparency = 0.1
        PostLoadPopup.BorderSizePixel = 0
        PostLoadPopup.ClipsDescendants = true
        PostLoadPopup.Visible = false
        PostLoadPopup.ZIndex = 90
        PostLoadPopup.Parent = ScreenGui
        Instance.new("UICorner", PostLoadPopup).CornerRadius = UDim.new(0, 20)

        local PostStroke = Instance.new("UIStroke", PostLoadPopup)
        PostStroke.Color = Theme.Stroke
        PostStroke.Thickness = 1.6
        PostStroke.Transparency = 0.25

        local PostHeader = Instance.new("TextLabel")
        PostHeader.Size = UDim2.new(1, -28, 0, 26)
        PostHeader.Position = UDim2.new(0, 14, 0, 16)
        PostHeader.BackgroundTransparency = 1
        PostHeader.Text = L("post_header")
        PostHeader.TextColor3 = Theme.AccentSoft
        PostHeader.Font = Enum.Font.GothamBold
        PostHeader.TextSize = 16
        PostHeader.ZIndex = 91
        PostHeader.Parent = PostLoadPopup

        local PostDivider = Instance.new("TextLabel")
        PostDivider.Size = UDim2.new(1, -28, 0, 18)
        PostDivider.Position = UDim2.new(0, 14, 0, 40)
        PostDivider.BackgroundTransparency = 1
        PostDivider.Text = "-"
        PostDivider.TextColor3 = Theme.TextSecondary
        PostDivider.Font = Enum.Font.GothamBold
        PostDivider.TextSize = 14
        PostDivider.ZIndex = 91
        PostDivider.Parent = PostLoadPopup

        local PostAdmin = Instance.new("TextLabel")
        PostAdmin.Size = UDim2.new(1, -28, 0, 24)
        PostAdmin.Position = UDim2.new(0, 14, 0, 60)
        PostAdmin.BackgroundTransparency = 1
        PostAdmin.Text = L("post_admin")
        PostAdmin.TextColor3 = Theme.TextPrimary
        PostAdmin.Font = Enum.Font.GothamSemibold
        PostAdmin.TextSize = 14
        PostAdmin.ZIndex = 91
        PostAdmin.Parent = PostLoadPopup

        local PostTikTok = Instance.new("TextLabel")
        PostTikTok.Size = UDim2.new(1, -28, 0, 24)
        PostTikTok.Position = UDim2.new(0, 14, 0, 86)
        PostTikTok.BackgroundTransparency = 1
        PostTikTok.Text = L("post_tiktok")
        PostTikTok.TextColor3 = Theme.AccentSoft
        PostTikTok.Font = Enum.Font.GothamMedium
        PostTikTok.TextSize = 13
        PostTikTok.ZIndex = 91
        PostTikTok.Parent = PostLoadPopup

        local UnderstoodBtn = Instance.new("TextButton")
        UnderstoodBtn.Name = "UnderstoodButton"
        UnderstoodBtn.Size = UDim2.new(0, 150, 0, 38)
        UnderstoodBtn.Position = UDim2.new(0.5, -75, 1, -54)
        UnderstoodBtn.BackgroundColor3 = Theme.Accent
        UnderstoodBtn.BackgroundTransparency = 0.14
        UnderstoodBtn.Text = L("understood")
        UnderstoodBtn.TextColor3 = Theme.TextPrimary
        UnderstoodBtn.Font = Enum.Font.GothamBold
        UnderstoodBtn.TextSize = 13
        UnderstoodBtn.ZIndex = 92
        UnderstoodBtn.Parent = PostLoadPopup
        Instance.new("UICorner", UnderstoodBtn).CornerRadius = UDim.new(1, 0)

        RegisterLang(function()
            LoadTitle.Text = L("loading_title")
            PostHeader.Text = L("post_header")
            PostAdmin.Text = L("post_admin")
            PostTikTok.Text = L("post_tiktok")
            UnderstoodBtn.Text = L("understood")
        end)

        local TOGGLE_DEFAULT_POS = UDim2.new(0, 22, 0.5, -28)
        local ToggleImgBtn = Instance.new("ImageButton")
        ToggleImgBtn.Name = "ToggleScriptImageButton"
        ToggleImgBtn.Size = UDim2.new(0, 56, 0, 56)
        ToggleImgBtn.Position = TOGGLE_DEFAULT_POS
        ToggleImgBtn.BackgroundColor3 = Theme.GlassBg
        ToggleImgBtn.BackgroundTransparency = 0.14
        ToggleImgBtn.Image = ""
        ToggleImgBtn.ScaleType = Enum.ScaleType.Crop
        ToggleImgBtn.Visible = false
        ToggleImgBtn.ZIndex = 41
        ToggleImgBtn.Parent = ScreenGui
        Instance.new("UICorner", ToggleImgBtn).CornerRadius = UDim.new(1, 0)

        local ToggleImgStroke = Instance.new("UIStroke", ToggleImgBtn)
        ToggleImgStroke.Color = Theme.Stroke
        ToggleImgStroke.Thickness = 2
        ToggleImgStroke.Transparency = 0.15

        local ToggleOuterFrame = Instance.new("ImageLabel")
        ToggleOuterFrame.Name = "ToggleButtonOuterFrame"
        ToggleOuterFrame.AnchorPoint = Vector2.new(0.5, 0.5)
        ToggleOuterFrame.Size = UDim2.new(0, 74, 0, 74)
        ToggleOuterFrame.Position = UDim2.new(0, ToggleImgBtn.Position.X.Offset + 28, ToggleImgBtn.Position.Y.Scale, ToggleImgBtn.Position.Y.Offset + 28)
        ToggleOuterFrame.BackgroundColor3 = Color3.fromRGB(28, 20, 34)
        ToggleOuterFrame.BackgroundTransparency = 0.25
        ToggleOuterFrame.Image = ""
        ToggleOuterFrame.ImageTransparency = 0.12
        ToggleOuterFrame.ScaleType = Enum.ScaleType.Crop
        ToggleOuterFrame.Visible = false
        ToggleOuterFrame.ZIndex = 40
        ToggleOuterFrame.Parent = ScreenGui
        Instance.new("UICorner", ToggleOuterFrame).CornerRadius = UDim.new(1, 0)

        local ToggleOuterStroke = Instance.new("UIStroke", ToggleOuterFrame)
        ToggleOuterStroke.Color = Theme.AccentSoft
        ToggleOuterStroke.Thickness = 1.8
        ToggleOuterStroke.Transparency = 0.2

        local function syncToggleFramePosition()
            if not ToggleOuterFrame or not ToggleOuterFrame.Parent or not ToggleImgBtn then return end
            ToggleOuterFrame.Visible = ToggleImgBtn.Visible
            ToggleOuterFrame.Position = UDim2.new(
                ToggleImgBtn.Position.X.Scale,
                ToggleImgBtn.Position.X.Offset + (ToggleImgBtn.Size.X.Offset * 0.5),
                ToggleImgBtn.Position.Y.Scale,
                ToggleImgBtn.Position.Y.Offset + (ToggleImgBtn.Size.Y.Offset * 0.5)
            )
        end

        ToggleImgBtn:GetPropertyChangedSignal("Position"):Connect(syncToggleFramePosition)
        ToggleImgBtn:GetPropertyChangedSignal("Visible"):Connect(syncToggleFramePosition)

        local MainOuterFrame = Instance.new("Frame")
        MainOuterFrame.Name = "MainMenuOuterFrame"
        MainOuterFrame.AnchorPoint = Vector2.new(0.5, 0.5)
        MainOuterFrame.Size = UDim2.new(0, 610, 0, 404)
        MainOuterFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
        MainOuterFrame.BackgroundColor3 = Color3.fromRGB(26, 18, 30)
        MainOuterFrame.BackgroundTransparency = 0.32
        MainOuterFrame.BorderSizePixel = 0
        MainOuterFrame.Visible = false
        MainOuterFrame.ZIndex = 3
        MainOuterFrame.Parent = ScreenGui
        Instance.new("UICorner", MainOuterFrame).CornerRadius = UDim.new(0, 24)

        local MainOuterStroke = Instance.new("UIStroke", MainOuterFrame)
        MainOuterStroke.Color = Theme.AccentSoft
        MainOuterStroke.Thickness = 2
        MainOuterStroke.Transparency = 0.22

        local MainOuterGradient = Instance.new("UIGradient", MainOuterFrame)
        MainOuterGradient.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 210, 120)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(170, 130, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 165, 65))
        })
        MainOuterGradient.Rotation = 45

        local MainFrame = Instance.new("Frame")
        MainFrame.Name = "MainFrame"
        MainFrame.Size = UDim2.new(0, 594, 0, 388)
        MainFrame.Position = UDim2.new(0.5, -297, 0.5, -194)
        MainFrame.BackgroundColor3 = Theme.GlassBg
        MainFrame.BackgroundTransparency = Theme.GlassTransparency
        MainFrame.BorderSizePixel = 0
        MainFrame.ClipsDescendants = true
        MainFrame.Visible = false
        MainFrame.ZIndex = 4
        MainFrame.Parent = ScreenGui
        Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 20)

        local function syncMainOuterFrame()
            if not MainOuterFrame or not MainOuterFrame.Parent or not MainFrame then return end
            MainOuterFrame.Visible = MainFrame.Visible
            MainOuterFrame.Size = UDim2.new(
                MainFrame.Size.X.Scale,
                MainFrame.Size.X.Offset + 16,
                MainFrame.Size.Y.Scale,
                MainFrame.Size.Y.Offset + 16
            )
            MainOuterFrame.Position = UDim2.new(
                MainFrame.Position.X.Scale,
                MainFrame.Position.X.Offset + (MainFrame.Size.X.Offset * 0.5),
                MainFrame.Position.Y.Scale,
                MainFrame.Position.Y.Offset + (MainFrame.Size.Y.Offset * 0.5)
            )
            MainOuterFrame.BackgroundTransparency = math.clamp(MainFrame.BackgroundTransparency + 0.08, 0.15, 0.98)
        end

        MainFrame:GetPropertyChangedSignal("Position"):Connect(syncMainOuterFrame)
        MainFrame:GetPropertyChangedSignal("Size"):Connect(syncMainOuterFrame)
        MainFrame:GetPropertyChangedSignal("Visible"):Connect(syncMainOuterFrame)
        MainFrame:GetPropertyChangedSignal("BackgroundTransparency"):Connect(syncMainOuterFrame)

        local MainStroke = Instance.new("UIStroke", MainFrame)
        MainStroke.Color = Theme.Stroke
        MainStroke.Thickness = 1.6
        MainStroke.Transparency = 0.3

        local MainBgImage = Instance.new("ImageLabel")
        MainBgImage.Name = "BackgroundImage"
        MainBgImage.Size = UDim2.new(1, 0, 1, 0)
        MainBgImage.Position = UDim2.new(0, 0, 0, 0)
        MainBgImage.BackgroundTransparency = 1
        MainBgImage.Image = ""
        MainBgImage.ImageTransparency = 1
        MainBgImage.ScaleType = Enum.ScaleType.Crop
        MainBgImage.ZIndex = 1
        MainBgImage.Parent = MainFrame
        Instance.new("UICorner", MainBgImage).CornerRadius = UDim.new(0, 20)

        local BgTintOverlay = Instance.new("Frame")
        BgTintOverlay.Name = "BgTintOverlay"
        BgTintOverlay.Size = UDim2.new(1, 0, 1, 0)
        BgTintOverlay.BackgroundColor3 = Color3.fromRGB(16, 12, 18)
        BgTintOverlay.BackgroundTransparency = 1
        BgTintOverlay.BorderSizePixel = 0
        BgTintOverlay.ZIndex = 2
        BgTintOverlay.Parent = MainFrame
        Instance.new("UICorner", BgTintOverlay).CornerRadius = UDim.new(0, 20)

        task.spawn(function()
            pcall(function()
                local toggleAssetId = resolveCustomImageAsset(TOGGLE_IMAGE_URL, TOGGLE_FILE_NAME)
                if toggleAssetId ~= "" and ToggleImgBtn and ToggleImgBtn.Parent then
                    ToggleImgBtn.Image = toggleAssetId
                end

                local toggleFrameAssetId = resolveCustomImageAsset(TOGGLE_FRAME_URL, TOGGLE_FRAME_FILE_NAME)
                if toggleFrameAssetId ~= "" and ToggleOuterFrame and ToggleOuterFrame.Parent then
                    ToggleOuterFrame.Image = toggleFrameAssetId
                end

                local bgAssetId = resolveCustomImageAsset(BG_IMAGE_URL, BG_FILE_NAME)
                if bgAssetId ~= "" then
                    if LoadBgImg and LoadBgImg.Parent then LoadBgImg.Image = bgAssetId end
                    if MainBgImage and MainBgImage.Parent then
                        MainBgImage.Image = bgAssetId
                        MainBgImage.ImageTransparency = 0.22
                    end
                    if BgTintOverlay and BgTintOverlay.Parent then
                        BgTintOverlay.BackgroundTransparency = 0.44
                    end
                end
            end)
        end)

        local MainGradient = Instance.new("UIGradient", MainFrame)
        MainGradient.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 228, 190)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(220, 188, 205)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 198, 128))
        })
        MainGradient.Rotation = 35

        task.spawn(function()
            local rot = 35
            while ScreenGui and ScreenGui.Parent do
                rot = (rot + 0.35) % 360
                MainGradient.Rotation = rot
                if MainOuterGradient and MainOuterGradient.Parent then
                    MainOuterGradient.Rotation = (360 - rot) % 360
                end
                task.wait(0.05)
            end
        end)

        local TopBar = Instance.new("Frame")
        TopBar.Size = UDim2.new(1, 0, 0, 46)
        TopBar.BackgroundColor3 = Color3.fromRGB(26, 20, 26)
        TopBar.BackgroundTransparency = 0.45
        TopBar.BorderSizePixel = 0
        TopBar.ZIndex = 5
        TopBar.Parent = MainFrame
        Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 20)

        local TopLine = Instance.new("Frame")
        TopLine.Size = UDim2.new(1, -28, 0, 1)
        TopLine.Position = UDim2.new(0, 14, 1, -1)
        TopLine.BackgroundColor3 = Theme.Stroke
        TopLine.BackgroundTransparency = 0.72
        TopLine.BorderSizePixel = 0
        TopLine.ZIndex = 6
        TopLine.Parent = TopBar

        local TitleLabel = Instance.new("TextLabel")
        TitleLabel.Size = UDim2.new(0, 182, 1, 0)
        TitleLabel.Position = UDim2.new(0, 14, 0, 0)
        TitleLabel.BackgroundTransparency = 1
        TitleLabel.Text = L("top_title_base")
        TitleLabel.TextColor3 = Theme.TextPrimary
        TitleLabel.Font = Enum.Font.GothamBold
        TitleLabel.TextSize = 12
        TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
        TitleLabel.TextTruncate = Enum.TextTruncate.AtEnd
        TitleLabel.ZIndex = 6
        TitleLabel.Parent = TopBar

        local VersionBadge = Instance.new("TextLabel")
        VersionBadge.Name = "VersionV4Badge"
        VersionBadge.Size = UDim2.new(0, 28, 0, 20)
        VersionBadge.Position = UDim2.new(0, 198, 0.5, -10)
        VersionBadge.BackgroundColor3 = Theme.Accent
        VersionBadge.BackgroundTransparency = 0.2
        VersionBadge.Text = L("top_version_tag")
        VersionBadge.TextColor3 = Theme.AccentSoft
        VersionBadge.Font = Enum.Font.GothamBold
        VersionBadge.TextSize = 10
        VersionBadge.ZIndex = 7
        VersionBadge.Parent = TopBar
        Instance.new("UICorner", VersionBadge).CornerRadius = UDim.new(1, 0)

        local verStroke = Instance.new("UIStroke", VersionBadge)
        verStroke.Color = Theme.AccentSoft
        verStroke.Thickness = 1
        verStroke.Transparency = 0.3

        local LangToggleBtn = Instance.new("TextButton")
        LangToggleBtn.Name = "LanguageSwitchButton"
        LangToggleBtn.Size = UDim2.new(0, 92, 0, 24)
        LangToggleBtn.Position = UDim2.new(0, 232, 0.5, -12)
        LangToggleBtn.BackgroundColor3 = Theme.Accent
        LangToggleBtn.BackgroundTransparency = 0.25
        LangToggleBtn.Text = "🇻🇳 Tiếng Việt"
        LangToggleBtn.TextColor3 = Theme.AccentSoft
        LangToggleBtn.Font = Enum.Font.GothamBold
        LangToggleBtn.TextSize = 10
        LangToggleBtn.ZIndex = 7
        LangToggleBtn.Parent = TopBar
        Instance.new("UICorner", LangToggleBtn).CornerRadius = UDim.new(1, 0)

        local langStroke = Instance.new("UIStroke", LangToggleBtn)
        langStroke.Color = Theme.AccentSoft
        langStroke.Transparency = 0.35

        local CountdownBadge = Instance.new("TextLabel")
        CountdownBadge.Size = UDim2.new(0, 110, 0, 22)
        CountdownBadge.Position = UDim2.new(0, 330, 0.5, -11)
        CountdownBadge.BackgroundColor3 = Color3.fromRGB(45, 32, 45)
        CountdownBadge.BackgroundTransparency = 0.45
        CountdownBadge.Text = L("key_countdown", "00:00:00")
        CountdownBadge.TextColor3 = Theme.AccentSoft
        CountdownBadge.Font = Enum.Font.GothamBold
        CountdownBadge.TextSize = 11
        CountdownBadge.ZIndex = 6
        CountdownBadge.Parent = TopBar
        Instance.new("UICorner", CountdownBadge).CornerRadius = UDim.new(1, 0)

        local badgeStroke = Instance.new("UIStroke", CountdownBadge)
        badgeStroke.Color = Theme.Stroke
        badgeStroke.Transparency = 0.65

        task.spawn(function()
            while ScreenGui and ScreenGui.Parent do
                local rec = sharedActiveRecord or activeKeyRecord
                local expAt = rec and rec.expiresAt or 0
                local left = math.max(0, expAt - os.time())
                CountdownBadge.Text = L("key_countdown", formatCompactCountdown(left))
                task.wait(1)
            end
        end)

        local HideBtn = Instance.new("TextButton")
        HideBtn.Size = UDim2.new(0, 30, 0, 30)
        HideBtn.Position = UDim2.new(1, -40, 0.5, -15)
        HideBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        HideBtn.BackgroundTransparency = 0.9
        HideBtn.Text = "✕"
        HideBtn.TextColor3 = Theme.TextSecondary
        HideBtn.Font = Enum.Font.GothamBold
        HideBtn.TextSize = 13
        HideBtn.ZIndex = 6
        HideBtn.Parent = TopBar
        Instance.new("UICorner", HideBtn).CornerRadius = UDim.new(1, 0)

        local Sidebar = Instance.new("Frame")
        Sidebar.Size = UDim2.new(0, 168, 1, -58)
        Sidebar.Position = UDim2.new(0, 12, 0, 52)
        Sidebar.BackgroundColor3 = Color3.fromRGB(22, 17, 22)
        Sidebar.BackgroundTransparency = 0.52
        Sidebar.ZIndex = 5
        Sidebar.Parent = MainFrame
        Instance.new("UICorner", Sidebar).CornerRadius = UDim.new(0, 14)

        local sideStroke = Instance.new("UIStroke", Sidebar)
        sideStroke.Color = Color3.fromRGB(255, 255, 255)
        sideStroke.Transparency = 0.88

        local SearchBox = Instance.new("Frame")
        SearchBox.Size = UDim2.new(1, -12, 0, 32)
        SearchBox.Position = UDim2.new(0, 6, 0, 6)
        SearchBox.BackgroundColor3 = Color3.fromRGB(18, 14, 18)
        SearchBox.BackgroundTransparency = 0.4
        SearchBox.ZIndex = 6
        SearchBox.Parent = Sidebar
        Instance.new("UICorner", SearchBox).CornerRadius = UDim.new(1, 0)

        local searchStroke = Instance.new("UIStroke", SearchBox)
        searchStroke.Color = Theme.Stroke
        searchStroke.Transparency = 0.68

        local SearchInput = Instance.new("TextBox")
        SearchInput.Size = UDim2.new(1, -18, 1, 0)
        SearchInput.Position = UDim2.new(0, 11, 0, 0)
        SearchInput.BackgroundTransparency = 1
        SearchInput.PlaceholderText = L("search_ph")
        SearchInput.PlaceholderColor3 = Theme.TextSecondary
        SearchInput.Text = ""
        SearchInput.TextColor3 = Theme.TextPrimary
        SearchInput.Font = Enum.Font.Gotham
        SearchInput.TextSize = 12
        SearchInput.TextXAlignment = Enum.TextXAlignment.Left
        SearchInput.ZIndex = 7
        SearchInput.Parent = SearchBox

        local TabList = Instance.new("ScrollingFrame")
        TabList.Size = UDim2.new(1, -10, 1, -46)
        TabList.Position = UDim2.new(0, 5, 0, 42)
        TabList.BackgroundTransparency = 1
        TabList.ScrollBarThickness = 3
        TabList.ScrollBarImageColor3 = Theme.Accent
        TabList.CanvasSize = UDim2.new(0, 0, 0, 0)
        TabList.AutomaticCanvasSize = Enum.AutomaticSize.Y
        TabList.ScrollingEnabled = true
        TabList.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
        TabList.ZIndex = 6
        TabList.Parent = Sidebar

        local TabLayout = Instance.new("UIListLayout", TabList)
        TabLayout.Padding = UDim.new(0, 5)
        TabLayout.SortOrder = Enum.SortOrder.LayoutOrder

        local RightArea = Instance.new("Frame")
        RightArea.Size = UDim2.new(1, -198, 1, -56)
        RightArea.Position = UDim2.new(0, 188, 0, 50)
        RightArea.BackgroundTransparency = 1
        RightArea.ZIndex = 5
        RightArea.Parent = MainFrame

        local SectionTitle = Instance.new("TextLabel")
        SectionTitle.Size = UDim2.new(1, 0, 0, 28)
        SectionTitle.BackgroundTransparency = 1
        SectionTitle.Text = L("tab_autofarm")
        SectionTitle.TextColor3 = Theme.TextPrimary
        SectionTitle.Font = Enum.Font.GothamBold
        SectionTitle.TextSize = 19
        SectionTitle.TextXAlignment = Enum.TextXAlignment.Left
        SectionTitle.ZIndex = 6
        SectionTitle.Parent = RightArea

        local DialogOverlay = Instance.new("Frame")
        DialogOverlay.Size = UDim2.new(1, 0, 1, 0)
        DialogOverlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        DialogOverlay.BackgroundTransparency = 0.55
        DialogOverlay.Visible = false
        DialogOverlay.ZIndex = 30
        DialogOverlay.Parent = MainFrame

        local DialogBox = Instance.new("Frame")
        DialogBox.Size = UDim2.new(0, 300, 0, 145)
        DialogBox.Position = UDim2.new(0.5, -150, 0.5, -72)
        DialogBox.BackgroundColor3 = Color3.fromRGB(36, 26, 30)
        DialogBox.BackgroundTransparency = 0.12
        DialogBox.ZIndex = 31
        DialogBox.Parent = DialogOverlay
        Instance.new("UICorner", DialogBox).CornerRadius = UDim.new(0, 16)
        local dStroke = Instance.new("UIStroke", DialogBox)
        dStroke.Color = Theme.Stroke
        dStroke.Transparency = 0.35

        local DTitle = Instance.new("TextLabel")
        DTitle.Size = UDim2.new(1, -24, 0, 28)
        DTitle.Position = UDim2.new(0, 14, 0, 12)
        DTitle.BackgroundTransparency = 1
        DTitle.Text = L("confirm_title")
        DTitle.TextColor3 = Theme.TextPrimary
        DTitle.Font = Enum.Font.GothamBold
        DTitle.TextSize = 15
        DTitle.TextXAlignment = Enum.TextXAlignment.Left
        DTitle.ZIndex = 32
        DTitle.Parent = DialogBox

        local DDesc = Instance.new("TextLabel")
        DDesc.Size = UDim2.new(1, -24, 0, 32)
        DDesc.Position = UDim2.new(0, 14, 0, 40)
        DDesc.BackgroundTransparency = 1
        DDesc.Text = L("confirm_desc")
        DDesc.TextColor3 = Theme.TextSecondary
        DDesc.Font = Enum.Font.Gotham
        DDesc.TextSize = 12
        DDesc.TextXAlignment = Enum.TextXAlignment.Left
        DDesc.ZIndex = 32
        DDesc.Parent = DialogBox

        local BtnYes = Instance.new("TextButton")
        BtnYes.Size = UDim2.new(0.44, 0, 0, 34)
        BtnYes.Position = UDim2.new(0.05, 0, 1, -46)
        BtnYes.BackgroundColor3 = Theme.Accent
        BtnYes.BackgroundTransparency = 0.25
        BtnYes.Text = L("confirm_yes")
        BtnYes.TextColor3 = Theme.TextPrimary
        BtnYes.Font = Enum.Font.GothamSemibold
        BtnYes.TextSize = 12
        BtnYes.ZIndex = 32
        BtnYes.Parent = DialogBox
        Instance.new("UICorner", BtnYes).CornerRadius = UDim.new(1, 0)

        local BtnNo = Instance.new("TextButton")
        BtnNo.Size = UDim2.new(0.44, 0, 0, 34)
        BtnNo.Position = UDim2.new(0.51, 0, 1, -46)
        BtnNo.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        BtnNo.BackgroundTransparency = 0.86
        BtnNo.Text = L("confirm_no")
        BtnNo.TextColor3 = Theme.TextPrimary
        BtnNo.Font = Enum.Font.GothamSemibold
        BtnNo.TextSize = 12
        BtnNo.ZIndex = 32
        BtnNo.Parent = DialogBox
        Instance.new("UICorner", BtnNo).CornerRadius = UDim.new(1, 0)

        RegisterLang(function()
            TitleLabel.Text = L("top_title_base")
            VersionBadge.Text = L("top_version_tag")
            SearchInput.PlaceholderText = L("search_ph")
            DTitle.Text = L("confirm_title")
            DDesc.Text = L("confirm_desc")
            BtnYes.Text = L("confirm_yes")
            BtnNo.Text = L("confirm_no")
            LangToggleBtn.Text = (V3_Lang == "vi") and "🇻🇳 Tiếng Việt" or "🇺🇸 English"
        end)

        local pendingDialogFn = nil
        BtnYes.MouseButton1Click:Connect(function()
            DialogOverlay.Visible = false
            if pendingDialogFn then pendingDialogFn() end
        end)
        BtnNo.MouseButton1Click:Connect(function()
            DialogOverlay.Visible = false
        end)

        local function AskConfirm(title, desc, fn)
            DTitle.Text = title
            DDesc.Text = desc
            pendingDialogFn = fn
            DialogOverlay.Visible = true
        end

        local menuOpen = false
        local function SetMenuState(state)
            menuOpen = state
            if menuOpen then
                MainFrame.Visible = true
                MainFrame.Size = UDim2.new(0, 460, 0, 260)
                MainFrame.BackgroundTransparency = 0.7
                V3_TweenService:Create(MainFrame, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                    Size = UDim2.new(0, 594, 0, 388),
                    BackgroundTransparency = Theme.GlassTransparency
                }):Play()
                V3_TweenService:Create(ToggleImgBtn, TweenInfo.new(0.22, Enum.EasingStyle.Quad), {
                    Rotation = 12,
                    BackgroundColor3 = Color3.fromRGB(60, 38, 22)
                }):Play()
            else
                local shrink = V3_TweenService:Create(MainFrame, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                    Size = UDim2.new(0, 440, 0, 220),
                    BackgroundTransparency = 1
                })
                shrink:Play()
                shrink.Completed:Connect(function()
                    if not menuOpen and MainFrame.Parent then MainFrame.Visible = false end
                end)
                V3_TweenService:Create(ToggleImgBtn, TweenInfo.new(0.22, Enum.EasingStyle.Quad), {
                    Rotation = 0,
                    BackgroundColor3 = Theme.GlassBg
                }):Play()
            end
        end

        ToggleImgBtn.MouseButton1Click:Connect(function()
            SetMenuState(not menuOpen)
        end)
        HideBtn.MouseButton1Click:Connect(function()
            SetMenuState(false)
        end)

        local function MakeDraggable(handle, target)
            local dragging, dragInput, dragStart, startPos
            handle.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    dragging = true
                    dragStart = input.Position
                    startPos = target.Position
                    input.Changed:Connect(function()
                        if input.UserInputState == Enum.UserInputState.End then dragging = false end
                    end)
                end
            end)
            handle.InputChanged:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                    dragInput = input
                end
            end)
            V3_UserInputService.InputChanged:Connect(function(input)
                if input == dragInput and dragging then
                    local delta = input.Position - dragStart
                    target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
                end
            end)
        end

        MakeDraggable(TopBar, MainFrame)
        MakeDraggable(ToggleImgBtn, ToggleImgBtn)

        local Tabs = {}
        local SearchItems = {}
        local activeTabIndex = 1
        local antiAfkEnabled = true

        local function CreateCard(parent, h, orderIdx)
            local Card = Instance.new("Frame")
            Card.Size = UDim2.new(1, -8, 0, h or 42)
            Card.BackgroundColor3 = Theme.CardBg
            Card.BackgroundTransparency = Theme.CardTransparency
            Card.LayoutOrder = orderIdx or 0
            Card.ZIndex = 7
            Card.Parent = parent
            Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 12)
            local st = Instance.new("UIStroke", Card)
            st.Color = Color3.fromRGB(255, 255, 255)
            st.Transparency = 0.84
            return Card
        end

        local function CreateTab(nameKey, icon, badgeTag)
            local tabIdx = #Tabs + 1
            local isInitial = (tabIdx == 1)
            local childOrderCounter = 10
            local suffixIcon = badgeTag or ""

            local Btn = Instance.new("TextButton")
            Btn.Size = UDim2.new(1, 0, 0, 32)
            Btn.LayoutOrder = tabIdx
            Btn.BackgroundColor3 = Color3.fromRGB(34, 24, 34)
            Btn.BackgroundTransparency = isInitial and 0.28 or 0.78
            Btn.Text = "  " .. icon .. "  " .. L(nameKey) .. suffixIcon
            Btn.TextColor3 = isInitial and Theme.AccentSoft or Theme.TextSecondary
            Btn.Font = isInitial and Enum.Font.GothamBold or Enum.Font.Gotham
            Btn.TextSize = 12
            Btn.TextXAlignment = Enum.TextXAlignment.Left
            Btn.ClipsDescendants = true
            Btn.ZIndex = 7
            Btn.Parent = TabList
            Instance.new("UICorner", Btn).CornerRadius = UDim.new(1, 0)

            local Page = Instance.new("ScrollingFrame")
            Page.Size = UDim2.new(1, 0, 1, -34)
            Page.Position = UDim2.new(0, 0, 0, 34)
            Page.BackgroundTransparency = 1
            Page.ScrollBarThickness = 4
            Page.ScrollBarImageColor3 = Theme.Accent
            Page.Visible = isInitial
            Page.CanvasSize = UDim2.new(0, 0, 0, 0)
            Page.AutomaticCanvasSize = Enum.AutomaticSize.Y
            Page.ScrollingEnabled = true
            Page.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
            Page.ZIndex = 6
            Page.Parent = RightArea

            local pagePad = Instance.new("UIPadding", Page)
            pagePad.PaddingBottom = UDim.new(0, 14)
            pagePad.PaddingTop = UDim.new(0, 2)

            local lay = Instance.new("UIListLayout", Page)
            lay.Padding = UDim.new(0, 7)
            lay.SortOrder = Enum.SortOrder.LayoutOrder

            local function nextOrder()
                childOrderCounter += 1
                return childOrderCounter
            end

            table.insert(Tabs, {Btn = Btn, Page = Page, NameKey = nameKey, Icon = icon})

            Btn.MouseButton1Click:Connect(function()
                activeTabIndex = tabIdx
                for idx, t in ipairs(Tabs) do
                    local sel = (idx == activeTabIndex)
                    t.Page.Visible = sel
                    t.Page.CanvasPosition = Vector2.new(0, 0)
                    t.Btn.BackgroundTransparency = sel and 0.28 or 0.78
                    t.Btn.TextColor3 = sel and Theme.AccentSoft or Theme.TextSecondary
                    t.Btn.Font = sel and Enum.Font.GothamBold or Enum.Font.Gotham
                end
                SectionTitle.Text = L(nameKey)
            end)

            RegisterLang(function()
                local sel = (activeTabIndex == tabIdx)
                Btn.Text = "  " .. icon .. "  " .. L(nameKey) .. suffixIcon
                if sel then SectionTitle.Text = L(nameKey) end
            end)

            local API = {}

            function API:PlayerProfileBanner()
                local Card = CreateCard(Page, 66, nextOrder())
                Card.BackgroundColor3 = Color3.fromRGB(30, 22, 30)
                Card.BackgroundTransparency = 0.22

                local stroke = Card:FindFirstChildOfClass("UIStroke")
                if stroke then
                    stroke.Color = Theme.Stroke
                    stroke.Transparency = 0.42
                end

                local AvatarImg = Instance.new("ImageLabel")
                AvatarImg.Size = UDim2.new(0, 48, 0, 48)
                AvatarImg.Position = UDim2.new(0, 10, 0.5, -24)
                AvatarImg.BackgroundColor3 = Color3.fromRGB(20, 16, 20)
                AvatarImg.BackgroundTransparency = 0.2
                AvatarImg.Image = "rbxasset://textures/ui/GuiImagePlaceholder.png"
                AvatarImg.ZIndex = 8
                AvatarImg.Parent = Card
                Instance.new("UICorner", AvatarImg).CornerRadius = UDim.new(1, 0)

                local avStroke = Instance.new("UIStroke", AvatarImg)
                avStroke.Color = Theme.AccentSoft
                avStroke.Thickness = 1.5
                avStroke.Transparency = 0.2

                task.spawn(function()
                    if not V3_LocalPlayer then return end
                    local ok, thumb = pcall(function()
                        return V3_Players:GetUserThumbnailAsync(
                            V3_LocalPlayer.UserId,
                            Enum.ThumbnailType.HeadShot,
                            Enum.ThumbnailSize.Size150x150
                        )
                    end)
                    if ok and thumb and AvatarImg.Parent then
                        AvatarImg.Image = thumb
                    end
                end)

                local NameLbl = Instance.new("TextLabel")
                NameLbl.Size = UDim2.new(1, -175, 0, 22)
                NameLbl.Position = UDim2.new(0, 68, 0, 10)
                NameLbl.BackgroundTransparency = 1
                NameLbl.Text = V3_LocalPlayer and (V3_LocalPlayer.DisplayName .. " (@" .. V3_LocalPlayer.Name .. ")") or "Player"
                NameLbl.TextColor3 = Theme.TextPrimary
                NameLbl.Font = Enum.Font.GothamBold
                NameLbl.TextSize = 12
                NameLbl.TextXAlignment = Enum.TextXAlignment.Left
                NameLbl.TextTruncate = Enum.TextTruncate.AtEnd
                NameLbl.ZIndex = 8
                NameLbl.Parent = Card

                local SubInfoLbl = Instance.new("TextLabel")
                SubInfoLbl.Size = UDim2.new(1, -175, 0, 20)
                SubInfoLbl.Position = UDim2.new(0, 68, 0, 34)
                SubInfoLbl.BackgroundTransparency = 1
                SubInfoLbl.Text = L("profile_sub", getModeLocalizedLabel("Level"), "1")
                SubInfoLbl.TextColor3 = Theme.TextSecondary
                SubInfoLbl.Font = Enum.Font.Gotham
                SubInfoLbl.TextSize = 11
                SubInfoLbl.TextXAlignment = Enum.TextXAlignment.Left
                SubInfoLbl.TextTruncate = Enum.TextTruncate.AtEnd
                SubInfoLbl.ZIndex = 8
                SubInfoLbl.Parent = Card

                local FpsPill = Instance.new("Frame")
                FpsPill.Size = UDim2.new(0, 96, 0, 28)
                FpsPill.Position = UDim2.new(1, -104, 0.5, -14)
                FpsPill.BackgroundColor3 = Color3.fromRGB(22, 34, 26)
                FpsPill.BackgroundTransparency = 0.25
                FpsPill.ZIndex = 8
                FpsPill.Parent = Card
                Instance.new("UICorner", FpsPill).CornerRadius = UDim.new(1, 0)

                local fpsStroke = Instance.new("UIStroke", FpsPill)
                fpsStroke.Color = Theme.Success
                fpsStroke.Transparency = 0.35

                local FpsLbl = Instance.new("TextLabel")
                FpsLbl.Size = UDim2.new(1, 0, 1, 0)
                FpsLbl.BackgroundTransparency = 1
                FpsLbl.Text = L("fps_pill", "60")
                FpsLbl.TextColor3 = Theme.Success
                FpsLbl.Font = Enum.Font.GothamBold
                FpsLbl.TextSize = 10
                FpsLbl.ZIndex = 9
                FpsLbl.Parent = FpsPill

                local lastFps = 60
                RegisterLang(function()
                    FpsLbl.Text = L("fps_pill", tostring(lastFps))
                end)

                return {
                    SetSubInfo = function(txt)
                        if SubInfoLbl.Parent then SubInfoLbl.Text = txt end
                    end,
                    SetFPS = function(fps)
                        lastFps = fps
                        if not FpsLbl.Parent then return end
                        FpsLbl.Text = L("fps_pill", tostring(fps))
                        local col = (fps >= 50 and Theme.Success) or (fps >= 30 and Theme.AccentSoft) or Theme.Danger
                        FpsLbl.TextColor3 = col
                        fpsStroke.Color = col
                    end
                }
            end

            function API:EliteHunterStatusCard()
                local Card = CreateCard(Page, 36, nextOrder())
                Card.BackgroundColor3 = Color3.fromRGB(28, 20, 28)
                Card.BackgroundTransparency = 0.24

                local stroke = Card:FindFirstChildOfClass("UIStroke")
                if stroke then
                    stroke.Color = Theme.AccentSoft
                    stroke.Transparency = 0.52
                end

                local StatusLbl = Instance.new("TextLabel")
                StatusLbl.Size = UDim2.new(1, -24, 1, 0)
                StatusLbl.Position = UDim2.new(0, 14, 0, 0)
                StatusLbl.BackgroundTransparency = 1
                StatusLbl.Text = L("elite_status_no")
                StatusLbl.TextColor3 = Theme.Danger
                StatusLbl.Font = Enum.Font.GothamBold
                StatusLbl.TextSize = 12
                StatusLbl.TextXAlignment = Enum.TextXAlignment.Left
                StatusLbl.ZIndex = 8
                StatusLbl.Parent = Card

                local currentHasElite = false
                local function refreshVisual()
                    if not StatusLbl.Parent then return end
                    StatusLbl.Text = currentHasElite and L("elite_status_yes") or L("elite_status_no")
                    local col = currentHasElite and Theme.Success or Theme.Danger
                    StatusLbl.TextColor3 = col
                    if stroke then stroke.Color = col end
                end

                RegisterLang(refreshVisual)

                return {
                    SetAvailable = function(hasQuestOrTarget)
                        currentHasElite = (hasQuestOrTarget == true)
                        refreshVisual()
                    end
                }
            end

            function API:Dropdown(titleKey, optionEntries, defaultOptValue, cb)
                local selectedVal = defaultOptValue or optionEntries[1].value
                local expanded = false
                local rowH = 30
                local baseH = 42

                local function getOptionLabel(val)
                    for _, entry in ipairs(optionEntries) do
                        if entry.value == val then
                            return entry.labelKey and L(entry.labelKey) or entry.rawLabel or val
                        end
                    end
                    return tostring(val)
                end

                local Card = CreateCard(Page, baseH, nextOrder())
                Card.ClipsDescendants = true

                local function buildSearchText()
                    local parts = {L(titleKey)}
                    for _, entry in ipairs(optionEntries) do
                        table.insert(parts, entry.labelKey and L(entry.labelKey) or entry.rawLabel or entry.value)
                    end
                    return table.concat(parts, " "):lower()
                end

                local searchEntry = {Frame = Card, Page = Page, Text = buildSearchText()}
                table.insert(SearchItems, searchEntry)

                local HeaderBtn = Instance.new("TextButton")
                HeaderBtn.Size = UDim2.new(1, 0, 0, baseH)
                HeaderBtn.BackgroundTransparency = 1
                HeaderBtn.Text = ""
                HeaderBtn.ZIndex = 8
                HeaderBtn.Parent = Card

                local TitleLbl = Instance.new("TextLabel")
                TitleLbl.Size = UDim2.new(0, 125, 1, 0)
                TitleLbl.Position = UDim2.new(0, 14, 0, 0)
                TitleLbl.BackgroundTransparency = 1
                TitleLbl.Text = L(titleKey)
                TitleLbl.TextColor3 = Theme.TextPrimary
                TitleLbl.Font = Enum.Font.GothamMedium
                TitleLbl.TextSize = 12
                TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
                TitleLbl.ZIndex = 9
                TitleLbl.Parent = HeaderBtn

                local ValuePill = Instance.new("Frame")
                ValuePill.Size = UDim2.new(0, 165, 0, 26)
                ValuePill.Position = UDim2.new(1, -175, 0.5, -13)
                ValuePill.BackgroundColor3 = Color3.fromRGB(22, 18, 22)
                ValuePill.BackgroundTransparency = 0.25
                ValuePill.ZIndex = 9
                ValuePill.Parent = HeaderBtn
                Instance.new("UICorner", ValuePill).CornerRadius = UDim.new(1, 0)

                local vStroke = Instance.new("UIStroke", ValuePill)
                vStroke.Color = Theme.Accent
                vStroke.Transparency = 0.4

                local ValueLbl = Instance.new("TextLabel")
                ValueLbl.Size = UDim2.new(1, -28, 1, 0)
                ValueLbl.Position = UDim2.new(0, 12, 0, 0)
                ValueLbl.BackgroundTransparency = 1
                ValueLbl.Text = getOptionLabel(selectedVal)
                ValueLbl.TextColor3 = Theme.AccentSoft
                ValueLbl.Font = Enum.Font.GothamBold
                ValueLbl.TextSize = 11
                ValueLbl.TextXAlignment = Enum.TextXAlignment.Left
                ValueLbl.TextTruncate = Enum.TextTruncate.AtEnd
                ValueLbl.ZIndex = 10
                ValueLbl.Parent = ValuePill

                local ArrowLbl = Instance.new("TextLabel")
                ArrowLbl.Size = UDim2.new(0, 22, 1, 0)
                ArrowLbl.Position = UDim2.new(1, -24, 0, 0)
                ArrowLbl.BackgroundTransparency = 1
                ArrowLbl.Text = "▼"
                ArrowLbl.TextColor3 = Theme.AccentSoft
                ArrowLbl.Font = Enum.Font.GothamBold
                ArrowLbl.TextSize = 10
                ArrowLbl.ZIndex = 10
                ArrowLbl.Parent = ValuePill

                local ListHolder = Instance.new("Frame")
                ListHolder.Size = UDim2.new(1, -20, 0, #optionEntries * (rowH + 4))
                ListHolder.Position = UDim2.new(0, 10, 0, baseH + 2)
                ListHolder.BackgroundTransparency = 1
                ListHolder.ZIndex = 9
                ListHolder.Parent = Card

                local listLay = Instance.new("UIListLayout", ListHolder)
                listLay.Padding = UDim.new(0, 4)

                local optionButtons = {}

                local function refreshOptionVisuals()
                    ValueLbl.Text = getOptionLabel(selectedVal)
                    for optVal, item in pairs(optionButtons) do
                        local isSel = (optVal == selectedVal)
                        item.btn.Text = "   •  " .. getOptionLabel(optVal)
                        item.btn.BackgroundColor3 = isSel and Theme.Accent or Color3.fromRGB(255, 255, 255)
                        item.btn.BackgroundTransparency = isSel and 0.25 or 0.9
                        item.btn.TextColor3 = isSel and Theme.TextPrimary or Theme.TextSecondary
                        item.btn.Font = isSel and Enum.Font.GothamBold or Enum.Font.GothamMedium
                    end
                end

                local function setExpanded(state)
                    expanded = state
                    local targetH = expanded and (baseH + #optionEntries * (rowH + 4) + 8) or baseH
                    ArrowLbl.Text = expanded and "▲" or "▼"
                    V3_TweenService:Create(Card, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                        Size = UDim2.new(1, -8, 0, targetH)
                    }):Play()
                end

                for _, entry in ipairs(optionEntries) do
                    local optVal = entry.value
                    local OptBtn = Instance.new("TextButton")
                    OptBtn.Size = UDim2.new(1, 0, 0, rowH)
                    OptBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
                    OptBtn.BackgroundTransparency = 0.9
                    OptBtn.Text = "   •  " .. getOptionLabel(optVal)
                    OptBtn.TextColor3 = Theme.TextSecondary
                    OptBtn.Font = Enum.Font.GothamMedium
                    OptBtn.TextSize = 12
                    OptBtn.TextXAlignment = Enum.TextXAlignment.Left
                    OptBtn.ZIndex = 10
                    OptBtn.Parent = ListHolder
                    Instance.new("UICorner", OptBtn).CornerRadius = UDim.new(0, 8)

                    optionButtons[optVal] = {btn = OptBtn, entry = entry}

                    OptBtn.MouseButton1Click:Connect(function()
                        selectedVal = optVal
                        refreshOptionVisuals()
                        setExpanded(false)
                        Notify(L("hub_name"), L(titleKey) .. ": " .. getOptionLabel(selectedVal))
                        if cb then cb(selectedVal) end
                    end)
                end

                refreshOptionVisuals()
                HeaderBtn.MouseButton1Click:Connect(function() setExpanded(not expanded) end)

                RegisterLang(function()
                    TitleLbl.Text = L(titleKey)
                    searchEntry.Text = buildSearchText()
                    refreshOptionVisuals()
                end)
            end

            function API:Section(textKey)
                local lbl = Instance.new("TextLabel")
                lbl.Size = UDim2.new(1, -8, 0, 22)
                lbl.BackgroundTransparency = 1
                lbl.Text = "— " .. L(textKey) .. " —"
                lbl.TextColor3 = Theme.AccentSoft
                lbl.Font = Enum.Font.GothamBold
                lbl.TextSize = 11
                lbl.TextXAlignment = Enum.TextXAlignment.Left
                lbl.LayoutOrder = nextOrder()
                lbl.ZIndex = 7
                lbl.Parent = Page

                local searchEntry = {Frame = lbl, Page = Page, Text = L(textKey):lower()}
                table.insert(SearchItems, searchEntry)

                RegisterLang(function()
                    lbl.Text = "— " .. L(textKey) .. " —"
                    searchEntry.Text = L(textKey):lower()
                end)
            end

            function API:Toggle(textKey, default, cb)
                local active = default or false
                local Card = CreateCard(Page, 42, nextOrder())
                local searchEntry = {Frame = Card, Page = Page, Text = L(textKey):lower()}
                table.insert(SearchItems, searchEntry)

                local lbl = Instance.new("TextLabel")
                lbl.Size = UDim2.new(1, -72, 1, 0)
                lbl.Position = UDim2.new(0, 14, 0, 0)
                lbl.BackgroundTransparency = 1
                lbl.Text = L(textKey)
                lbl.TextColor3 = Theme.TextPrimary
                lbl.Font = Enum.Font.GothamMedium
                lbl.TextSize = 12
                lbl.TextXAlignment = Enum.TextXAlignment.Left
                lbl.ZIndex = 8
                lbl.Parent = Card

                local Switch = Instance.new("TextButton")
                Switch.Size = UDim2.new(0, 46, 0, 22)
                Switch.Position = UDim2.new(1, -58, 0.5, -11)
                Switch.BackgroundColor3 = active and Theme.Accent or Color3.fromRGB(255, 255, 255)
                Switch.BackgroundTransparency = active and 0.12 or 0.78
                Switch.Text = ""
                Switch.ZIndex = 8
                Switch.Parent = Card
                Instance.new("UICorner", Switch).CornerRadius = UDim.new(1, 0)

                local Knob = Instance.new("Frame")
                Knob.Size = UDim2.new(0, 16, 0, 16)
                Knob.Position = active and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)
                Knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
                Knob.ZIndex = 9
                Knob.Parent = Switch
                Instance.new("UICorner", Knob).CornerRadius = UDim.new(1, 0)

                Switch.MouseButton1Click:Connect(function()
                    active = not active
                    V3_TweenService:Create(Switch, TweenInfo.new(0.16), {
                        BackgroundColor3 = active and Theme.Accent or Color3.fromRGB(255, 255, 255),
                        BackgroundTransparency = active and 0.12 or 0.78
                    }):Play()
                    V3_TweenService:Create(Knob, TweenInfo.new(0.16), {
                        Position = active and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)
                    }):Play()
                    Notify(L("hub_name"), L(textKey) .. ": " .. (active and L("state_on") or L("state_off")))
                    if cb then cb(active) end
                end)

                RegisterLang(function()
                    lbl.Text = L(textKey)
                    searchEntry.Text = L(textKey):lower()
                end)
            end

            function API:Slider(textKey, minV, maxV, defV, cb)
                local val = math.clamp(defV or minV, minV, maxV)
                local Card = CreateCard(Page, 44, nextOrder())
                local searchEntry = {Frame = Card, Page = Page, Text = L(textKey):lower()}
                table.insert(SearchItems, searchEntry)

                local lbl = Instance.new("TextLabel")
                lbl.Size = UDim2.new(0, 160, 1, 0)
                lbl.Position = UDim2.new(0, 14, 0, 0)
                lbl.BackgroundTransparency = 1
                lbl.Text = L(textKey)
                lbl.TextColor3 = Theme.TextPrimary
                lbl.Font = Enum.Font.GothamMedium
                lbl.TextSize = 12
                lbl.TextXAlignment = Enum.TextXAlignment.Left
                lbl.ZIndex = 8
                lbl.Parent = Card

                local num = Instance.new("TextLabel")
                num.Size = UDim2.new(0, 38, 1, 0)
                num.Position = UDim2.new(0, 174, 0, 0)
                num.BackgroundTransparency = 1
                num.Text = tostring(val)
                num.TextColor3 = Theme.AccentSoft
                num.Font = Enum.Font.GothamBold
                num.TextSize = 12
                num.ZIndex = 8
                num.Parent = Card

                local Bar = Instance.new("TextButton")
                Bar.Size = UDim2.new(1, -228, 0, 6)
                Bar.Position = UDim2.new(0, 216, 0.5, -3)
                Bar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
                Bar.BackgroundTransparency = 0.78
                Bar.Text = ""
                Bar.ZIndex = 8
                Bar.Parent = Card
                Instance.new("UICorner", Bar).CornerRadius = UDim.new(1, 0)

                local Fill = Instance.new("Frame")
                Fill.Size = UDim2.new((val - minV) / (maxV - minV), 0, 1, 0)
                Fill.BackgroundColor3 = Theme.Accent
                Fill.ZIndex = 9
                Fill.Parent = Bar
                Instance.new("UICorner", Fill).CornerRadius = UDim.new(1, 0)

                local draggingSlider = false
                local function setPct(input)
                    local p = math.clamp((input.Position.X - Bar.AbsolutePosition.X) / math.max(Bar.AbsoluteSize.X, 1), 0, 1)
                    val = math.floor(minV + (maxV - minV) * p)
                    num.Text = tostring(val)
                    Fill.Size = UDim2.new(p, 0, 1, 0)
                    if cb then cb(val) end
                end

                Bar.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        draggingSlider = true
                        setPct(input)
                    end
                end)
                V3_UserInputService.InputEnded:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        draggingSlider = false
                    end
                end)
                V3_UserInputService.InputChanged:Connect(function(input)
                    if draggingSlider and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                        setPct(input)
                    end
                end)

                RegisterLang(function()
                    lbl.Text = L(textKey)
                    searchEntry.Text = L(textKey):lower()
                end)
            end

            function API:Button(textKey, confirmKey, cb)
                local Card = CreateCard(Page, 42, nextOrder())
                local searchEntry = {Frame = Card, Page = Page, Text = L(textKey):lower()}
                table.insert(SearchItems, searchEntry)

                local btn = Instance.new("TextButton")
                btn.Size = UDim2.new(1, 0, 1, 0)
                btn.BackgroundTransparency = 1
                btn.Text = ""
                btn.ZIndex = 8
                btn.Parent = Card

                local lbl = Instance.new("TextLabel")
                lbl.Size = UDim2.new(1, -40, 1, 0)
                lbl.Position = UDim2.new(0, 14, 0, 0)
                lbl.BackgroundTransparency = 1
                lbl.Text = L(textKey)
                lbl.TextColor3 = Theme.TextPrimary
                lbl.Font = Enum.Font.GothamMedium
                lbl.TextSize = 12
                lbl.TextXAlignment = Enum.TextXAlignment.Left
                lbl.ZIndex = 8
                lbl.Parent = Card

                local arr = Instance.new("TextLabel")
                arr.Size = UDim2.new(0, 24, 1, 0)
                arr.Position = UDim2.new(1, -28, 0, 0)
                arr.BackgroundTransparency = 1
                arr.Text = "›"
                arr.TextColor3 = Theme.AccentSoft
                arr.Font = Enum.Font.GothamBold
                arr.TextSize = 16
                arr.ZIndex = 8
                arr.Parent = Card

                btn.MouseButton1Click:Connect(function()
                    if confirmKey then
                        AskConfirm(L(textKey), L(confirmKey), function()
                            Notify(L("hub_name"), L("ran_prefix") .. L(textKey))
                            if cb then cb() end
                        end)
                    else
                        Notify(L("hub_name"), L("activated_prefix") .. L(textKey))
                        if cb then cb() end
                    end
                end)

                RegisterLang(function()
                    lbl.Text = L(textKey)
                    searchEntry.Text = L(textKey):lower()
                end)
            end

            return API
        end

        SearchInput:GetPropertyChangedSignal("Text"):Connect(function()
            local q = SearchInput.Text:lower()
            for _, item in ipairs(SearchItems) do
                item.Frame.Visible = (q == "" or item.Text:find(q, 1, true) ~= nil)
            end
            for _, t in ipairs(Tabs) do
                if t.Page.Visible then t.Page.CanvasPosition = Vector2.new(0, 0) end
            end
        end)

        local QUESTS = {
            {MinLevel = 1,   Count = 5, Island = "Starter Island",   Quest = "BanditQuest1",     QLevel = 1, Enemy = "Bandit",               Npc = "Bandit Quest Giver",     IslandPos = Vector3.new(1060, 17, 1547),   MobPos = Vector3.new(1145, 25, 1628)},
            {MinLevel = 10,  Count = 6, Island = "Jungle",           Quest = "JungleQuest",      QLevel = 1, Enemy = "Monkey",               Npc = "Adventurer",             IslandPos = Vector3.new(-1598, 37, 153),   MobPos = Vector3.new(-1490, 30, 125)},
            {MinLevel = 15,  Count = 6, Island = "Jungle",           Quest = "JungleQuest",      QLevel = 2, Enemy = "Gorilla",              Npc = "Adventurer",             IslandPos = Vector3.new(-1598, 37, 153),   MobPos = Vector3.new(-1220, 18, -460)},
            {MinLevel = 30,  Count = 8, Island = "Pirate Village",   Quest = "BuggyQuest1",      QLevel = 1, Enemy = "Pirate",               Npc = "Pirate Adventurer",      IslandPos = Vector3.new(-1141, 14, 3828),   MobPos = Vector3.new(-1215, 18, 3915)},
            {MinLevel = 40,  Count = 8, Island = "Pirate Village",   Quest = "BuggyQuest1",      QLevel = 2, Enemy = "Brute",                Npc = "Pirate Adventurer",      IslandPos = Vector3.new(-1141, 14, 3828),   MobPos = Vector3.new(-1145, 22, 4295)},
            {MinLevel = 60,  Count = 8, Island = "Desert",           Quest = "DesertQuest",      QLevel = 1, Enemy = "Desert Bandit",        Npc = "Desert Adventurer",      IslandPos = Vector3.new(1094, 65, 4168),     MobPos = Vector3.new(932, 18, 4484)},
            {MinLevel = 75,  Count = 8, Island = "Desert",           Quest = "DesertQuest",      QLevel = 2, Enemy = "Desert Officer",       Npc = "Desert Adventurer",      IslandPos = Vector3.new(1094, 65, 4168),     MobPos = Vector3.new(1572, 18, 4373)},
            {MinLevel = 90,  Count = 9, Island = "Frozen Village",   Quest = "SnowQuest",        QLevel = 1, Enemy = "Snow Bandit",          Npc = "Villager",               IslandPos = Vector3.new(1385, 92, -1298),   MobPos = Vector3.new(1355, 110, -1445)},
            {MinLevel = 100, Count = 9, Island = "Frozen Village",   Quest = "SnowQuest",        QLevel = 2, Enemy = "Snowman",              Npc = "Villager",               IslandPos = Vector3.new(1385, 92, -1298),   MobPos = Vector3.new(1200, 110, -1430)},
            {MinLevel = 120, Count = 8, Island = "Marine Fortress",  Quest = "MarineQuest2",     QLevel = 1, Enemy = "Chief Petty Officer",  Npc = "Marine",                 IslandPos = Vector3.new(-5036, 34, 4326),   MobPos = Vector3.new(-4880, 30, 4290)},
            {MinLevel = 150, Count = 8, Island = "Skylands",         Quest = "SkyQuest",         QLevel = 1, Enemy = "Sky Bandit",           Npc = "Sky Adventurer",         IslandPos = Vector3.new(-4842, 722, -2623), MobPos = Vector3.new(-4970, 305, -2890)},
            {MinLevel = 175, Count = 8, Island = "Skylands",         Quest = "SkyQuest",         QLevel = 2, Enemy = "Dark Master",          Npc = "Sky Adventurer",         IslandPos = Vector3.new(-4842, 722, -2623), MobPos = Vector3.new(-5220, 395, -2275)},
            {MinLevel = 190, Count = 8, Island = "Prison",           Quest = "PrisonerQuest",    QLevel = 1, Enemy = "Prisoner",             Npc = "Jail Keeper",            IslandPos = Vector3.new(5308, 10, 474),     MobPos = Vector3.new(5410, 100, 690)},
            {MinLevel = 210, Count = 8, Island = "Prison",           Quest = "PrisonerQuest",    QLevel = 2, Enemy = "Dangerous Prisoner",   Npc = "Jail Keeper",            IslandPos = Vector3.new(5308, 10, 474),     MobPos = Vector3.new(5410, 100, 690)},
            {MinLevel = 250, Count = 8, Island = "Colosseum",        Quest = "ColosseumQuest",   QLevel = 1, Enemy = "Toga Warrior",         Npc = "Colosseum Quest Giver",  IslandPos = Vector3.new(-1576, 14, -2984),  MobPos = Vector3.new(-1770, 16, -2775)},
            {MinLevel = 275, Count = 8, Island = "Colosseum",        Quest = "ColosseumQuest",   QLevel = 2, Enemy = "Gladiator",            Npc = "Colosseum Quest Giver",  IslandPos = Vector3.new(-1576, 14, -2984),  MobPos = Vector3.new(-1290, 16, -3330)},
            {MinLevel = 300, Count = 8, Island = "Magma Village",    Quest = "MagmaQuest",       QLevel = 1, Enemy = "Military Soldier",     Npc = "The Mayor",              IslandPos = Vector3.new(-5316, 18, 8517),   MobPos = Vector3.new(-5410, 18, 8455)},
            {MinLevel = 325, Count = 8, Island = "Magma Village",    Quest = "MagmaQuest",       QLevel = 2, Enemy = "Military Spy",         Npc = "The Mayor",              IslandPos = Vector3.new(-5316, 18, 8517),   MobPos = Vector3.new(-5850, 82, 8820)},
            {MinLevel = 375, Count = 8, Island = "Underwater City",  Quest = "FishmanQuest",     QLevel = 1, Enemy = "Fishman Warrior",      Npc = "King Neptune",           IslandPos = Vector3.new(61122, 24, 1567),   MobPos = Vector3.new(60890, 24, 1500)},
            {MinLevel = 400, Count = 8, Island = "Underwater City",  Quest = "FishmanQuest",     QLevel = 2, Enemy = "Fishman Commando",     Npc = "King Neptune",           IslandPos = Vector3.new(61122, 24, 1567),   MobPos = Vector3.new(61890, 24, 1470)},
            {MinLevel = 450, Count = 8, Island = "Upper Skylands",   Quest = "SkyExp1Quest",     QLevel = 1, Enemy = "God's Guard",          Npc = "Mole",                   IslandPos = Vector3.new(-4722, 850, -1954), MobPos = Vector3.new(-4625, 850, -1912)},
            {MinLevel = 475, Count = 8, Island = "Upper Skylands",   Quest = "SkyExp1Quest",     QLevel = 2, Enemy = "Shanda",               Npc = "Mole",                   IslandPos = Vector3.new(-7863, 5550, -381), MobPos = Vector3.new(-7685, 5572, -502)},
            {MinLevel = 525, Count = 8, Island = "Upper Skylands 2", Quest = "SkyExp2Quest",     QLevel = 1, Enemy = "Royal Squad",          Npc = "Sky Quest Giver 2",      IslandPos = Vector3.new(-7903, 5640, -1412),MobPos = Vector3.new(-7650, 5642, -1405)},
            {MinLevel = 550, Count = 8, Island = "Upper Skylands 2", Quest = "SkyExp2Quest",     QLevel = 2, Enemy = "Royal Soldier",        Npc = "Sky Quest Giver 2",      IslandPos = Vector3.new(-7903, 5640, -1412),MobPos = Vector3.new(-7825, 5642, -1735)},
            {MinLevel = 625, Count = 8, Island = "Fountain City",    Quest = "FountainQuest",    QLevel = 1, Enemy = "Galley Pirate",        Npc = "Freezeburg Quest Giver", IslandPos = Vector3.new(5256, 44, 4050),    MobPos = Vector3.new(5595, 46, 3960)},
            {MinLevel = 650, Count = 8, Island = "Fountain City",    Quest = "FountainQuest",    QLevel = 2, Enemy = "Galley Captain",       Npc = "Freezeburg Quest Giver", IslandPos = Vector3.new(5256, 44, 4050),    MobPos = Vector3.new(5650, 44, 4930)},
        }

        local TIKI_DOCK_POS = Vector3.new(-16218, 18, 445)
        local SEA_HUNT_DISTANCE = 4800

        local RAID_ISLAND_FALLBACKS = {
            { Name = "Raid Island 1 (Default)", Pos = Vector3.new(-6438, 250, -4500) },
            { Name = "Raid Island 2", Pos = Vector3.new(-5600, 250, -6100) },
            { Name = "Raid Island 3", Pos = Vector3.new(-4900, 250, -7600) },
            { Name = "Raid Island 4", Pos = Vector3.new(-4200, 250, -9100) },
            { Name = "Raid Island 5", Pos = Vector3.new(-3500, 250, -10600) },
        }
        local RAID_ISLAND_POS = RAID_ISLAND_FALLBACKS[1].Pos

        local BONE_FARM_POS = Vector3.new(-9506, 142, 6060)
        local KATAKURI_FARM_POS = Vector3.new(-2151, 149, -12404)
        local TEMPLE_OF_TIME_POS = Vector3.new(28286, 14897, 102)
        local FALLBACK_MIRAGE_POS = Vector3.new(-5500, 120, -14500)
        local ELITE_HUNTER_KEYWORDS = {"diablo", "deandre", "urban", "elite hunter"}

        local FARM_MODE_OPTIONS = {
            { value = "Katakuri", labelKey = "mode_katakuri" },
            { value = "Xương", labelKey = "mode_bone" },
            { value = "Level", labelKey = "mode_level" },
            { value = "Elite Hunter", labelKey = "mode_elite" },
        }

        local BF = {
            FarmMode = "Level",
            AutoFarmEnabled = false,
            AutoQuest = true,
            AutoBoss = false,
            AutoMasteryFruit = false,
            AutoMasterySword = false,
            FastAttack = true,
            BringMob = false,
            AutoHaki = true,
            AutoKen = false,
            KillAura = false,
            AutoChest = false,
            AutoSeaEvent = false,
            AutoRaid = false,
            RaidIslandIndex = 1,
            SelectedBoat = "Guardian",
            BoatSpeed = 280,
            V4_AutoMirage = false,
            V4_AutoMoon = false,
            V4_AutoTrial = false,
            V4_AutoGear = false,
            HopLowPlayers = false,
            HopKatakuri = false,
            HopRipIndra = false,
            AutoMelee = false,
            AutoDefense = false,
            AutoSword = false,
            AutoGun = false,
            AutoFruitStat = false,
            ESPPlayer = false,
            ESPFruit = false,
            ESPIsland = false,
            FarmDistance = 12,
            FlySpeed = 175,
            HitboxSize = 4,
            KillAuraRange = 65,
            BringRadius = 260,
            AttackRangeMode = "Gần",
            WalkSpeedVal = 120,
            JumpPowerVal = 60,
            PvP_ESPPlayer = false,
            PvP_Aimlock = false,
            PvP_POV = false,
            PvP_POVRadius = 150,
        }

        local FarmState = {
            TargetPos = nil,
            ActiveQuest = nil,
            HasQuest = false,
            SawQuestUi = false,
            KillsInQuest = 0,
            QuestStartedAt = 0,
            LastHakiCheck = 0,
            WaitingNewMobSince = nil,
            AllowFallbackOldQuest = false,
            AuraCycleIndex = 1,
            LockedPvPPlayer = nil,
            LastV4Action = 0,
        }

        local SeaState = {
            Stage = "FlyToDock",
            LastBuyAttempt = 0,
            SeaTargetPos = nil,
            LockedDir = nil,
        }

        local HopState = {
            LastScanTime = 0,
            VisitedIds = { [game.JobId] = true },
        }

        local originalHitbox = setmetatable({}, {__mode = "k"})
        local CollectedChests = setmetatable({}, {__mode = "k"})

        local function invokeCommF(...)
            local remotes = V3_ReplicatedStorage:FindFirstChild("Remotes")
            local commF = remotes and remotes:FindFirstChild("CommF_")
            if commF and commF:IsA("RemoteFunction") then
                local args = {...}
                return (pcall(function()
                    commF:InvokeServer(table.unpack(args))
                end))
            end
            return false
        end

        local function getChar()
            local char = V3_LocalPlayer and V3_LocalPlayer.Character
            if not char then return nil end
            local hrp = char:FindFirstChild("HumanoidRootPart")
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hrp and hum and hum.Health > 0 then
                return char, hrp, hum
            end
            return nil
        end

        local function flatDist(a, b)
            return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
        end

        local function findActualRaidIslandTarget(fromPos)
            local enemiesFolder = V3_Workspace:FindFirstChild("Enemies")
            if enemiesFolder then
                local raidMobClusters = {}
                for _, m in ipairs(enemiesFolder:GetChildren()) do
                    if m:IsA("Model") then
                        local hum = m:FindFirstChildOfClass("Humanoid")
                        local hrp = m:FindFirstChild("HumanoidRootPart")
                        if hum and hrp and hum.Health > 0 and not hum.Anchored then
                            local low = string.lower(m.Name)
                            if string.find(low, "raid", 1, true)
                                or string.find(low, "lab", 1, true)
                                or string.find(low, "core", 1, true)
                                or (hrp.Position.Y >= 140 and (hrp.Position - Vector3.new(-6438, 250, -4500)).Magnitude <= 9500) then
                                local placed = false
                                for _, cl in ipairs(raidMobClusters) do
                                    if (hrp.Position - cl.Center).Magnitude <= 350 then
                                        cl.Count += 1
                                        cl.Center = ((cl.Center * (cl.Count - 1)) + hrp.Position) / cl.Count
                                        placed = true
                                        break
                                    end
                                end
                                if not placed then
                                    table.insert(raidMobClusters, { Center = hrp.Position, Count = 1, Mob = m, HRP = hrp })
                                end
                            end
                        end
                    end
                end

                if #raidMobClusters > 0 then
                    local bestCl, bestD = nil, math.huge
                    for _, cl in ipairs(raidMobClusters) do
                        local d = fromPos and (cl.Center - fromPos).Magnitude or 0
                        if d < bestD then
                            bestD = d
                            bestCl = cl
                        end
                    end
                    if bestCl then
                        return bestCl.Center + Vector3.new(0, 18, 0), "Active Raid Mob Cluster", bestCl.Mob, bestCl.HRP
                    end
                end
            end

            local mapFolder = V3_Workspace:FindFirstChild("Map")
            if mapFolder then
                for _, loc in ipairs(mapFolder:GetChildren()) do
                    local low = string.lower(loc.Name)
                    if string.find(low, "raid", 1, true) and not string.find(low, "lobby", 1, true) then
                        local part = loc.PrimaryPart or loc:FindFirstChildWhichIsA("BasePart", true)
                        if part then
                            return part.Position + Vector3.new(0, 22, 0), loc.Name, nil, nil
                        end
                    end
                end
            end

            local idx = math.clamp(BF.RaidIslandIndex or 1, 1, #RAID_ISLAND_FALLBACKS)
            local fb = RAID_ISLAND_FALLBACKS[idx]
            return fb.Pos, fb.Name, nil, nil
        end

        local function flyToExactRaidIsland(notifyResult)
            local _, hrp = getChar()
            if not hrp then return end
            local targetPos, labelName = findActualRaidIslandTarget(hrp.Position)
            FarmState.TargetPos = Vector3.new(targetPos.X, math.max(targetPos.Y + 12, hrp.Position.Y), targetPos.Z)
            if notifyResult then
                if string.find(labelName, "Active", 1, true) or (string.find(labelName, "Raid", 1, true) and not string.find(labelName, "Default", 1, true)) then
                    Notify(L("hub_name"), L("raid_found_isl", labelName))
                else
                    Notify(L("hub_name"), L("raid_fallback_isl"))
                end
            end
        end

        local function findMirageIslandPos()
            local mapFolder = V3_Workspace:FindFirstChild("Map")
            if mapFolder then
                for _, loc in ipairs(mapFolder:GetChildren()) do
                    if string.find(string.lower(loc.Name), "mirage", 1, true) then
                        local part = loc.PrimaryPart or loc:FindFirstChildWhichIsA("BasePart", true)
                        if part then return part.Position + Vector3.new(0, 25, 0) end
                    end
                end
            end
            return nil
        end

        local function triggerRaceAwakening()
            pcall(function() invokeCommF("Awakening", "Awaken") end)
            pcall(function()
                local VirtualInputManager = game:GetService("VirtualInputManager")
                VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.T, false, game)
                task.wait(0.05)
                VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.T, false, game)
            end)
        end

        local function lookAtMoonAbove()
            local _, hrp = getChar()
            if not hrp or not V3_Camera then return end
            local moonSkyPos = hrp.Position + Vector3.new(0, 500, 0)
            pcall(function()
                V3_Camera.CameraType = Enum.CameraType.Scriptable
                V3_Camera.CFrame = CFrame.lookAt(V3_Camera.CFrame.Position, moonSkyPos)
                task.wait(0.15)
                V3_Camera.CameraType = Enum.CameraType.Custom
            end)
            triggerRaceAwakening()
        end

        local function runRaceV4Step()
            local _, hrp = getChar()
            if not hrp then return end

            if BF.V4_AutoMirage then
                local miragePos = findMirageIslandPos() or FALLBACK_MIRAGE_POS
                if flatDist(hrp.Position, miragePos) > 25 then
                    FarmState.TargetPos = Vector3.new(miragePos.X, math.max(miragePos.Y + 25, hrp.Position.Y), miragePos.Z)
                    return
                else
                    FarmState.TargetPos = miragePos
                end
            end

            if os.clock() - FarmState.LastV4Action >= 1.5 then
                FarmState.LastV4Action = os.clock()
                if BF.V4_AutoMoon then lookAtMoonAbove() end
                if BF.V4_AutoTrial then
                    pcall(function()
                        invokeCommF("RaceV4Progress", "Begin")
                        invokeCommF("RaceV4Progress", "Teleport")
                        invokeCommF("RaceV4Progress", "Continue")
                    end)
                end
                if BF.V4_AutoGear then
                    pcall(function()
                        invokeCommF("RaceV4Progress", "Gear")
                        invokeCommF("RaceV4Progress", "Upgrade")
                    end)
                end
            end
        end

        local function isValidLivingMob(model)
            if not model or not model:IsA("Model") then return false end
            if V3_LocalPlayer and model == V3_LocalPlayer.Character then return false end
            if V3_Players:GetPlayerFromCharacter(model) then return false end
            local hum = model:FindFirstChildOfClass("Humanoid")
            local hrp = model:FindFirstChild("HumanoidRootPart")
            if not hum or not hrp or not hrp:IsA("BasePart") then return false end
            return hum.Health > 0 and hum.MaxHealth > 0 and not hrp.Anchored
        end

        local function findSpecialMobByKeywords(keywords, fromPos)
            local folder = V3_Workspace:FindFirstChild("Enemies")
            if not folder then return nil end
            local bestMob, bestDist = nil, math.huge
            for _, m in ipairs(folder:GetChildren()) do
                if isValidLivingMob(m) then
                    local lowName = string.lower(m.Name)
                    for _, kw in ipairs(keywords) do
                        if string.find(lowName, kw, 1, true) then
                            local hrp = m:FindFirstChild("HumanoidRootPart")
                            local d = fromPos and (hrp.Position - fromPos).Magnitude or 0
                            if d < bestDist then
                                bestDist = d
                                bestMob = m
                            end
                            break
                        end
                    end
                end
            end
            return bestMob
        end

        local function checkEliteHunterAvailable()
            local fromPos = V3_LocalPlayer and V3_LocalPlayer.Character and V3_LocalPlayer.Character:FindFirstChild("HumanoidRootPart") and V3_LocalPlayer.Character.HumanoidRootPart.Position or nil
            if findSpecialMobByKeywords({"diablo", "deandre", "urban"}, fromPos) ~= nil then
                return true
            end
            local ok, found = pcall(function()
                local mainGui = V3_PlayerGui and V3_PlayerGui:FindFirstChild("Main")
                local qf = mainGui and mainGui:FindFirstChild("Quest")
                if qf and qf.Visible then
                    for _, obj in ipairs(qf:GetDescendants()) do
                        if obj:IsA("TextLabel") and obj.Text ~= "" then
                            local low = string.lower(obj.Text)
                            for _, kw in ipairs(ELITE_HUNTER_KEYWORDS) do
                                if string.find(low, kw, 1, true) then return true end
                            end
                        end
                    end
                end
                local npcs = V3_Workspace:FindFirstChild("NPCs")
                if npcs then
                    for _, npc in ipairs(npcs:GetChildren()) do
                        if string.find(string.lower(npc.Name), "elite", 1, true) then return true end
                    end
                end
                return false
            end)
            return ok and found == true
        end

        local function findServerKatakuri()
            local fromPos = V3_LocalPlayer and V3_LocalPlayer.Character and V3_LocalPlayer.Character:FindFirstChild("HumanoidRootPart") and V3_LocalPlayer.Character.HumanoidRootPart.Position or nil
            return findSpecialMobByKeywords({"cake prince", "dough king", "katakuri"}, fromPos)
        end

        local function findServerRipIndra()
            local fromPos = V3_LocalPlayer and V3_LocalPlayer.Character and V3_LocalPlayer.Character:FindFirstChild("HumanoidRootPart") and V3_LocalPlayer.Character.HumanoidRootPart.Position or nil
            return findSpecialMobByKeywords({"rip_indra", "rip indra"}, fromPos)
        end

        local function hopToServer(requireLowPlayers)
            local ok, rawJson = pcall(function()
                return game:HttpGet(string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100", game.PlaceId))
            end)
            if ok and rawJson and rawJson ~= "" then
                local decodedOk, data = pcall(function() return V3_HttpService:JSONDecode(rawJson) end)
                if decodedOk and type(data) == "table" and type(data.data) == "table" then
                    local candidates = {}
                    for _, srv in ipairs(data.data) do
                        local jobId = srv.id
                        local playing = tonumber(srv.playing) or 999
                        local maxPlayers = tonumber(srv.maxPlayers) or 12
                        if jobId and jobId ~= game.JobId and not HopState.VisitedIds[jobId] and playing < maxPlayers then
                            if (not requireLowPlayers) or (playing >= 1 and playing <= 2) then
                                table.insert(candidates, srv)
                            end
                        end
                    end
                    if #candidates > 0 then
                        local pick = candidates[math.random(1, #candidates)]
                        HopState.VisitedIds[pick.id] = true
                        pcall(function() V3_TeleportService:TeleportToPlaceInstance(game.PlaceId, pick.id, V3_LocalPlayer) end)
                        return true
                    end
                end
            end
            if not requireLowPlayers then
                pcall(function() V3_TeleportService:Teleport(game.PlaceId, V3_LocalPlayer) end)
                return true
            end
            return false
        end

        local POVCircleGui = Instance.new("Frame")
        POVCircleGui.Name = "NicePrime_POV_Circle"
        POVCircleGui.AnchorPoint = Vector2.new(0.5, 0.5)
        POVCircleGui.Position = UDim2.new(0.5, 0, 0.5, 0)
        POVCircleGui.Size = UDim2.new(0, BF.PvP_POVRadius * 2, 0, BF.PvP_POVRadius * 2)
        POVCircleGui.BackgroundColor3 = Color3.fromRGB(255, 175, 45)
        POVCircleGui.BackgroundTransparency = 0.92
        POVCircleGui.Visible = false
        POVCircleGui.ZIndex = 18
        POVCircleGui.Parent = ScreenGui
        Instance.new("UICorner", POVCircleGui).CornerRadius = UDim.new(1, 0)

        local POVCircleStroke = Instance.new("UIStroke", POVCircleGui)
        POVCircleStroke.Color = Color3.fromRGB(255, 200, 80)
        POVCircleStroke.Thickness = 2
        POVCircleStroke.Transparency = 0.2

        local AimlockRingPart = Instance.new("Part")
        AimlockRingPart.Name = "NicePrime_Aimlock_Ring"
        AimlockRingPart.Shape = Enum.PartType.Cylinder
        AimlockRingPart.Material = Enum.Material.Neon
        AimlockRingPart.Color = Color3.fromRGB(255, 165, 30)
        AimlockRingPart.Transparency = 0.25
        AimlockRingPart.Anchored = true
        AimlockRingPart.CanCollide = false
        AimlockRingPart.CastShadow = false
        AimlockRingPart.Size = Vector3.new(0.35, 14, 14)
        AimlockRingPart.Parent = nil

        local PvPESPHolder = Instance.new("Folder")
        PvPESPHolder.Name = "NicePrime_PvP_ESP"
        PvPESPHolder.Parent = ScreenGui

        local DrawingAvailable = (type(Drawing) == "table" and type(Drawing.new) == "function")
        local PvPDrawingEntries = {}

        local function clearPvPVisuals()
            POVCircleGui.Visible = false
            AimlockRingPart.Parent = nil
            PvPESPHolder:ClearAllChildren()
            for plr, entry in pairs(PvPDrawingEntries) do
                if entry.Line then pcall(function() entry.Line:Remove() end) end
                if entry.Box then pcall(function() entry.Box:Remove() end) end
                if entry.Info then pcall(function() entry.Info:Remove() end) end
                PvPDrawingEntries[plr] = nil
            end
        end

        local function isValidPvPTargetPlayer(plr)
            if not plr or plr == V3_LocalPlayer or not plr.Character then return false end
            local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
            local hum = plr.Character:FindFirstChildOfClass("Humanoid")
            return hrp ~= nil and hum ~= nil and hum.Health > 0
        end

        local function pickAimlockPlayer()
            local _, myHrp = getChar()
            if not myHrp then return nil end
            if isValidPvPTargetPlayer(FarmState.LockedPvPPlayer) then
                local lHrp = FarmState.LockedPvPPlayer.Character:FindFirstChild("HumanoidRootPart")
                if lHrp and (lHrp.Position - myHrp.Position).Magnitude <= 350 then
                    return FarmState.LockedPvPPlayer
                end
            end
            local bestPlr, bestDist = nil, math.huge
            for _, plr in ipairs(V3_Players:GetPlayers()) do
                if isValidPvPTargetPlayer(plr) then
                    local pHrp = plr.Character:FindFirstChild("HumanoidRootPart")
                    local d = (pHrp.Position - myHrp.Position).Magnitude
                    if d < bestDist then
                        bestDist = d
                        bestPlr = plr
                    end
                end
            end
            FarmState.LockedPvPPlayer = bestPlr
            return bestPlr
        end

        local function getPlayersInsidePOV()
            local targets = {}
            if not V3_Camera then return targets end
            local center = Vector2.new(V3_Camera.ViewportSize.X * 0.5, V3_Camera.ViewportSize.Y * 0.5)
            local radius = BF.PvP_POVRadius
            for _, plr in ipairs(V3_Players:GetPlayers()) do
                if isValidPvPTargetPlayer(plr) then
                    local pHrp = plr.Character:FindFirstChild("HumanoidRootPart")
                    local screenPos, onScreen = V3_Camera:WorldToViewportPoint(pHrp.Position)
                    if onScreen and screenPos.Z > 0 and (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude <= radius then
                        table.insert(targets, {Player = plr, Character = plr.Character, HRP = pHrp})
                    end
                end
            end
            return targets
        end

        local function triggerPvPAttackOnTargets(targetList)
            if not targetList or #targetList == 0 then return end
            local hitPairs, primaryHRP = {}, nil
            for _, item in ipairs(targetList) do
                if item.Character and item.HRP then
                    if not primaryHRP then primaryHRP = item.HRP end
                    table.insert(hitPairs, {item.Character, item.HRP})
                end
            end
            if not primaryHRP then return end

            local modules = V3_ReplicatedStorage:FindFirstChild("Modules")
            local net = modules and modules:FindFirstChild("Net")
            if net then
                local regAtk = net:FindFirstChild("RE/RegisterAttack")
                local regHit = net:FindFirstChild("RE/RegisterHit")
                if regAtk and regAtk:IsA("RemoteEvent") then pcall(function() regAtk:FireServer(0) end) end
                if regHit and regHit:IsA("RemoteEvent") then pcall(function() regHit:FireServer(primaryHRP, hitPairs) end) end
            end

            local tool = V3_LocalPlayer and V3_LocalPlayer.Character and V3_LocalPlayer.Character:FindFirstChildOfClass("Tool")
            if tool then pcall(function() tool:Activate() end) end
        end

        local function updatePvPVisualsPerFrame()
            local _, myHrp = getChar()
            POVCircleGui.Visible = BF.PvP_POV == true
            if BF.PvP_POV then
                POVCircleGui.Size = UDim2.new(0, BF.PvP_POVRadius * 2, 0, BF.PvP_POVRadius * 2)
            end

            if BF.PvP_Aimlock and myHrp then
                local lockPlr = pickAimlockPlayer()
                local tHrp = lockPlr and lockPlr.Character and lockPlr.Character:FindFirstChild("HumanoidRootPart")
                if tHrp then
                    AimlockRingPart.Parent = V3_Workspace
                    AimlockRingPart.CFrame = CFrame.new(tHrp.Position - Vector3.new(0, 2.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
                    local flatLook = Vector3.new(tHrp.Position.X - myHrp.Position.X, 0, tHrp.Position.Z - myHrp.Position.Z)
                    if flatLook.Magnitude > 0.2 then
                        myHrp.CFrame = CFrame.lookAt(myHrp.Position, myHrp.Position + flatLook.Unit)
                    end
                else
                    AimlockRingPart.Parent = nil
                end
            else
                AimlockRingPart.Parent = nil
                FarmState.LockedPvPPlayer = nil
            end

            if not BF.PvP_ESPPlayer or not myHrp or not V3_Camera then
                PvPESPHolder:ClearAllChildren()
                for _, entry in pairs(PvPDrawingEntries) do
                    if entry.Line then entry.Line.Visible = false end
                    if entry.Box then entry.Box.Visible = false end
                    if entry.Info then entry.Info.Visible = false end
                end
                return
            end

            PvPESPHolder:ClearAllChildren()
            local activeSet = {}
            local bottomCenter = Vector2.new(V3_Camera.ViewportSize.X * 0.5, V3_Camera.ViewportSize.Y)

            for _, plr in ipairs(V3_Players:GetPlayers()) do
                if isValidPvPTargetPlayer(plr) then
                    activeSet[plr] = true
                    local pHrp = plr.Character:FindFirstChild("HumanoidRootPart")
                    local pHum = plr.Character:FindFirstChildOfClass("Humanoid")
                    local hp = math.floor(pHum.Health)
                    local maxHp = math.max(1, math.floor(pHum.MaxHealth))
                    local dist = math.floor((pHrp.Position - myHrp.Position).Magnitude)

                    local bb = Instance.new("BillboardGui")
                    bb.Adornee = pHrp
                    bb.Size = UDim2.new(0, 185, 0, 42)
                    bb.StudsOffset = Vector3.new(0, 3.6, 0)
                    bb.AlwaysOnTop = true
                    bb.Parent = PvPESPHolder

                    local lbl = Instance.new("TextLabel")
                    lbl.Size = UDim2.new(1, 0, 1, 0)
                    lbl.BackgroundTransparency = 1
                    lbl.Font = Enum.Font.GothamBold
                    lbl.TextSize = 11
                    lbl.TextStrokeTransparency = 0.35
                    lbl.TextColor3 = Color3.fromRGB(255, 110, 110)
                    lbl.Text = string.format("%s | HP %d/%d | %dm", plr.Name, hp, maxHp, dist)
                    lbl.Parent = bb

                    if DrawingAvailable then
                        local entry = PvPDrawingEntries[plr]
                        if not entry then
                            local line = Drawing.new("Line")
                            line.Thickness = 1.5
                            line.Color = Color3.fromRGB(255, 175, 45)
                            line.Transparency = 0.85

                            local box = Drawing.new("Square")
                            box.Thickness = 1.6
                            box.Filled = false
                            box.Color = Color3.fromRGB(255, 95, 95)
                            box.Transparency = 0.9

                            local info = Drawing.new("Text")
                            info.Size = 14
                            info.Center = true
                            info.Outline = true
                            info.Color = Color3.fromRGB(255, 230, 160)

                            entry = {Line = line, Box = box, Info = info}
                            PvPDrawingEntries[plr] = entry
                        end

                        local rootScreen, onScreen = V3_Camera:WorldToViewportPoint(pHrp.Position)
                        if onScreen and rootScreen.Z > 0 then
                            local headScreen = V3_Camera:WorldToViewportPoint(pHrp.Position + Vector3.new(0, 2.6, 0))
                            local footScreen = V3_Camera:WorldToViewportPoint(pHrp.Position - Vector3.new(0, 3.2, 0))
                            local boxH = math.max(18, math.abs(headScreen.Y - footScreen.Y))
                            local boxW = math.max(14, boxH * 0.62)

                            entry.Line.From = bottomCenter
                            entry.Line.To = Vector2.new(rootScreen.X, footScreen.Y)
                            entry.Line.Visible = true

                            entry.Box.Size = Vector2.new(boxW, boxH)
                            entry.Box.Position = Vector2.new(rootScreen.X - boxW * 0.5, headScreen.Y)
                            entry.Box.Visible = true

                            entry.Info.Text = string.format("%s [%dHP | %dm]", plr.Name, hp, dist)
                            entry.Info.Position = Vector2.new(rootScreen.X, headScreen.Y - 16)
                            entry.Info.Visible = true
                        else
                            entry.Line.Visible = false
                            entry.Box.Visible = false
                            entry.Info.Visible = false
                        end
                    end
                end
            end

            for plr, entry in pairs(PvPDrawingEntries) do
                if not activeSet[plr] then
                    if entry.Line then pcall(function() entry.Line:Remove() end) end
                    if entry.Box then pcall(function() entry.Box:Remove() end) end
                    if entry.Info then pcall(function() entry.Info:Remove() end) end
                    PvPDrawingEntries[plr] = nil
                end
            end
        end

        local function getChestBasePart(obj)
            if obj:IsA("BasePart") then return obj end
            if obj:IsA("Model") then
                if obj.PrimaryPart and obj.PrimaryPart:IsA("BasePart") then return obj.PrimaryPart end
                local bestPart, bestVol = nil, -1
                for _, child in ipairs(obj:GetDescendants()) do
                    if child:IsA("BasePart") then
                        local vol = child.Size.X * child.Size.Y * child.Size.Z
                        if vol > bestVol then
                            bestVol = vol
                            bestPart = child
                        end
                    end
                end
                return bestPart
            end
            return nil
        end

        local function isChestCollected(chestObj, chestPart)
            if not chestObj or not chestObj.Parent or not chestPart or not chestPart.Parent then return true end
            if CollectedChests[chestObj] and (os.clock() - CollectedChests[chestObj] < 8) then return true end
            if chestObj:GetAttribute("IsCollected") == true or chestPart:GetAttribute("IsCollected") == true then return true end
            return chestPart.Transparency >= 0.95
        end

        local function findNearestChest(fromPos)
            local bestObj, bestPart, bestDist = nil, nil, math.huge
            local scannedModels = {}
            for _, obj in ipairs(V3_Workspace:GetDescendants()) do
                if string.find(string.lower(obj.Name), "chest", 1, true) then
                    local targetObj = obj
                    if obj:IsA("BasePart") and obj.Parent and obj.Parent:IsA("Model") and string.find(string.lower(obj.Parent.Name), "chest", 1, true) then
                        targetObj = obj.Parent
                    end
                    if not scannedModels[targetObj] then
                        scannedModels[targetObj] = true
                        local part = getChestBasePart(targetObj)
                        if part and not isChestCollected(targetObj, part) then
                            local dist = (part.Position - fromPos).Magnitude
                            if dist < bestDist then
                                bestDist = dist
                                bestObj = targetObj
                                bestPart = part
                            end
                        end
                    end
                end
            end
            return bestObj, bestPart, bestDist
        end

        local function collectChest(chestObj, chestPart)
            local _, hrp = getChar()
            if not hrp or not chestPart then return end
            hrp.CFrame = chestPart.CFrame + Vector3.new(0, 2, 0)
            if firetouchinterest then
                pcall(function()
                    firetouchinterest(hrp, chestPart, 0)
                    task.wait(0.05)
                    firetouchinterest(hrp, chestPart, 1)
                end)
                for _, sub in ipairs(chestObj:GetDescendants()) do
                    if sub:IsA("BasePart") and sub ~= chestPart then
                        pcall(function()
                            firetouchinterest(hrp, sub, 0)
                            firetouchinterest(hrp, sub, 1)
                        end)
                    end
                end
            end
            CollectedChests[chestObj] = os.clock()
        end

        local ESPFolder = Instance.new("Folder")
        ESPFolder.Name = "NicePrime_ESP_Holder"
        ESPFolder.Parent = ScreenGui
        local ActiveESPMap = {}

        local function removeESP(target)
            local record = ActiveESPMap[target]
            if record then
                if record.Billboard then record.Billboard:Destroy() end
                if record.Highlight then record.Highlight:Destroy() end
                ActiveESPMap[target] = nil
            end
        end

        local function clearAllESP()
            for target, _ in pairs(ActiveESPMap) do removeESP(target) end
            ESPFolder:ClearAllChildren()
        end

        local function upsertESP(target, adorneePart, text, color)
            if not target or not adorneePart or not adorneePart.Parent then
                removeESP(target)
                return
            end
            local record = ActiveESPMap[target]
            if not record then
                local bb = Instance.new("BillboardGui")
                bb.Name = "NP_ESP_BB"
                bb.Adornee = adorneePart
                bb.Size = UDim2.new(0, 190, 0, 38)
                bb.StudsOffset = Vector3.new(0, 3.2, 0)
                bb.AlwaysOnTop = true
                bb.Parent = ESPFolder

                local lbl = Instance.new("TextLabel")
                lbl.Size = UDim2.new(1, 0, 1, 0)
                lbl.BackgroundTransparency = 1
                lbl.Font = Enum.Font.GothamBold
                lbl.TextSize = 12
                lbl.TextStrokeTransparency = 0.35
                lbl.TextColor3 = color
                lbl.Text = text
                lbl.Parent = bb

                local hl = nil
                if target:IsA("Model") then
                    hl = Instance.new("Highlight")
                    hl.Adornee = target
                    hl.FillColor = color
                    hl.FillTransparency = 0.72
                    hl.OutlineColor = color
                    hl.OutlineTransparency = 0.15
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.Parent = ESPFolder
                end
                ActiveESPMap[target] = {Billboard = bb, Label = lbl, Highlight = hl}
            else
                record.Billboard.Adornee = adorneePart
                record.Label.Text = text
                record.Label.TextColor3 = color
            end
        end

        local function updateESPSystem()
            local _, hrp = getChar()
            if not hrp then return end
            local validTargets = {}

            if BF.ESPPlayer then
                for _, plr in ipairs(V3_Players:GetPlayers()) do
                    if plr ~= V3_LocalPlayer and plr.Character then
                        local pHrp = plr.Character:FindFirstChild("HumanoidRootPart")
                        local pHum = plr.Character:FindFirstChildOfClass("Humanoid")
                        if pHrp and pHum and pHum.Health > 0 then
                            validTargets[plr.Character] = true
                            local dist = math.floor((pHrp.Position - hrp.Position).Magnitude)
                            upsertESP(plr.Character, pHrp, string.format("%s [%d HP | %dm]", plr.Name, math.floor(pHum.Health), dist), Color3.fromRGB(255, 95, 95))
                        end
                    end
                end
            end

            if BF.ESPFruit then
                for _, obj in ipairs(V3_Workspace:GetChildren()) do
                    local low = string.lower(obj.Name)
                    if (obj:IsA("Tool") or obj:IsA("Model")) and (string.find(low, "fruit", 1, true) or obj:FindFirstChild("Fruit")) then
                        local handle = obj:FindFirstChild("Handle") or obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
                        if handle then
                            validTargets[obj] = true
                            local dist = math.floor((handle.Position - hrp.Position).Magnitude)
                            upsertESP(obj, handle, string.format("🍎 %s [%dm]", obj.Name, dist), Color3.fromRGB(255, 210, 75))
                        end
                    end
                end
            end

            if BF.ESPIsland then
                local mapFolder = V3_Workspace:FindFirstChild("Map")
                if mapFolder then
                    for _, loc in ipairs(mapFolder:GetChildren()) do
                        local part = loc.PrimaryPart or loc:FindFirstChildWhichIsA("BasePart", true)
                        if part then
                            validTargets[loc] = true
                            local dist = math.floor((part.Position - hrp.Position).Magnitude)
                            local lowLoc = string.lower(loc.Name)
                            local isSpecial = string.find(lowLoc, "mirage") or string.find(lowLoc, "kitsune") or string.find(lowLoc, "tiki")
                            local col = isSpecial and Color3.fromRGB(110, 245, 255) or Color3.fromRGB(145, 235, 165)
                            upsertESP(loc, part, string.format("🏝 %s [%dm]", loc.Name, dist), col)
                        end
                    end
                end
            end

            for target, _ in pairs(ActiveESPMap) do
                if not validTargets[target] or not target.Parent then removeESP(target) end
            end
        end

        local function clearMobBringConstraint(mob)
            if not mob then return end
            local hrp = mob:FindFirstChild("HumanoidRootPart")
            local weld = hrp and hrp:FindFirstChild("NiceBringWeld")
            if weld then weld:Destroy() end
        end

        local function getLivingMobsInRadius(originPos, maxRadius, nameFilter)
            local folder = V3_Workspace:FindFirstChild("Enemies")
            if not folder then return {} end
            local needle = nameFilter and string.lower(nameFilter) or nil
            local list = {}
            for _, m in ipairs(folder:GetChildren()) do
                if isValidLivingMob(m) then
                    local matchName = (not needle) or (m.Name == nameFilter or string.find(string.lower(m.Name), needle, 1, true) ~= nil)
                    if matchName then
                        local hrp = m:FindFirstChild("HumanoidRootPart")
                        local dist = (hrp.Position - originPos).Magnitude
                        if dist <= maxRadius then
                            table.insert(list, {Model = m, HRP = hrp, Dist = dist})
                        end
                    else
                        clearMobBringConstraint(m)
                    end
                else
                    clearMobBringConstraint(m)
                end
            end
            table.sort(list, function(a, b) return a.Dist < b.Dist end)
            return list
        end

        local function expandHitboxes(enemyName)
            local folder = V3_Workspace:FindFirstChild("Enemies")
            if not folder then return end
            local needle = enemyName and string.lower(enemyName) or nil
            for _, m in ipairs(folder:GetChildren()) do
                if isValidLivingMob(m) and (not needle or m.Name == enemyName or string.find(string.lower(m.Name), needle, 1, true)) then
                    local hrp = m:FindFirstChild("HumanoidRootPart")
                    if hrp then
                        if not originalHitbox[hrp] then
                            originalHitbox[hrp] = {
                                Size = hrp.Size,
                                Transparency = hrp.Transparency,
                                CanCollide = hrp.CanCollide,
                            }
                        end
                        hrp.Size = Vector3.new(BF.HitboxSize, BF.HitboxSize, BF.HitboxSize)
                        hrp.Transparency = 0.85
                        hrp.CanCollide = false
                    end
                end
            end
        end

        local function restoreHitboxes()
            for part, data in pairs(originalHitbox) do
                pcall(function()
                    part.Size = data.Size
                    part.Transparency = data.Transparency
                    part.CanCollide = data.CanCollide
                end)
            end
            table.clear(originalHitbox)
        end

        local function bringMobsCluster(anchorPos, nameFilter, minCount)
            if not BF.BringMob then return end
            local mobs = getLivingMobsInRadius(anchorPos, BF.BringRadius, nameFilter)
            if #mobs < (minCount or 4) then return end

            pcall(function()
                if sethiddenproperty and V3_LocalPlayer then
                    sethiddenproperty(V3_LocalPlayer, "SimulationRadius", math.huge)
                end
            end)

            for _, entry in ipairs(mobs) do
                local hrp = entry.HRP
                local hum = entry.Model:FindFirstChildOfClass("Humanoid")
                if hrp and hum and hum.Health > 0 then
                    hrp.CanCollide = false
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hrp.CFrame = CFrame.new(anchorPos)
                    hum.WalkSpeed = 0
                    hum.JumpPower = 0
                    if not hrp:FindFirstChild("NiceBringWeld") then
                        local bv = Instance.new("BodyVelocity")
                        bv.Name = "NiceBringWeld"
                        bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
                        bv.Velocity = Vector3.zero
                        bv.Parent = hrp
                    end
                end
            end
        end

        local function getLevel()
            if not V3_LocalPlayer then return 1 end
            local ok, lv = pcall(function()
                local data = V3_LocalPlayer:FindFirstChild("Data")
                if data and data:FindFirstChild("Level") then return data.Level.Value end
                local ls = V3_LocalPlayer:FindFirstChild("leaderstats")
                if ls and ls:FindFirstChild("Level") then return ls.Level.Value end
                return nil
            end)
            return (ok and tonumber(lv)) or 1
        end

        local function pickQuestByLevel(level)
            local chosen = QUESTS[1]
            for _, q in ipairs(QUESTS) do
                if level >= q.MinLevel then chosen = q end
            end
            return chosen
        end

        local function getQuestFrame()
            local mainGui = V3_PlayerGui and V3_PlayerGui:FindFirstChild("Main")
            return mainGui and mainGui:FindFirstChild("Quest")
        end

        local function isQuestUiShowing()
            local ok, vis = pcall(function()
                local qf = getQuestFrame()
                return qf ~= nil and qf.Visible == true
            end)
            return ok and vis
        end

        local function readQuestProgressFromUI()
            local ok, cur, total = pcall(function()
                local qf = getQuestFrame()
                if not qf or not qf.Visible then return nil, nil end
                for _, obj in ipairs(qf:GetDescendants()) do
                    if obj:IsA("TextLabel") and obj.Text ~= "" then
                        local a, b = string.match(obj.Text, "(%d+)%s*/%s*(%d+)")
                        local numA, numB = tonumber(a), tonumber(b)
                        if numA and numB and numB > 0 and numB <= 50 then return numA, numB end
                    end
                end
                return nil, nil
            end)
            return ok and cur or nil, ok and total or nil
        end

        local function isQuestCompleted(quest)
            if not FarmState.HasQuest then return false end
            local uiVisible = isQuestUiShowing()
            if uiVisible then FarmState.SawQuestUi = true end
            local cur, total = readQuestProgressFromUI()
            if cur and total and cur >= total then return true end
            if FarmState.KillsInQuest >= ((quest and quest.Count) or 5) then return true end
            return FarmState.SawQuestUi and not uiVisible and (os.clock() - FarmState.QuestStartedAt > 1.5)
        end

        local function hasBusoActive(char)
            if not char then return false end
            if char:FindFirstChild("HasBuso") then return true end
            for _, obj in ipairs(char:GetChildren()) do
                if string.find(string.lower(obj.Name), "buso") then return true end
            end
            return false
        end

        local function ensureAutoHaki()
            if not BF.AutoHaki then return end
            local now = os.clock()
            if now - FarmState.LastHakiCheck < 1.2 then return end
            FarmState.LastHakiCheck = now
            local char = V3_LocalPlayer and V3_LocalPlayer.Character
            if char and not hasBusoActive(char) then invokeCommF("Buso") end
        end

        local function findNpc(quest)
            local folder = V3_Workspace:FindFirstChild("NPCs") or V3_Workspace
            if not quest.Npc then return nil end
            local exact = folder:FindFirstChild(quest.Npc, true)
            if exact and exact:IsA("Model") and exact:FindFirstChild("HumanoidRootPart") then return exact end
            local needle = string.lower(quest.Npc)
            for _, obj in ipairs(folder:GetDescendants()) do
                if obj:IsA("Model") and obj:FindFirstChild("HumanoidRootPart") and string.find(string.lower(obj.Name), needle, 1, true) then
                    return obj
                end
            end
            return nil
        end

        local function getNpcPos(quest)
            local npc = findNpc(quest)
            if npc and npc.Parent then
                local hrp = npc:FindFirstChild("HumanoidRootPart")
                if hrp then return (hrp.CFrame * CFrame.new(0, 0, 5)).Position end
                return (npc:GetPivot() * CFrame.new(0, 0, 5)).Position
            end
            return quest.IslandPos
        end

        local function findEnemy(name, fromPos)
            local list = getLivingMobsInRadius(fromPos, math.huge, name)
            return list[1] and list[1].Model or nil
        end

        local function EquipBestWeapon(toolType)
            local char, _, hum = getChar()
            local bp = V3_LocalPlayer and V3_LocalPlayer:FindFirstChild("Backpack")
            if not char or not hum or not bp then return end
            local equipped = char:FindFirstChildOfClass("Tool")
            if equipped and (not toolType or equipped.ToolTip == toolType) then return end
            for _, tool in ipairs(bp:GetChildren()) do
                if tool:IsA("Tool") and (not toolType or tool.ToolTip == toolType) then
                    pcall(function() hum:EquipTool(tool) end)
                    break
                end
            end
        end

        local function getCombatOffset(ehrp)
            local extraY = (BF.AttackRangeMode == "Xa") and 10 or 0
            return ehrp.Position + Vector3.new(0, BF.FarmDistance + extraY, 0)
        end

        local function triggerBatchAttack(mobEntries)
            if not mobEntries or #mobEntries == 0 then return end
            local hitTargets, primaryHRP = {}, nil
            for i = 1, math.min(2, #mobEntries) do
                local entry = mobEntries[i]
                if entry and isValidLivingMob(entry.Model) then
                    if not primaryHRP then primaryHRP = entry.HRP end
                    table.insert(hitTargets, {entry.Model, entry.HRP})
                end
            end
            if not primaryHRP or #hitTargets == 0 then return end

            local modules = V3_ReplicatedStorage:FindFirstChild("Modules")
            local net = modules and modules:FindFirstChild("Net")
            if net then
                local regAtk = net:FindFirstChild("RE/RegisterAttack")
                local regHit = net:FindFirstChild("RE/RegisterHit")
                if regAtk and regAtk:IsA("RemoteEvent") then pcall(function() regAtk:FireServer(0) end) end
                if regHit and regHit:IsA("RemoteEvent") then pcall(function() regHit:FireServer(primaryHRP, hitTargets) end) end
            end

            local tool = V3_LocalPlayer and V3_LocalPlayer.Character and V3_LocalPlayer.Character:FindFirstChildOfClass("Tool")
            if tool then pcall(function() tool:Activate() end) end
        end

        local function noclip()
            local char = V3_LocalPlayer and V3_LocalPlayer.Character
            if not char then return end
            for _, part in ipairs(char:GetChildren()) do
                if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false end
            end
        end

        local function clearFlyMovers(part)
            if not part then return end
            local bv = part:FindFirstChild("NiceGames_BV")
            if bv then bv:Destroy() end
            local bg = part:FindFirstChild("NiceGames_BG")
            if bg then bg:Destroy() end
        end

        local function stopFlying()
            FarmState.TargetPos = nil
            local char = V3_LocalPlayer and V3_LocalPlayer.Character
            if char then
                clearFlyMovers(char:FindFirstChild("HumanoidRootPart"))
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum then hum.PlatformStand = false end
            end
        end

        local function applyFlightPhysics(moverPart, targetPos, speedCap)
            if not moverPart or not targetPos then return end
            local bv = moverPart:FindFirstChild("NiceGames_BV")
            if not bv then
                bv = Instance.new("BodyVelocity")
                bv.Name = "NiceGames_BV"
                bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
                bv.P = 15000
                bv.Parent = moverPart
            end
            local bg = moverPart:FindFirstChild("NiceGames_BG")
            if not bg then
                bg = Instance.new("BodyGyro")
                bg.Name = "NiceGames_BG"
                bg.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
                bg.P = 22000
                bg.D = 1200
                bg.Parent = moverPart
            end

            local delta = targetPos - moverPart.Position
            local dist = delta.Magnitude
            bv.Velocity = (dist <= 3) and Vector3.zero or (delta.Unit * math.min(speedCap, math.max(25, dist * 14)))

            local flat = Vector3.new(delta.X, 0, delta.Z)
            if flat.Magnitude > 0.5 then
                bg.CFrame = CFrame.lookAt(moverPart.Position, moverPart.Position + flat.Unit, Vector3.yAxis)
            end
        end

        local function findBoatDealerPos()
            local npcs = V3_Workspace:FindFirstChild("NPCs") or V3_Workspace
            local bestPos, bestDist = TIKI_DOCK_POS, math.huge
            for _, obj in ipairs(npcs:GetDescendants()) do
                if obj:IsA("Model") and obj:FindFirstChild("HumanoidRootPart") then
                    local low = string.lower(obj.Name)
                    if string.find(low, "boat dealer", 1, true) or string.find(low, "luxury boat", 1, true) then
                        local hrp = obj:FindFirstChild("HumanoidRootPart")
                        local d = (hrp.Position - TIKI_DOCK_POS).Magnitude
                        if d < bestDist then
                            bestDist = d
                            bestPos = (hrp.CFrame * CFrame.new(0, 0, 5)).Position
                        end
                    end
                end
            end
            return bestPos
        end

        local function isBoatModel(model)
            if not model or not model:IsA("Model") then return false end
            if V3_LocalPlayer and (model == V3_LocalPlayer.Character or V3_Players:GetPlayerFromCharacter(model)) then return false end
            if model:FindFirstChildOfClass("Humanoid") then return false end
            return model:FindFirstChildWhichIsA("VehicleSeat", true) ~= nil
        end

        local function getSeatedBoat()
            local _, _, hum = getChar()
            if not hum or not hum.SeatPart or not hum.SeatPart:IsA("VehicleSeat") then return nil, nil end
            return hum.SeatPart:FindFirstAncestorOfClass("Model"), hum.SeatPart
        end

        local function findNearestBoatSeat(fromPos, maxDist)
            local limit = maxDist or 260
            local bestModel, bestSeat, bestDist = nil, nil, math.huge
            local visited = {}
            local hum = V3_LocalPlayer and V3_LocalPlayer.Character and V3_LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

            for _, rootObj in ipairs({V3_Workspace:FindFirstChild("Boats"), V3_Workspace}) do
                if rootObj then
                    for _, seat in ipairs(rootObj:GetDescendants()) do
                        if seat:IsA("VehicleSeat") then
                            local boatModel = seat:FindFirstAncestorOfClass("Model")
                            if boatModel and not visited[boatModel] and isBoatModel(boatModel) then
                                visited[boatModel] = true
                                if not seat.Occupant or seat.Occupant == hum then
                                    local ownerVal = boatModel:FindFirstChild("Owner")
                                    local isMine = (ownerVal and V3_LocalPlayer and tostring(ownerVal.Value) == V3_LocalPlayer.Name)
                                    local d = (seat.Position - fromPos).Magnitude
                                    if isMine and d <= 450 then return boatModel, seat end
                                    if d < bestDist and d <= limit then
                                        bestDist = d
                                        bestModel = boatModel
                                        bestSeat = seat
                                    end
                                end
                            end
                        end
                    end
                end
            end
            return bestModel, bestSeat
        end

        local function findActiveSeaEventTarget(fromPos)
            local seaBeasts = V3_Workspace:FindFirstChild("SeaBeasts")
            if seaBeasts then
                local bestSB, bestDist = nil, math.huge
                for _, sb in ipairs(seaBeasts:GetChildren()) do
                    if sb:IsA("Model") then
                        local part = sb.PrimaryPart or sb:FindFirstChild("HumanoidRootPart") or sb:FindFirstChildWhichIsA("BasePart", true)
                        local hum = sb:FindFirstChildOfClass("Humanoid")
                        if part and (not hum or hum.Health > 0) then
                            local d = (part.Position - fromPos).Magnitude
                            if d < bestDist then
                                bestDist = d
                                bestSB = part
                            end
                        end
                    end
                end
                if bestSB then return bestSB, "SeaBeast" end
            end

            local enemies = V3_Workspace:FindFirstChild("Enemies")
            if enemies then
                local seaKeywords = {"terror shark", "piranha", "shark", "fish crew", "ghost ship", "haunted crew"}
                local bestMob, bestDist = nil, math.huge
                for _, m in ipairs(enemies:GetChildren()) do
                    if isValidLivingMob(m) then
                        local low = string.lower(m.Name)
                        for _, kw in ipairs(seaKeywords) do
                            if string.find(low, kw, 1, true) then
                                local hrp = m:FindFirstChild("HumanoidRootPart")
                                local d = (hrp.Position - fromPos).Magnitude
                                if d < bestDist then
                                    bestDist = d
                                    bestMob = hrp
                                end
                                break
                            end
                        end
                    end
                end
                if bestMob then return bestMob, "SeaMob" end
            end
            return nil, nil
        end

        local function stopBoatPhysics(boatModel, seat)
            if seat then
                seat.Disabled = false
                seat.Throttle = 0
                seat.Steer = 0
                clearFlyMovers(seat)
            end
            if boatModel and boatModel.PrimaryPart then clearFlyMovers(boatModel.PrimaryPart) end
        end

        local function steerBoatToTarget(boatModel, seat, targetPos, speedCap)
            if not seat or not targetPos then return end
            seat.Disabled = false
            local delta = targetPos - seat.Position
            local flatDelta = Vector3.new(delta.X, 0, delta.Z)
            local dist = flatDelta.Magnitude

            if dist <= 35 then
                seat.Throttle = 0
                seat.Steer = 0
                clearFlyMovers(seat)
                seat.AssemblyLinearVelocity = Vector3.zero
                return
            end

            local dir = flatDelta.Unit
            seat.CFrame = seat.CFrame:Lerp(CFrame.lookAt(seat.Position, seat.Position + dir, Vector3.yAxis), 0.25)
            local vel = dir * math.min(speedCap, math.max(90, dist * 4))
            seat.AssemblyLinearVelocity = Vector3.new(vel.X, 0, vel.Z)
            seat.Throttle = 1
            seat.Steer = math.clamp(seat.CFrame.RightVector:Dot(dir) * 2, -1, 1)

            local bv = seat:FindFirstChild("NiceGames_BV")
            if not bv then
                bv = Instance.new("BodyVelocity")
                bv.Name = "NiceGames_BV"
                bv.MaxForce = Vector3.new(9e6, 0, 9e6)
                bv.Parent = seat
            end
            bv.Velocity = Vector3.new(vel.X, 0, vel.Z)
        end

        local function runSeaEventStep()
            local _, hrp, hum = getChar()
            if not hrp or not hum then return end
            ensureAutoHaki()
            local dealerPos = findBoatDealerPos()

            local seaTargetPart = findActiveSeaEventTarget(hrp.Position)
            if seaTargetPart then
                SeaState.Stage = "HuntSeaBeast"
                if hum.Sit then hum.Sit = false end
                FarmState.TargetPos = seaTargetPart.Position + Vector3.new(0, 32, 0)
                EquipBestWeapon("Melee")
                local parentModel = seaTargetPart:FindFirstAncestorOfClass("Model")
                if parentModel then triggerBatchAttack({{Model = parentModel, HRP = seaTargetPart, Dist = 0}}) end
                return
            end

            local seatedBoat, vehicleSeat = getSeatedBoat()
            if seatedBoat and vehicleSeat then
                FarmState.TargetPos = nil
                clearFlyMovers(hrp)
                hum.PlatformStand = false
                if SeaState.Stage ~= "SailToSeaZone" or not SeaState.SeaTargetPos or not SeaState.LockedDir then
                    SeaState.Stage = "SailToSeaZone"
                    local fromDock = Vector3.new(vehicleSeat.Position.X - dealerPos.X, 0, vehicleSeat.Position.Z - dealerPos.Z)
                    if fromDock.Magnitude > 8 then
                        SeaState.LockedDir = fromDock.Unit
                    else
                        local boatLook = Vector3.new(vehicleSeat.CFrame.LookVector.X, 0, vehicleSeat.CFrame.LookVector.Z)
                        SeaState.LockedDir = (boatLook.Magnitude > 0.1) and boatLook.Unit or Vector3.new(0, 0, -1)
                    end
                    SeaState.SeaTargetPos = Vector3.new(
                        vehicleSeat.Position.X + SeaState.LockedDir.X * SEA_HUNT_DISTANCE,
                        vehicleSeat.Position.Y,
                        vehicleSeat.Position.Z + SeaState.LockedDir.Z * SEA_HUNT_DISTANCE
                    )
                end
                steerBoatToTarget(seatedBoat, vehicleSeat, SeaState.SeaTargetPos, BF.BoatSpeed)
                return
            end

            local nearbyBoat, nearbySeat = findNearestBoatSeat(dealerPos, 240)
            if nearbyBoat and nearbySeat then
                SeaState.Stage = "SitInBoat"
                if flatDist(hrp.Position, nearbySeat.Position) > 8 then
                    FarmState.TargetPos = nearbySeat.Position + Vector3.new(0, 3, 0)
                else
                    FarmState.TargetPos = nil
                    clearFlyMovers(hrp)
                    hum.PlatformStand = false
                    nearbySeat.Disabled = false
                    hrp.CFrame = nearbySeat.CFrame + Vector3.new(0, 1.5, 0)
                    pcall(function() nearbySeat:Sit(hum) end)
                end
                return
            end

            local distToDealer = flatDist(hrp.Position, dealerPos)
            if distToDealer > 16 then
                SeaState.Stage = "FlyToDock"
                SeaState.SeaTargetPos = nil
                SeaState.LockedDir = nil
                FarmState.TargetPos = (distToDealer > 55)
                    and Vector3.new(dealerPos.X, math.max(dealerPos.Y + 18, hrp.Position.Y), dealerPos.Z)
                    or (dealerPos + Vector3.new(0, 2, 0))
                return
            end

            SeaState.Stage = "BuyBoat"
            FarmState.TargetPos = nil
            clearFlyMovers(hrp)
            hum.PlatformStand = false
            if os.clock() - SeaState.LastBuyAttempt >= 2.0 then
                SeaState.LastBuyAttempt = os.clock()
                invokeCommF("BuyBoat", BF.SelectedBoat)
            end
        end

        local function runAutoRaidStep()
            local _, hrp = getChar()
            if not hrp then return end
            ensureAutoHaki()
            local islandPos, _, activeMob, activeMobHRP = findActualRaidIslandTarget(hrp.Position)

            if activeMob and activeMobHRP and isValidLivingMob(activeMob) then
                FarmState.TargetPos = activeMobHRP.Position + Vector3.new(0, BF.FarmDistance, 0)
                bringMobsCluster(activeMobHRP.Position, nil, 4)
                expandHitboxes(activeMob.Name)
                EquipBestWeapon(BF.AutoMasteryFruit and "Blox Fruit" or (BF.AutoMasterySword and "Sword" or "Melee"))
                if BF.FastAttack then
                    local nearby = getLivingMobsInRadius(activeMobHRP.Position, 55, nil)
                    if #nearby == 0 then nearby = {{Model = activeMob, HRP = activeMobHRP, Dist = 0}} end
                    triggerBatchAttack(nearby)
                end
                return
            end

            FarmState.TargetPos = (flatDist(hrp.Position, islandPos) > 25)
                and Vector3.new(islandPos.X, math.max(islandPos.Y + 10, hrp.Position.Y), islandPos.Z)
                or islandPos
        end

        local function acceptQuest(quest)
            local npcPos = getNpcPos(quest)
            local _, hrp = getChar()
            if not hrp then return false end
            if flatDist(hrp.Position, npcPos) > 10 then
                FarmState.TargetPos = (flatDist(hrp.Position, npcPos) > 40)
                    and Vector3.new(npcPos.X, math.max(npcPos.Y + 20, hrp.Position.Y), npcPos.Z)
                    or npcPos
                return false
            end

            FarmState.TargetPos = npcPos
            invokeCommF("StartQuest", quest.Quest, quest.QLevel)
            task.wait(0.35)
            FarmState.ActiveQuest = quest
            FarmState.HasQuest = true
            FarmState.SawQuestUi = isQuestUiShowing()
            FarmState.KillsInQuest = 0
            FarmState.QuestStartedAt = os.clock()
            return true
        end

        local function resolveLevelQuestSameIsland(levelQuest, hrp)
            if not FarmState.ActiveQuest or FarmState.ActiveQuest.Quest == levelQuest.Quest or FarmState.ActiveQuest.Island ~= levelQuest.Island then
                FarmState.WaitingNewMobSince = nil
                FarmState.AllowFallbackOldQuest = false
                return levelQuest
            end
            if findEnemy(levelQuest.Enemy, hrp.Position) then
                FarmState.WaitingNewMobSince = nil
                FarmState.AllowFallbackOldQuest = false
                if FarmState.HasQuest then
                    invokeCommF("AbandonQuest")
                    FarmState.HasQuest = false
                    FarmState.SawQuestUi = false
                    FarmState.KillsInQuest = 0
                end
                return levelQuest
            end
            if not FarmState.WaitingNewMobSince then FarmState.WaitingNewMobSince = os.clock() end
            if (os.clock() - FarmState.WaitingNewMobSince) >= 12 then FarmState.AllowFallbackOldQuest = true end
            return FarmState.AllowFallbackOldQuest and FarmState.ActiveQuest or levelQuest
        end

        local function fightSingleMob(enemy, useQuestCheck, quest)
            local lastAttack, lastHitbox = 0, 0
            local deadline = os.clock() + 45
            local countedKill = false

            while BF.AutoFarmEnabled and enemy.Parent and os.clock() < deadline do
                if useQuestCheck and BF.AutoQuest and quest and isQuestCompleted(quest) then break end
                local _, hrp, hum = getChar()
                local ehum = enemy:FindFirstChildOfClass("Humanoid")
                local ehrp = enemy:FindFirstChild("HumanoidRootPart")
                if not hrp or not hum or not ehum or not ehrp then break end
                if ehum.Health <= 0 then
                    if not countedKill then
                        countedKill = true
                        FarmState.KillsInQuest += 1
                    end
                    break
                end

                FarmState.TargetPos = getCombatOffset(ehrp)
                local now = os.clock()
                ensureAutoHaki()
                bringMobsCluster(ehrp.Position, enemy.Name, 4)

                if now - lastHitbox >= 0.4 then
                    lastHitbox = now
                    expandHitboxes(enemy.Name)
                end

                if now - lastAttack >= 0.14 then
                    lastAttack = now
                    EquipBestWeapon(BF.AutoMasteryFruit and "Blox Fruit" or (BF.AutoMasterySword and "Sword" or "Melee"))
                    if BF.FastAttack then
                        local nearby = getLivingMobsInRadius(ehrp.Position, 45, enemy.Name)
                        if #nearby == 0 then nearby = {{Model = enemy, HRP = ehrp, Dist = 0}} end
                        triggerBatchAttack(nearby)
                    end
                end
                task.wait(0.05)
            end
        end

        local function farmLevelStep(hrp)
            ensureAutoHaki()
            local levelQuest = pickQuestByLevel(getLevel())

            if BF.AutoQuest and FarmState.HasQuest and isQuestCompleted(FarmState.ActiveQuest) then
                FarmState.ActiveQuest = nil
                FarmState.HasQuest = false
                FarmState.SawQuestUi = false
                FarmState.KillsInQuest = 0
                FarmState.WaitingNewMobSince = nil
                FarmState.AllowFallbackOldQuest = false
                task.wait(0.25)
                return
            end

            local desiredQuest = resolveLevelQuestSameIsland(levelQuest, hrp)
            if desiredQuest.Quest ~= (FarmState.ActiveQuest and FarmState.ActiveQuest.Quest or "") then
                local newMob = findEnemy(desiredQuest.Enemy, hrp.Position)
                if not newMob and not FarmState.AllowFallbackOldQuest then
                    local mobWaitPos = desiredQuest.MobPos + Vector3.new(0, BF.FarmDistance, 0)
                    FarmState.TargetPos = (flatDist(hrp.Position, mobWaitPos) > 25)
                        and Vector3.new(mobWaitPos.X, math.max(mobWaitPos.Y + 12, hrp.Position.Y), mobWaitPos.Z)
                        or mobWaitPos
                    return
                end
                if BF.AutoQuest then
                    acceptQuest(desiredQuest)
                    return
                end
            end

            if BF.AutoQuest and not FarmState.HasQuest then
                acceptQuest(desiredQuest)
                return
            end

            local targetQuest = FarmState.ActiveQuest or desiredQuest
            local enemy = findEnemy(targetQuest.Enemy, hrp.Position)
            if not enemy then
                local mobHover = targetQuest.MobPos + Vector3.new(0, BF.FarmDistance, 0)
                FarmState.TargetPos = (flatDist(hrp.Position, mobHover) > 30)
                    and Vector3.new(mobHover.X, math.max(mobHover.Y + 12, hrp.Position.Y), mobHover.Z)
                    or mobHover
                return
            end
            fightSingleMob(enemy, true, targetQuest)
        end

        local function farmSpecialStep(hrp, mode)
            ensureAutoHaki()
            local keywords, fallbackPos
            if mode == "Xương" then
                keywords = {"skeleton", "demonic soul", "posessed", "living zombie", "reborn"}
                fallbackPos = BONE_FARM_POS
            elseif mode == "Elite Hunter" then
                keywords = {"diablo", "deandre", "urban"}
                fallbackPos = hrp.Position
            else
                keywords = {"cake prince", "dough king", "katakuri", "cookie", "baking", "chocolate", "candy"}
                fallbackPos = KATAKURI_FARM_POS
            end

            local targetMob = findSpecialMobByKeywords(keywords, hrp.Position)
            if not targetMob then
                if mode == "Elite Hunter" then
                    FarmState.TargetPos = nil
                    return
                end
                local hover = fallbackPos + Vector3.new(0, BF.FarmDistance, 0)
                FarmState.TargetPos = (flatDist(hrp.Position, hover) > 30)
                    and Vector3.new(hover.X, math.max(hover.Y + 15, hrp.Position.Y), hover.Z)
                    or hover
                return
            end
            fightSingleMob(targetMob, false, nil)
        end

        local function farmStep()
            local _, hrp, hum = getChar()
            if not hrp or not hum then
                FarmState.TargetPos = nil
                task.wait(0.5)
                return
            end
            if BF.FarmMode == "Xương" or BF.FarmMode == "Katakuri" or BF.FarmMode == "Elite Hunter" then
                farmSpecialStep(hrp, BF.FarmMode)
            else
                farmLevelStep(hrp)
            end
        end

        local function hasAnyRaceV4AutoActive()
            return BF.V4_AutoMirage or BF.V4_AutoMoon or BF.V4_AutoTrial or BF.V4_AutoGear
        end

        local renderConn
        renderConn = V3_RunService.RenderStepped:Connect(function()
            if not ScreenGui or not ScreenGui.Parent then
                if renderConn then renderConn:Disconnect() end
                return
            end
            pcall(updatePvPVisualsPerFrame)

            local char, hrp, hum = getChar()
            if not char or not hrp or not hum then return end
            if not BF.AutoFarmEnabled and not BF.AutoChest and not BF.AutoSeaEvent and not BF.AutoRaid and not hasAnyRaceV4AutoActive() then return end

            local target = FarmState.TargetPos
            if not target then
                clearFlyMovers(hrp)
                hum.PlatformStand = false
                return
            end

            noclip()
            hum.PlatformStand = true
            applyFlightPhysics(hrp, target, BF.FlySpeed)
        end)

        task.spawn(function()
            while ScreenGui and ScreenGui.Parent and task.wait(0.35) do
                if BF.ESPPlayer or BF.ESPFruit or BF.ESPIsland then
                    pcall(updateESPSystem)
                elseif next(ActiveESPMap) ~= nil then
                    clearAllESP()
                end
            end
        end)

        task.spawn(function()
            while ScreenGui and ScreenGui.Parent and task.wait(0.14) do
                local char, root, hum = getChar()
                if char and hum and hum.Health > 0 and root then
                    ensureAutoHaki()

                    if (BF.HopLowPlayers or BF.HopKatakuri or BF.HopRipIndra) and (os.clock() - HopState.LastScanTime >= 4.0) then
                        HopState.LastScanTime = os.clock()
                        if BF.HopKatakuri and findServerKatakuri() then
                            Notify(L("hub_name"), L("hop_found_boss", "Katakuri"))
                        elseif BF.HopRipIndra and findServerRipIndra() then
                            Notify(L("hub_name"), L("hop_found_boss", "Rip_indra"))
                        else
                            Notify(L("hub_name"), L("hop_scanning"))
                            if not hopToServer(BF.HopLowPlayers == true) then
                                Notify(L("hub_name"), L("hop_no_match"))
                            end
                        end
                    end

                    if BF.PvP_POV then
                        local povTargets = getPlayersInsidePOV()
                        if #povTargets > 0 then triggerPvPAttackOnTargets(povTargets) end
                    elseif BF.PvP_Aimlock then
                        local lockPlr = pickAimlockPlayer()
                        local tHrp = lockPlr and lockPlr.Character and lockPlr.Character:FindFirstChild("HumanoidRootPart")
                        if tHrp then triggerPvPAttackOnTargets({{Player = lockPlr, Character = lockPlr.Character, HRP = tHrp}}) end
                    end

                    if BF.AutoRaid then
                        pcall(runAutoRaidStep)
                    elseif BF.AutoSeaEvent then
                        pcall(runSeaEventStep)
                    elseif BF.AutoChest then
                        local chestObj, chestPart, dist = findNearestChest(root.Position)
                        if chestObj and chestPart then
                            if dist > 22 then
                                FarmState.TargetPos = chestPart.Position + Vector3.new(0, 4, 0)
                            else
                                FarmState.TargetPos = chestPart.Position
                                collectChest(chestObj, chestPart)
                            end
                        else
                            FarmState.TargetPos = nil
                        end
                    elseif hasAnyRaceV4AutoActive() then
                        pcall(runRaceV4Step)
                    elseif BF.AutoFarmEnabled then
                        pcall(farmStep)
                    elseif BF.KillAura then
                        local mobsInRange = getLivingMobsInRadius(root.Position, BF.KillAuraRange, nil)
                        if #mobsInRange > 0 then
                            bringMobsCluster(root.Position + (root.CFrame.LookVector * 6), nil, 4)
                            expandHitboxes(nil)
                            EquipBestWeapon(BF.AutoMasteryFruit and "Blox Fruit" or (BF.AutoMasterySword and "Sword" or "Melee"))
                            local batch = {}
                            local count = #mobsInRange
                            local idx1 = ((FarmState.AuraCycleIndex - 1) % count) + 1
                            table.insert(batch, mobsInRange[idx1])
                            if count >= 2 then table.insert(batch, mobsInRange[(idx1 % count) + 1]) end
                            FarmState.AuraCycleIndex = (idx1 % count) + 1
                            triggerBatchAttack(batch)
                        end
                    elseif BF.AutoBoss or BF.AutoMasteryFruit or BF.AutoMasterySword then
                        local mobs = getLivingMobsInRadius(root.Position, math.huge, nil)
                        local nearest = mobs[1]
                        if nearest and nearest.HRP then
                            local tRoot = nearest.HRP
                            root.CFrame = tRoot.CFrame * CFrame.new(0, BF.FarmDistance, 0) * CFrame.Angles(math.rad(-90), 0, 0)
                            bringMobsCluster(tRoot.Position, nearest.Model.Name, 4)
                            expandHitboxes(nearest.Model.Name)
                            EquipBestWeapon(BF.AutoMasteryFruit and "Blox Fruit" or (BF.AutoMasterySword and "Sword" or "Melee"))
                            if BF.FastAttack then triggerBatchAttack(mobs) end
                        end
                    end

                    local statList = {
                        {BF.AutoMelee, "Melee"},
                        {BF.AutoDefense, "Defense"},
                        {BF.AutoSword, "Sword"},
                        {BF.AutoGun, "Gun"},
                        {BF.AutoFruitStat, "Demon Fruit"}
                    }
                    for _, s in ipairs(statList) do
                        if s[1] then invokeCommF("AddPoint", s[2], 1) end
                    end
                end
            end
        end)

        local hbConn
        hbConn = V3_RunService.Heartbeat:Connect(function()
            if not ScreenGui or not ScreenGui.Parent then
                if hbConn then hbConn:Disconnect() end
                return
            end
            local hum = V3_LocalPlayer and V3_LocalPlayer.Character and V3_LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 and not BF.AutoFarmEnabled and not BF.AutoChest and not BF.AutoSeaEvent and not BF.AutoRaid and not hasAnyRaceV4AutoActive() then
                if BF.WalkSpeedVal > 16 then hum.WalkSpeed = BF.WalkSpeedVal end
                if BF.JumpPowerVal > 50 then
                    hum.UseJumpPower = true
                    hum.JumpPower = BF.JumpPowerVal
                end
            end
        end)

        if V3_LocalPlayer then
            V3_LocalPlayer.Idled:Connect(function()
                if not antiAfkEnabled then return end
                pcall(function()
                    V3_VirtualUser:CaptureController()
                    V3_VirtualUser:ClickButton2(Vector2.new())
                end)
            end)
        end

        local Tab1 = CreateTab("tab_autofarm", "⚔")
        local TabPvP = CreateTab("tab_pvp", "🎯")
        local TabSea = CreateTab("tab_sea", "🌊")
        local TabRaceV4 = CreateTab("tab_racev4", "🧬")
        local TabHop = CreateTab("tab_hop", "🌐")
        local TabRaid = CreateTab("tab_raid", "🔥")
        local Tab2 = CreateTab("tab_combat", "⚡")
        local Tab3 = CreateTab("tab_fruit", "🍎")
        local Tab4 = CreateTab("tab_tp", "🧭")
        local Tab5 = CreateTab("tab_vis", "✦")
        local TabSettings = CreateTab("tab_settings", "⚙")

        local ProfileCard = Tab1:PlayerProfileBanner()
        local EliteStatusCard = Tab1:EliteHunterStatusCard()

        task.spawn(function()
            local frameCount = 0
            local lastTick = os.clock()
            local fpsConn
            fpsConn = V3_RunService.RenderStepped:Connect(function()
                if not ScreenGui or not ScreenGui.Parent then
                    if fpsConn then fpsConn:Disconnect() end
                    return
                end
                frameCount += 1
                local now = os.clock()
                if now - lastTick >= 0.5 then
                    local fps = math.floor(frameCount / (now - lastTick) + 0.5)
                    frameCount = 0
                    lastTick = now
                    ProfileCard.SetFPS(fps)
                    ProfileCard.SetSubInfo(L("profile_sub", getModeLocalizedLabel(BF.FarmMode), tostring(getLevel())))
                    EliteStatusCard.SetAvailable(checkEliteHunterAvailable())
                end
            end)
        end)

        Tab1:Section("sec_select_farm")
        Tab1:Dropdown("dd_farm", FARM_MODE_OPTIONS, BF.FarmMode, function(selectedMode)
            BF.FarmMode = selectedMode
            FarmState.WaitingNewMobSince = nil
            FarmState.AllowFallbackOldQuest = false
            ProfileCard.SetSubInfo(L("profile_sub", getModeLocalizedLabel(BF.FarmMode), tostring(getLevel())))
        end)

        Tab1:Toggle("tog_autofarm", false, function(v)
            BF.AutoFarmEnabled = v
            FarmState.WaitingNewMobSince = nil
            FarmState.AllowFallbackOldQuest = false
            if v then
                ensureAutoHaki()
            else
                stopFlying()
                restoreHitboxes()
            end
        end)
        Tab1:Toggle("tog_autoquest", true, function(v) BF.AutoQuest = v end)
        Tab1:Toggle("tog_autoboss", false, function(v) BF.AutoBoss = v end)
        Tab1:Toggle("tog_autochest", false, function(v)
            BF.AutoChest = v
            if not v then stopFlying() end
        end)

        Tab1:Section("sec_mastery_farm")
        Tab1:Toggle("tog_mast_fruit", false, function(v) BF.AutoMasteryFruit = v end)
        Tab1:Toggle("tog_mast_sword", false, function(v) BF.AutoMasterySword = v end)
        Tab1:Toggle("tog_fast_atk", true, function(v) BF.FastAttack = v end)
        Tab1:Toggle("tog_bring_mob", false, function(v) BF.BringMob = v end)
        Tab1:Slider("sld_farm_dist", 5, 45, 12, function(v) BF.FarmDistance = v end)

        TabPvP:Section("sec_pvp_esp")
        TabPvP:Toggle("tog_pvp_esp", false, function(v)
            BF.ESPPlayer = v
            BF.PvP_ESPPlayer = v
            if not v then
                clearPvPVisuals()
                if not BF.ESPFruit and not BF.ESPIsland then clearAllESP() end
            end
        end)

        TabPvP:Section("sec_pvp_aim")
        TabPvP:Toggle("tog_aimlock", false, function(v)
            BF.PvP_Aimlock = v
            if not v then
                FarmState.LockedPvPPlayer = nil
                AimlockRingPart.Parent = nil
            end
        end)
        TabPvP:Toggle("tog_pov", false, function(v)
            BF.PvP_POV = v
            POVCircleGui.Visible = v
        end)
        TabPvP:Slider("sld_pov_rad", 60, 320, 150, function(v)
            BF.PvP_POVRadius = v
            POVCircleGui.Size = UDim2.new(0, v * 2, 0, v * 2)
        end)

        TabSea:Section("sec_sea")
        TabSea:Dropdown("dd_boat", {
            { value = "Guardian", rawLabel = "Guardian" },
            { value = "Beast Hunter", rawLabel = "Beast Hunter" },
            { value = "Lantern", rawLabel = "Lantern" },
            { value = "Miracle", rawLabel = "Miracle" },
            { value = "Brigade", rawLabel = "Brigade" },
        }, BF.SelectedBoat, function(b) BF.SelectedBoat = b end)
        TabSea:Toggle("tog_sea", false, function(v)
            BF.AutoSeaEvent = v
            SeaState.Stage = "FlyToDock"
            SeaState.SeaTargetPos = nil
            SeaState.LockedDir = nil
            if not v then
                stopFlying()
                local b, s = getSeatedBoat()
                stopBoatPhysics(b, s)
            end
        end)
        TabSea:Slider("sld_boat_spd", 120, 450, 280, function(v) BF.BoatSpeed = v end)
        TabSea:Button("btn_tiki_dock", nil, function()
            local _, hrp = getChar()
            if hrp then hrp.CFrame = CFrame.new(TIKI_DOCK_POS + Vector3.new(0, 12, 0)) end
        end)
        TabSea:Button("btn_buy_boat", nil, function() invokeCommF("BuyBoat", BF.SelectedBoat) end)

        TabRaceV4:Section("sec_racev4_auto")
        TabRaceV4:Toggle("tog_v4_mirage", false, function(v)
            BF.V4_AutoMirage = v
            if not v and not hasAnyRaceV4AutoActive() then stopFlying() end
        end)
        TabRaceV4:Toggle("tog_v4_moon", false, function(v) BF.V4_AutoMoon = v end)
        TabRaceV4:Toggle("tog_v4_trial", false, function(v) BF.V4_AutoTrial = v end)
        TabRaceV4:Toggle("tog_v4_gear", false, function(v) BF.V4_AutoGear = v end)

        TabRaceV4:Section("sec_racev4_tp")
        TabRaceV4:Button("btn_v4_temple", nil, function()
            local _, hrp = getChar()
            if hrp then hrp.CFrame = CFrame.new(TEMPLE_OF_TIME_POS + Vector3.new(0, 6, 0)) end
        end)
        TabRaceV4:Button("btn_v4_mirage", nil, function()
            local _, hrp = getChar()
            if hrp then
                local mPos = findMirageIslandPos() or FALLBACK_MIRAGE_POS
                hrp.CFrame = CFrame.new(mPos + Vector3.new(0, 15, 0))
            end
        end)
        TabRaceV4:Button("btn_v4_awaken", nil, function() triggerRaceAwakening() end)

        TabHop:Section("sec_hop")
        TabHop:Toggle("tog_hop_low", false, function(v)
            BF.HopLowPlayers = v
            if v then HopState.LastScanTime = 0 end
        end)
        TabHop:Toggle("tog_hop_katakuri", false, function(v)
            BF.HopKatakuri = v
            if v then HopState.LastScanTime = 0 end
        end)
        TabHop:Toggle("tog_hop_rip", false, function(v)
            BF.HopRipIndra = v
            if v then HopState.LastScanTime = 0 end
        end)
        TabHop:Button("btn_hop_now", nil, function() hopToServer(BF.HopLowPlayers == true) end)

        TabRaid:Section("sec_raid_main")
        TabRaid:Toggle("tog_auto_raid", false, function(v)
            BF.AutoRaid = v
            if v then
                flyToExactRaidIsland(true)
            else
                stopFlying()
                restoreHitboxes()
            end
        end)
        TabRaid:Button("btn_tp_exact_raid", nil, function()
            local _, hrp = getChar()
            if hrp then
                local targetPos, labelName = findActualRaidIslandTarget(hrp.Position)
                hrp.CFrame = CFrame.new(targetPos + Vector3.new(0, 6, 0))
                Notify(L("hub_name"), L("raid_found_isl", labelName))
            end
        end)
        TabRaid:Button("btn_raid_next_isl", nil, function()
            BF.RaidIslandIndex = ((BF.RaidIslandIndex or 1) % #RAID_ISLAND_FALLBACKS) + 1
            RAID_ISLAND_POS = RAID_ISLAND_FALLBACKS[BF.RaidIslandIndex].Pos
            flyToExactRaidIsland(true)
        end)

        Tab2:Section("sec_combat")
        Tab2:Toggle("tog_haki", true, function(v) BF.AutoHaki = v end)
        Tab2:Toggle("tog_ken", false, function(v) BF.AutoKen = v end)
        Tab2:Toggle("tog_killaura", false, function(v)
            BF.KillAura = v
            if not v then restoreHitboxes() end
        end)
        Tab2:Slider("sld_aura_rng", 20, 150, 65, function(v) BF.KillAuraRange = v end)
        Tab2:Slider("sld_ws", 16, 350, 120, function(v) BF.WalkSpeedVal = v end)
        Tab2:Slider("sld_jp", 50, 250, 60, function(v) BF.JumpPowerVal = v end)

        Tab3:Section("sec_fruit")
        Tab3:Button("btn_rand_fruit", "conf_rand_fruit", function() invokeCommF("Cousin", "Buy") end)
        Tab3:Button("btn_store_fruit", nil, function()
            local tool = V3_LocalPlayer and V3_LocalPlayer.Character and V3_LocalPlayer.Character:FindFirstChildOfClass("Tool")
            if tool then invokeCommF("StoreFruit", tool.Name, tool) end
        end)

        Tab3:Section("sec_stats")
        Tab3:Toggle("tog_st_melee", false, function(v) BF.AutoMelee = v end)
        Tab3:Toggle("tog_st_def", false, function(v) BF.AutoDefense = v end)
        Tab3:Toggle("tog_st_sword", false, function(v) BF.AutoSword = v end)
        Tab3:Toggle("tog_st_gun", false, function(v) BF.AutoGun = v end)
        Tab3:Toggle("tog_st_fruit", false, function(v) BF.AutoFruitStat = v end)

        Tab4:Section("sec_world_tp")
        Tab4:Button("btn_sea1", "conf_sea1", function() invokeCommF("TravelMain") end)
        Tab4:Button("btn_sea2", "conf_sea2", function() invokeCommF("TravelDressrosa") end)
        Tab4:Button("btn_sea3", "conf_sea3", function() invokeCommF("TravelZou") end)

        Tab4:Section("sec_quick_tp")
        Tab4:Button("btn_tp_tiki", nil, function()
            local _, hrp = getChar()
            if hrp then hrp.CFrame = CFrame.new(TIKI_DOCK_POS + Vector3.new(0, 15, 0)) end
        end)
        Tab4:Button("btn_tp_raid", nil, function()
            local _, hrp = getChar()
            if hrp then
                local targetPos, labelName = findActualRaidIslandTarget(hrp.Position)
                hrp.CFrame = CFrame.new(targetPos + Vector3.new(0, 6, 0))
                Notify(L("hub_name"), L("raid_found_isl", labelName))
            end
        end)
        Tab4:Button("btn_respawn", nil, function()
            if V3_LocalPlayer and V3_LocalPlayer.Character then V3_LocalPlayer.Character:BreakJoints() end
        end)
        Tab4:Button("btn_rejoin", "conf_rejoin", function()
            if V3_LocalPlayer then V3_TeleportService:Teleport(game.PlaceId, V3_LocalPlayer) end
        end)

        Tab5:Section("sec_esp")
        Tab5:Toggle("tog_esp_plr", false, function(v)
            BF.ESPPlayer = v
            if not v and not BF.ESPFruit and not BF.ESPIsland then clearAllESP() end
        end)
        Tab5:Toggle("tog_esp_fruit", false, function(v)
            BF.ESPFruit = v
            if not v and not BF.ESPPlayer and not BF.ESPIsland then clearAllESP() end
        end)
        Tab5:Toggle("tog_esp_isl", false, function(v)
            BF.ESPIsland = v
            if not v and not BF.ESPPlayer and not BF.ESPFruit then clearAllESP() end
        end)

        Tab5:Section("sec_glass_fps")
        Tab5:Slider("sld_glass", 0, 75, 24, function(v)
            Theme.GlassTransparency = v / 100
            if menuOpen then MainFrame.BackgroundTransparency = Theme.GlassTransparency end
        end)
        Tab5:Button("btn_fps", "conf_fps", function()
            for _, obj in ipairs(V3_Workspace:GetDescendants()) do
                if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") then
                    obj.Enabled = false
                elseif obj:IsA("BasePart") then
                    obj.Material = Enum.Material.SmoothPlastic
                end
            end
        end)

        TabSettings:Section("sec_key_mgr")
        TabSettings:Button("btn_add_key_time", nil, function()
            create5DKeySystem(sharedActiveRecord or activeKeyRecord, false, true)
        end)

        TabSettings:Section("sec_menu_cfg")
        TabSettings:Toggle("tog_anti_afk", true, function(v) antiAfkEnabled = v end)
        TabSettings:Slider("sld_glass", 0, 75, 24, function(v)
            Theme.GlassTransparency = v / 100
            if menuOpen then MainFrame.BackgroundTransparency = Theme.GlassTransparency end
        end)
        TabSettings:Button("btn_reset_toggle_pos", nil, function()
            ToggleImgBtn.Position = TOGGLE_DEFAULT_POS
            syncToggleFramePosition()
        end)

        AX_ApplyStagedPatches({
            ScreenGui = ScreenGui,
            MainFrame = MainFrame,
            BF = BF,
            Notify = Notify,
            CreateTab = CreateTab,
            Tabs = {
                Tab1 = Tab1, TabPvP = TabPvP, TabSea = TabSea, TabRaceV4 = TabRaceV4,
                TabHop = TabHop, TabRaid = TabRaid, Tab2 = Tab2, Tab3 = Tab3,
                Tab4 = Tab4, Tab5 = Tab5, TabSettings = TabSettings
            }
        })

        local function applyV3Language(newLang)
            V3_Lang = (newLang == "en") and "en" or "vi"
            for _, fn in ipairs(V3_LangListeners) do pcall(fn, V3_Lang) end
            ProfileCard.SetSubInfo(L("profile_sub", getModeLocalizedLabel(BF.FarmMode), tostring(getLevel())))
            EliteStatusCard.SetAvailable(checkEliteHunterAvailable())
        end

        LangToggleBtn.MouseButton1Click:Connect(function()
            local nextLang = (V3_Lang == "vi") and "en" or "vi"
            applyV3Language(nextLang)
            Notify(L("hub_name"), (nextLang == "en") and "Language: English (100%)" or "Ngôn ngữ: Tiếng Việt (100%)")
        end)

        local loadingFinished = false
        local function finishLoadingToNotice()
            if loadingFinished then return end
            loadingFinished = true
            if LoadingFrame and LoadingFrame.Parent then LoadingFrame:Destroy() end
            if PostLoadPopup and PostLoadPopup.Parent then PostLoadPopup.Visible = true end
        end

        UnderstoodBtn.MouseButton1Click:Connect(function()
            PostLoadPopup.Visible = false
            ToggleImgBtn.Visible = true
            syncToggleFramePosition()
            SetMenuState(true)
            Notify(L("hub_name"), L("welcome_msg"))
        end)

        local loadStartClock = os.clock()
        task.spawn(function()
            local statusStages = {
                {pct = 20,  key = "loading_20"},
                {pct = 50,  key = "loading_50"},
                {pct = 80,  key = "loading_80"},
                {pct = 100, key = "loading_100"}
            }
            local stageIdx = 1
            for p = 0, 100 do
                if loadingFinished or (os.clock() - loadStartClock) >= 5.0 or not LoadingFrame or not LoadingFrame.Parent then break end
                LoadPercent.Text = tostring(p) .. "%"
                LoadFill.Size = UDim2.new(p / 100, 0, 1, 0)
                if statusStages[stageIdx] and p >= statusStages[stageIdx].pct then
                    LoadSub.Text = L(statusStages[stageIdx].key)
                    stageIdx += 1
                end
                task.wait(0.012)
            end
            if not loadingFinished then
                LoadPercent.Text = "100%"
                LoadFill.Size = UDim2.new(1, 0, 1, 0)
                LoadSub.Text = L("loading_100")
                task.wait(0.1)
                finishLoadingToNotice()
            end
        end)

        task.delay(5.0, finishLoadingToNotice)
    end)
end

create5DKeySystem = function(savedRecord, isReGetKeyPrompt, isAddDurationMode)
    local oldGui = parentGui:FindFirstChild("NicePrime5DKeyGui")
    if oldGui then oldGui:Destroy() end

    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "NicePrime5DKeyGui"
    screenGui.ResetOnSpawn = false
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.Parent = parentGui
    activeKeyGui = screenGui

    local backdrop = Instance.new("Frame")
    backdrop.Name = "Backdrop"
    backdrop.Size = UDim2.new(1, 0, 1, 0)
    backdrop.BackgroundColor3 = Color3.fromRGB(4, 6, 12)
    backdrop.BackgroundTransparency = 0.42
    backdrop.BorderSizePixel = 0
    backdrop.Parent = screenGui

    local cardW, cardH = 420, 284
    local baseX, baseY = -cardW / 2, -cardH / 2

    local layerBack = Instance.new("Frame")
    layerBack.Name = "Layer5DBack"
    layerBack.Size = UDim2.new(0, cardW, 0, cardH)
    layerBack.Position = UDim2.new(0.5, baseX + 10, 0.5, baseY + 10)
    layerBack.BackgroundColor3 = Color3.fromRGB(0, 175, 255)
    layerBack.BackgroundTransparency = 0.78
    layerBack.BorderSizePixel = 0
    layerBack.Parent = screenGui
    Instance.new("UICorner", layerBack).CornerRadius = UDim.new(0, 20)

    local layerMid = Instance.new("Frame")
    layerMid.Name = "Layer5DMid"
    layerMid.Size = UDim2.new(0, cardW, 0, cardH)
    layerMid.Position = UDim2.new(0.5, baseX + 5, 0.5, baseY + 5)
    layerMid.BackgroundColor3 = Color3.fromRGB(20, 28, 48)
    layerMid.BackgroundTransparency = 0.35
    layerMid.BorderSizePixel = 0
    layerMid.Parent = screenGui
    Instance.new("UICorner", layerMid).CornerRadius = UDim.new(0, 20)

    local layerMidStroke = Instance.new("UIStroke", layerMid)
    layerMidStroke.Color = Color3.fromRGB(80, 160, 255)
    layerMidStroke.Thickness = 1
    layerMidStroke.Transparency = 0.65

    local mainCard = Instance.new("Frame")
    mainCard.Name = "Main5DCard"
    mainCard.Size = UDim2.new(0, cardW, 0, cardH)
    mainCard.Position = UDim2.new(0.5, baseX, 0.5, baseY)
    mainCard.BackgroundColor3 = Color3.fromRGB(11, 14, 22)
    mainCard.BackgroundTransparency = 0.06
    mainCard.BorderSizePixel = 0
    mainCard.Parent = screenGui
    Instance.new("UICorner", mainCard).CornerRadius = UDim.new(0, 20)

    local mainGradient = Instance.new("UIGradient", mainCard)
    mainGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(28, 36, 58)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(12, 15, 24)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(16, 26, 44))
    })
    mainGradient.Rotation = 35

    local mainStroke = Instance.new("UIStroke", mainCard)
    mainStroke.Color = Color3.fromRGB(0, 210, 255)
    mainStroke.Thickness = 1.6
    mainStroke.Transparency = 0.18

    local topAccent = Instance.new("Frame")
    topAccent.Name = "TopAccent"
    topAccent.Size = UDim2.new(1, -48, 0, 2)
    topAccent.Position = UDim2.new(0, 24, 0, 0)
    topAccent.BackgroundColor3 = Color3.fromRGB(0, 220, 255)
    topAccent.BorderSizePixel = 0
    topAccent.Parent = mainCard
    Instance.new("UICorner", topAccent).CornerRadius = UDim.new(1, 0)

    local titleLabel = Instance.new("TextLabel")
    titleLabel.Size = UDim2.new(0, 205, 0, 28)
    titleLabel.Position = UDim2.new(0, 18, 0, 14)
    titleLabel.BackgroundTransparency = 1
    titleLabel.Text = isAddDurationMode and T("title_add") or T("title")
    titleLabel.TextColor3 = Color3.fromRGB(242, 248, 255)
    titleLabel.Font = Enum.Font.GothamBold
    titleLabel.TextSize = 14
    titleLabel.TextXAlignment = Enum.TextXAlignment.Left
    titleLabel.Parent = mainCard

    local langSwitchBtn = Instance.new("TextButton")
    langSwitchBtn.Name = "LanguageSwitchButton"
    langSwitchBtn.Size = UDim2.new(0, 174, 0, 26)
    langSwitchBtn.Position = UDim2.new(1, -192, 0, 15)
    langSwitchBtn.BackgroundColor3 = Color3.fromRGB(24, 34, 54)
    langSwitchBtn.BackgroundTransparency = 0.15
    langSwitchBtn.BorderSizePixel = 0
    langSwitchBtn.Text = T("lang_btn")
    langSwitchBtn.TextColor3 = Color3.fromRGB(224, 236, 250)
    langSwitchBtn.Font = Enum.Font.GothamMedium
    langSwitchBtn.TextSize = 11
    langSwitchBtn.AutoButtonColor = true
    langSwitchBtn.Parent = mainCard
    Instance.new("UICorner", langSwitchBtn).CornerRadius = UDim.new(1, 0)

    local langStroke = Instance.new("UIStroke", langSwitchBtn)
    langStroke.Color = Color3.fromRGB(90, 130, 180)
    langStroke.Thickness = 1
    langStroke.Transparency = 0.45

    local expiryBar = Instance.new("Frame")
    expiryBar.Name = "KeyExpiryBar"
    expiryBar.Size = UDim2.new(1, -36, 0, 26)
    expiryBar.Position = UDim2.new(0, 18, 0, 46)
    expiryBar.BackgroundColor3 = Color3.fromRGB(16, 23, 38)
    expiryBar.BackgroundTransparency = 0.25
    expiryBar.BorderSizePixel = 0
    expiryBar.Parent = mainCard
    Instance.new("UICorner", expiryBar).CornerRadius = UDim.new(0, 8)

    local expiryStroke = Instance.new("UIStroke", expiryBar)
    expiryStroke.Color = Color3.fromRGB(65, 105, 155)
    expiryStroke.Thickness = 1
    expiryStroke.Transparency = 0.55

    local expiryLabel = Instance.new("TextLabel")
    expiryLabel.Size = UDim2.new(1, -16, 1, 0)
    expiryLabel.Position = UDim2.new(0, 8, 0, 0)
    expiryLabel.BackgroundTransparency = 1
    expiryLabel.Text = T("expiry_prefix") .. " " .. T("expiry_none")
    expiryLabel.TextColor3 = Color3.fromRGB(185, 205, 230)
    expiryLabel.Font = Enum.Font.GothamMedium
    expiryLabel.TextSize = 11
    expiryLabel.TextXAlignment = Enum.TextXAlignment.Left
    expiryLabel.Parent = expiryBar

    local subLabel = Instance.new("TextLabel")
    subLabel.Size = UDim2.new(1, -36, 0, 20)
    subLabel.Position = UDim2.new(0, 18, 0, 76)
    subLabel.BackgroundTransparency = 1
    subLabel.Text = isAddDurationMode and T("sub_add_time") or (isReGetKeyPrompt and T("sub_re_getkey") or T("sub_checking"))
    subLabel.TextColor3 = isReGetKeyPrompt and Color3.fromRGB(255, 150, 120) or Color3.fromRGB(152, 168, 196)
    subLabel.Font = Enum.Font.Gotham
    subLabel.TextSize = 12
    subLabel.TextXAlignment = Enum.TextXAlignment.Left
    subLabel.Parent = mainCard

    local inputFrame = Instance.new("Frame")
    inputFrame.Size = UDim2.new(1, -36, 0, 44)
    inputFrame.Position = UDim2.new(0, 18, 0, 100)
    inputFrame.BackgroundColor3 = Color3.fromRGB(8, 11, 18)
    inputFrame.BackgroundTransparency = 0.12
    inputFrame.BorderSizePixel = 0
    inputFrame.Parent = mainCard
    Instance.new("UICorner", inputFrame).CornerRadius = UDim.new(0, 12)

    local inputStroke = Instance.new("UIStroke", inputFrame)
    inputStroke.Color = Color3.fromRGB(58, 76, 108)
    inputStroke.Thickness = 1.3

    local keyBox = Instance.new("TextBox")
    keyBox.Size = UDim2.new(1, -28, 1, 0)
    keyBox.Position = UDim2.new(0, 14, 0, 0)
    keyBox.BackgroundTransparency = 1
    keyBox.Text = ""
    keyBox.PlaceholderText = T("placeholder")
    keyBox.PlaceholderColor3 = Color3.fromRGB(102, 116, 142)
    keyBox.TextColor3 = Color3.fromRGB(246, 251, 255)
    keyBox.Font = Enum.Font.GothamMedium
    keyBox.TextSize = 13
    keyBox.ClearTextOnFocus = false
    keyBox.TextXAlignment = Enum.TextXAlignment.Left
    keyBox.Parent = inputFrame

    keyBox.Focused:Connect(function()
        TweenService:Create(inputStroke, TweenInfo.new(0.18), {Color = Color3.fromRGB(0, 210, 255), Thickness = 1.6}):Play()
    end)
    keyBox.FocusLost:Connect(function()
        TweenService:Create(inputStroke, TweenInfo.new(0.18), {Color = Color3.fromRGB(58, 76, 108), Thickness = 1.3}):Play()
    end)

    local adminHintLabel = Instance.new("TextLabel")
    adminHintLabel.Name = "AdminFreeKeyHint"
    adminHintLabel.Size = UDim2.new(1, -36, 0, 18)
    adminHintLabel.Position = UDim2.new(0, 18, 0, 147)
    adminHintLabel.BackgroundTransparency = 1
    adminHintLabel.Text = T("admin_hint")
    adminHintLabel.TextColor3 = Color3.fromRGB(120, 215, 255)
    adminHintLabel.Font = Enum.Font.GothamMedium
    adminHintLabel.TextSize = 11
    adminHintLabel.TextXAlignment = Enum.TextXAlignment.Left
    adminHintLabel.Parent = mainCard

    local statusLabel = Instance.new("TextLabel")
    statusLabel.Size = UDim2.new(1, -36, 0, 18)
    statusLabel.Position = UDim2.new(0, 18, 0, 167)
    statusLabel.BackgroundTransparency = 1
    statusLabel.Text = isReGetKeyPrompt and T("expired_alert") or ""
    statusLabel.TextColor3 = Color3.fromRGB(255, 115, 120)
    statusLabel.Font = Enum.Font.GothamMedium
    statusLabel.TextSize = 11
    statusLabel.TextXAlignment = Enum.TextXAlignment.Left
    statusLabel.TextTruncate = Enum.TextTruncate.AtEnd
    statusLabel.Parent = mainCard

    local rowY = 212
    local rowH = 44
    local gap = 10
    local totalW = cardW - 36
    local getKeyW = math.floor((totalW - gap) * 0.42)
    local verifyW = totalW - gap - getKeyW

    local getKeyBtn = Instance.new("TextButton")
    getKeyBtn.Name = "GetKeyButton"
    getKeyBtn.Size = UDim2.new(0, getKeyW, 0, rowH)
    getKeyBtn.Position = UDim2.new(0, 18, 0, rowY)
    getKeyBtn.BackgroundColor3 = Color3.fromRGB(24, 34, 54)
    getKeyBtn.BorderSizePixel = 0
    getKeyBtn.Text = T("getkey_btn")
    getKeyBtn.TextColor3 = Color3.fromRGB(165, 232, 255)
    getKeyBtn.Font = Enum.Font.GothamBold
    getKeyBtn.TextSize = 13
    getKeyBtn.AutoButtonColor = false
    getKeyBtn.Parent = mainCard
    Instance.new("UICorner", getKeyBtn).CornerRadius = UDim.new(0, 12)

    local getKeyStroke = Instance.new("UIStroke", getKeyBtn)
    getKeyStroke.Color = Color3.fromRGB(0, 185, 245)
    getKeyStroke.Thickness = 1.2
    getKeyStroke.Transparency = 0.35

    local verifyBtn = Instance.new("TextButton")
    verifyBtn.Name = "VerifyKeyButton"
    verifyBtn.Size = UDim2.new(0, verifyW, 0, rowH)
    verifyBtn.Position = UDim2.new(0, 18 + getKeyW + gap, 0, rowY)
    verifyBtn.BackgroundColor3 = Color3.fromRGB(0, 165, 255)
    verifyBtn.BorderSizePixel = 0
    verifyBtn.Text = isAddDurationMode and T("add_verify_btn") or T("verify_btn")
    verifyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    verifyBtn.Font = Enum.Font.GothamBold
    verifyBtn.TextSize = 14
    verifyBtn.AutoButtonColor = false
    verifyBtn.Parent = mainCard
    Instance.new("UICorner", verifyBtn).CornerRadius = UDim.new(0, 12)

    local btnGradient = Instance.new("UIGradient", verifyBtn)
    btnGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 205, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 115, 235))
    })

    local btnStroke = Instance.new("UIStroke", verifyBtn)
    btnStroke.Color = Color3.fromRGB(130, 230, 255)
    btnStroke.Thickness = 1
    btnStroke.Transparency = 0.55

    local currentActiveRecord = savedRecord or sharedActiveRecord
    local isSubmitting = false

    local function updateExpiryText()
        if not expiryLabel or not expiryLabel.Parent then return end
        if currentActiveRecord and currentActiveRecord.expiresAt then
            local left = currentActiveRecord.expiresAt - os.time()
            if left > 0 then
                expiryLabel.Text = T("expiry_prefix") .. " " .. formatRemainingTime(left)
                expiryLabel.TextColor3 = Color3.fromRGB(115, 235, 175)
            else
                expiryLabel.Text = T("expiry_prefix") .. " " .. T("expiry_expired")
                expiryLabel.TextColor3 = Color3.fromRGB(255, 115, 120)
            end
        else
            expiryLabel.Text = T("expiry_prefix") .. " " .. T("expiry_none")
            expiryLabel.TextColor3 = Color3.fromRGB(185, 205, 230)
        end
    end

    registerLangCallback(function()
        titleLabel.Text = isAddDurationMode and T("title_add") or T("title")
        langSwitchBtn.Text = T("lang_btn")
        adminHintLabel.Text = T("admin_hint")
        keyBox.PlaceholderText = T("placeholder")
        getKeyBtn.Text = T("getkey_btn")
        verifyBtn.Text = isSubmitting and T("verifying_btn") or (isAddDurationMode and T("add_verify_btn") or T("verify_btn"))
        if isAddDurationMode then
            subLabel.Text = T("sub_add_time")
        elseif currentActiveRecord and currentActiveRecord.expiresAt and currentActiveRecord.expiresAt > os.time() then
            subLabel.Text = T("sub_saved")
        elseif isReGetKeyPrompt then
            subLabel.Text = T("sub_re_getkey")
        else
            subLabel.Text = T("sub_enter")
        end
        updateExpiryText()
    end)

    langSwitchBtn.MouseButton1Click:Connect(function()
        local nextLang = (CurrentLang == "vi") and "en" or "vi"
        applyLanguageToAll(nextLang)
        TweenService:Create(langStroke, TweenInfo.new(0.18), {Color = Color3.fromRGB(0, 225, 255), Transparency = 0.08}):Play()
        task.delay(0.25, function()
            if langStroke and langStroke.Parent then
                TweenService:Create(langStroke, TweenInfo.new(0.25), {Color = Color3.fromRGB(90, 130, 180), Transparency = 0.45}):Play()
            end
        end)
    end)

    getKeyBtn.MouseButton1Click:Connect(function()
        local okCopy = copyGetKeyLinkToClipboard()
        statusLabel.TextColor3 = okCopy and Color3.fromRGB(95, 225, 255) or Color3.fromRGB(255, 210, 115)
        statusLabel.Text = okCopy and T("getkey_copied") or T("getkey_fallback")
        TweenService:Create(getKeyStroke, TweenInfo.new(0.15), {Color = Color3.fromRGB(130, 240, 255), Transparency = 0.05}):Play()
        task.delay(0.25, function()
            if getKeyStroke and getKeyStroke.Parent then
                TweenService:Create(getKeyStroke, TweenInfo.new(0.25), {Color = Color3.fromRGB(0, 185, 245), Transparency = 0.35}):Play()
            end
        end)
    end)

    task.spawn(function()
        while screenGui and screenGui.Parent do
            updateExpiryText()
            if currentActiveRecord and currentActiveRecord.expiresAt and (currentActiveRecord.expiresAt - os.time()) <= 0 then
                clearSavedKey()
                currentActiveRecord = nil
                sharedActiveRecord = nil
                menuLaunched = false
                isSubmitting = false
                verifyBtn.Active = true
                verifyBtn.Text = T("verify_btn")
                keyBox.Text = ""
                subLabel.TextColor3 = Color3.fromRGB(255, 150, 120)
                subLabel.Text = T("sub_re_getkey")
                statusLabel.TextColor3 = Color3.fromRGB(255, 115, 120)
                statusLabel.Text = T("expired_alert")
                updateExpiryText()
            end
            task.wait(1)
        end
    end)

    verifyBtn.MouseEnter:Connect(function()
        if verifyBtn.Active then
            TweenService:Create(verifyBtn, TweenInfo.new(0.15), {
                Size = UDim2.new(0, verifyW + 2, 0, rowH + 1),
                Position = UDim2.new(0, 18 + getKeyW + gap - 1, 0, rowY - 0.5)
            }):Play()
        end
    end)
    verifyBtn.MouseLeave:Connect(function()
        if verifyBtn.Active then
            TweenService:Create(verifyBtn, TweenInfo.new(0.15), {
                Size = UDim2.new(0, verifyW, 0, rowH),
                Position = UDim2.new(0, 18 + getKeyW + gap, 0, rowY)
            }):Play()
        end
    end)

    local renderConn
    local lastTargetMid, lastTargetBack
    renderConn = RunService.RenderStepped:Connect(function()
        if not mainCard.Parent then
            if renderConn then renderConn:Disconnect() end
            return
        end
        local mousePos = UserInputService:GetMouseLocation()
        local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
        local nx = math.clamp((mousePos.X / math.max(viewport.X, 1)) - 0.5, -0.5, 0.5)
        local ny = math.clamp((mousePos.Y / math.max(viewport.Y, 1)) - 0.5, -0.5, 0.5)

        local cx = mainCard.Position.X.Offset
        local cy = mainCard.Position.Y.Offset

        local targetMid = UDim2.new(mainCard.Position.X.Scale, cx + 5 + (nx * 12), mainCard.Position.Y.Scale, cy + 5 + (ny * 12))
        local targetBack = UDim2.new(mainCard.Position.X.Scale, cx + 10 + (nx * 24), mainCard.Position.Y.Scale, cy + 10 + (ny * 24))

        if targetMid ~= lastTargetMid then
            lastTargetMid = targetMid
            TweenService:Create(layerMid, TweenInfo.new(0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {Position = targetMid}):Play()
        end
        if targetBack ~= lastTargetBack then
            lastTargetBack = targetBack
            TweenService:Create(layerBack, TweenInfo.new(0.16, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {Position = targetBack}):Play()
        end
        mainGradient.Rotation = 35 + (nx * 45)
    end)

    local function closeKeyModalAndEnter(customStatusText)
        if isSubmitting then return end
        isSubmitting = true
        verifyBtn.Active = false
        verifyBtn.Text = T("verifying_btn")
        updateExpiryText()

        task.spawn(function()
            statusLabel.TextColor3 = Color3.fromRGB(0, 235, 155)
            statusLabel.Text = customStatusText or T("valid_msg")
            task.wait(0.45)

            if renderConn then renderConn:Disconnect() end
            if screenGui.Parent then screenGui:Destroy() end
            if activeKeyGui == screenGui then activeKeyGui = nil end
            sharedActiveRecord = currentActiveRecord
            runNicePrimeOnce(currentActiveRecord)
            if currentActiveRecord then startExpiryWatcher(currentActiveRecord) end
        end)
    end

    local function shakeInvalid(msgKey)
        statusLabel.TextColor3 = Color3.fromRGB(255, 105, 115)
        statusLabel.Text = T(msgKey)
        inputStroke.Color = Color3.fromRGB(255, 85, 105)

        local origPos = mainCard.Position
        for _, offset in ipairs({-8, 8, -6, 6, -3, 3, 0}) do
            if not mainCard.Parent then break end
            mainCard.Position = UDim2.new(origPos.X.Scale, origPos.X.Offset + offset, origPos.Y.Scale, origPos.Y.Offset)
            task.wait(0.03)
        end
    end

    local function attemptVerify()
        if isSubmitting then return end
        local entered = string.gsub(keyBox.Text or "", "%s+", "")

        if isLimitedAdminCode(entered) then
            if hasUsedLimitedCodeOnAccount() then
                shakeInvalid("limited_used_acc")
                return
            end
            if getLimitedGlobalCount() >= LIMITED_CODE_MAX_USERS then
                shakeInvalid("limited_full_msg")
                return
            end
            markLimitedCodeUsedOnAccount()
            incrementLimitedGlobalCount()
            currentActiveRecord = saveKeyForAccount(entered, LIMITED_CODE_DURATION, currentActiveRecord)
            updateExpiryText()
            inputStroke.Color = Color3.fromRGB(0, 235, 155)
            closeKeyModalAndEnter(T("limited_success_msg"))
        elseif isAdminFreeCode(entered) then
            currentActiveRecord = saveKeyForAccount(entered, ADMIN_FREE_KEY_DURATION, currentActiveRecord)
            updateExpiryText()
            inputStroke.Color = Color3.fromRGB(0, 235, 155)
            closeKeyModalAndEnter(isAddDurationMode and T("added_msg") or T("admin_free_msg"))
        elseif isValidKey(entered) then
            currentActiveRecord = saveKeyForAccount(entered, KEY_DURATION_SECONDS, currentActiveRecord)
            updateExpiryText()
            inputStroke.Color = Color3.fromRGB(0, 235, 155)
            closeKeyModalAndEnter(isAddDurationMode and T("added_msg") or T("valid_msg"))
        else
            shakeInvalid("invalid_msg")
        end
    end

    if (not isAddDurationMode) and currentActiveRecord and currentActiveRecord.expiresAt and currentActiveRecord.expiresAt > os.time() then
        subLabel.Text = T("sub_saved")
        inputStroke.Color = Color3.fromRGB(0, 235, 155)
        updateExpiryText()
        closeKeyModalAndEnter(T("valid_msg"))
        return
    end

    subLabel.Text = isAddDurationMode and T("sub_add_time") or (isReGetKeyPrompt and T("sub_re_getkey") or T("sub_enter"))
    updateExpiryText()

    verifyBtn.MouseButton1Click:Connect(attemptVerify)
    keyBox.FocusLost:Connect(function(enterPressed)
        if enterPressed then attemptVerify() end
    end)
end

local existingRecord = loadSavedKeyForAccount()
create5DKeySystem(existingRecord, false, false)
