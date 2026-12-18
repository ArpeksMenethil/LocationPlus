local LPS = _G.ArpeksLPS and _G.ArpeksLPS.LPS
if not LPS then return end
local L = LPS.L
--- Нативное окно настроек: бронзово-золотой каркас с текстурным фоном, верхние
--- вкладки «Настройки / Окно / Что нового», список категорий слева, настройки
--- в центре и инфо-панель наведённой строки справа.
local MIN_WIDTH = 620
local MIN_HEIGHT = 440
local DEFAULT_WIDTH = 760
local DEFAULT_HEIGHT = 580
local NAV_WIDTH = 152
local INFO_WIDTH = 196
local TITLE_HEIGHT = 34
local TAB_BAND = 32
local CONTENT_PAD = 12
local WINDOW_PAGE = "window"
local frame
local pages = {}
local pageOrder = {}

--- Подсистема нативного окна настроек доступна (проверяется
--- BuildOptionPages при регистрации страниц).
LPS.UI = LPS.UI or {}
LPS.UI.Panel = true

function LPS:RegisterPanelPage(key, def)
    def.key = key
    pages[key] = def
    pageOrder[#pageOrder + 1] = def
    table.sort(pageOrder, function(a, b)
        return (a.order or 99) < (b.order or 99)
    end)
end
--- Применяет изменённую настройку и обновляет активную страницу.
function LPS:PanelOnSettingChanged()
    if LPS.ApplyOptionsRefresh then
        LPS:ApplyOptionsRefresh()
    end
    LPS:PanelRefreshActivePage()
end
function LPS:PanelRefreshTheme()
    if frame and frame.navButtons then
        for _, btn in pairs(frame.navButtons) do
            btn:RefreshTheme()
        end
    end
end
function LPS:PanelCreateScrollPage(container)
    local scroll = LPS:CreateScrollFrame(container)
    scroll:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
    scroll:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)
    local width = frame and frame.content and frame.content:GetWidth()
    if width and width > 1 then
        scroll.content:SetWidth(width)
    end
    return scroll, scroll.content
end
--- Пересинхронизация геометрии скролл-контента всех созданных страниц.
function LPS:PanelSyncPagesGeometry()
    if not frame or not frame.pageFrames then return end
    for _, container in pairs(frame.pageFrames) do
        local page = container.page
        local scroll = page and page.scroll
        if scroll and scroll.content then
            local w = scroll:GetWidth()
            if w and w > 1 then
                scroll.content:SetWidth(w)
            end
            local h = tonumber(page.height)
            if h and h > 0 and scroll.SetContentHeight then
                scroll:SetContentHeight(h)
            end
        end
    end
end
function LPS:PanelSaveFrameSize()
    local db = LPS:GetDB()
    if not db then return end
    db.uiOptions = db.uiOptions or {}
    db.uiOptions.width = frame:GetWidth()
    db.uiOptions.height = frame:GetHeight()
end

--- Значение по умолчанию для dropdown'а акцента: "default" = цвет текущего
--- класса игрока; если сохранён класс, недоступный в этой игре — "default".
function LPS:GetValidAccentValue()
    local db = LPS:GetDB()
    local ui = db and db.uiOptions
    local v = ui and ui.themeColor
    if not v or v == "default" then return "default" end
    for _, item in ipairs(LPS:GetThemeAccentItems()) do
        if item.value == v then return v end
    end
    return "default"
end

--- Строки внутренней страницы «Настройка окна»: тема окна, цвет акцента, масштаб.
function LPS:BuildWindowEntries(L)
    local function UIOpts()
        local db = LPS:GetDB()
        db.uiOptions = db.uiOptions or {}
        return db.uiOptions
    end
    return {
        { kind = "header", label = L.THEME },
        {
            kind = "dropdown", key = "uiTheme", label = L.THEME_STYLE,
            tooltip = L.THEME_STYLE_DESC,
            items = function()
                local items = {}
                for _, key in ipairs(LPS:GetThemeOrder()) do
                    items[#items + 1] = { value = key, text = LPS:GetThemeName(key) }
                end
                return items
            end,
            get = function() return LPS:ThemeGet() and LPS:GetThemeKey() end,
            set = function() end,
            onChange = function(value)
                LPS:ThemeSet(value)
            end,
        },
        { kind = "header", label = L.THEME_COLOR },
        {
            kind = "dropdown", key = "themeColor", label = L.THEME_COLOR,
            tooltip = L.THEME_COLOR_DESC,
            items = function() return LPS:GetThemeAccentItems() end,
            get = function() return LPS:GetValidAccentValue() end,
            set = function(v) UIOpts().themeColor = v end,
            -- Пересборка окна (как при смене темы): акцент перекрашивается везде.
            onChange = function()
                LPS:ThemeSet(LPS:GetThemeKey())
            end,
        },
        { kind = "header", label = L.SIZE_AND_SCALE },
        {
            kind = "slider", key = "uiScale", label = L.WINDOW_SCALE,
            tooltip = L.WINDOW_SCALE_DESC,
            min = 0.5, max = 1.5, step = 0.05, format = "%.2f",
            commitOnRelease = true,
            get = function()
                local db = LPS:GetDB()
                local ui = db and db.uiOptions
                return (ui and tonumber(ui.scale)) or 1.0
            end,
            set = function() end,
            onChange = function(value)
                LPS:PanelSetWindowScale(value)
            end,
        },
        {
            kind = "button", key = "resetAppearance", label = L.RESET_APPEARANCE,
            tooltip = L.RESET_APPEARANCE_DESC,
            func = function()
                local ui = UIOpts()
                ui.theme = nil
                ui.themeColor = nil
                ui.scale = 1.0
                LPS:ThemeSet("aurum")
                LPS:PanelSetWindowScale(1.0)
                ApplyTheme()
                LPS:PanelRefreshActivePage()
            end,
        },
    }
end

--- Регистрация внутренней страницы window (вне pageOrder — в навигации её нет).
pages[WINDOW_PAGE] = {
    key = WINDOW_PAGE,
    create = function(container)
        local _, content = LPS:PanelCreateScrollPage(container)
        local page = LPS:BuildOptionPage(content, LPS:BuildWindowEntries(L), {
            onChange = function()
                LPS:PanelOnSettingChanged()
            end,
        })
        content:SetHeight(page.height)
        return page
    end,
}

function LPS:CreateCircleButton(parent, iconName, isClose)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(20, 20)
    btn.bg = btn:CreateTexture(nil, "BACKGROUND")
    btn.bg:SetAllPoints()
    btn.bg:SetColorTexture(0.15, 0.15, 0.15, 1)
    btn.mask = btn:CreateMaskTexture()
    btn.mask:SetAllPoints(btn.bg)
    btn.mask:SetTexture("Interface\\Masks\\CircleMaskScalable", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    btn.bg:AddMaskTexture(btn.mask)
    btn.icon = btn:CreateTexture(nil, "ARTWORK")
    btn.icon:SetTexture(LPS:GetThemeArt() .. iconName)
    btn.icon:SetSize(10, 10)
    btn.icon:SetPoint("CENTER")
    btn.icon:SetVertexColor(0.8, 0.8, 0.8)
    btn:SetScript("OnEnter", function(self)
        if isClose then
            self.bg:SetColorTexture(0.5, 0.1, 0.1, 1)
        else
            self.bg:SetColorTexture(0.3, 0.3, 0.3, 1)
        end
        self.icon:SetVertexColor(1, 1, 1)
    end)
    btn:SetScript("OnLeave", function(self)
        self.bg:SetColorTexture(0.15, 0.15, 0.15, 1)
        self.icon:SetVertexColor(0.8, 0.8, 0.8)
    end)
    return btn
end
--- Версия в заголовке: красная при устаревшей, зелёная иначе.
function LPS:PanelApplyVersionColor()
    if not frame or not frame.version then return end
    if LPS.GetVersionStatus and LPS:GetVersionStatus() == "outdated" then
        frame.version:SetTextColor(1, 0.2, 0.2)
    else
        frame.version:SetTextColor(0.2, 1, 0.2)
    end
end

--------------------------------------------------
-- Метка «НОВИНКА»
--------------------------------------------------
--- Небольшая метка «НОВИНКА»/«NEW»: тёмная подложка с золотой рамкой и текстом.
--- Делается sendiri (не шаблон Blizzard), чтобы работать на всех поддерживаемых
--- клиентах. Возвращает фрейм с методами Show/Hide. Публичная — используется
--- также для меток на строках настроек (Builder.lua).
function LPS:CreateNewBadge(parent)
    local badge = CreateFrame("Frame", nil, parent)
    badge:SetHeight(14)
    badge.bg = badge:CreateTexture(nil, "BACKGROUND")
    badge.bg:SetAllPoints()
    badge.bg:SetColorTexture(0, 0, 0, 0.55)
    badge.border = LPS:CreateBorder(badge, 1)
    LPS:SetBorderColor(badge, "accentGold", 0.9)
    badge.text = badge:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    badge.text:SetPoint("LEFT", badge, "LEFT", 4, 0)
    badge.text:SetPoint("RIGHT", badge, "RIGHT", -4, 0)
    badge.text:SetJustifyH("CENTER")
    badge.text:SetText(L.NEW_BADGE or "NEW")
    LPS:ApplyFontColor(badge.text, "accentGold")
    badge.text.themeSkip = true
    local w = (badge.text:GetStringWidth() or 40) + 10
    badge:SetWidth(math.max(38, w))
    return badge
end

--------------------------------------------------
-- Вкладка «Что нового»
--------------------------------------------------
local NEWS_COLORS = {
    added = { 0.40, 0.85, 0.45 },
    changed = { 1.00, 0.82, 0.00 },
    fixed = { 1.00, 0.62, 0.25 },
    removed = { 1.00, 0.38, 0.38 },
    other = { 0.80, 0.80, 0.80 },
}

--- Свёрнутый вид версии: заголовок + краткая строка. Разворачивается кликом.
local function BuildNewsCard(parent, entry, index)
    local card = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    card:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    card:SetBackdropColor(0, 0, 0, 0.30)
    LPS:SetBorderColor(card, "border", 0.7)

    local pad = 12
    local title = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title.themeRole = "heading"
    title:SetPoint("TOPLEFT", card, "TOPLEFT", pad, -pad + 2)
    title:SetText("v" .. tostring(entry.version or ""))
    LPS:ApplyFontColor(title, "accentGold")

    local date = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    date:SetPoint("LEFT", title, "RIGHT", 8, -1)
    date:SetText(tostring(entry.date or ""))
    LPS:ApplyFontColor(date, "textMuted")

    local chevron = card:CreateTexture(nil, "OVERLAY")
    chevron:SetTexture(LPS:GetThemeArt() .. "icon_chevron_down")
    chevron:SetSize(12, 12)
    chevron:SetPoint("TOPRIGHT", card, "TOPRIGHT", -pad, -pad)
    local chevronColor = LPS:GetWidgetColor("accentGold")
    chevron:SetVertexColor(chevronColor.r, chevronColor.g, chevronColor.b, 0.9)

    -- Тело карточки (группы с пунктами): прячется/показывается; строки
    -- перекладываются в ApplyFold под текущую ширину, иначе при переносе
    -- строк они наезжали бы друг на друга.
    local body = CreateFrame("Frame", nil, card)
    body:SetPoint("TOPLEFT", card, "TOPLEFT", pad, -pad - 22)
    body:SetPoint("TOPRIGHT", card, "TOPRIGHT", -pad, -pad - 22)
    body:Hide()

    local lines = {}
    local groups = entry.groups or {}
    for _, g in ipairs(groups) do
        local header = body:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        header:SetText(tostring(g.label or ""))
        local col = NEWS_COLORS[g.key] or NEWS_COLORS.other
        header:SetTextColor(col[1], col[2], col[3])
        lines[#lines + 1] = { fs = header, indent = 0, gap = 6 }
        for _, item in ipairs(g.items or {}) do
            local fs = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            fs:SetJustifyH("LEFT")
            fs:SetWordWrap(true)
            fs:SetText("— " .. tostring(item))
            LPS:ApplyFontColor(fs, "textMuted")
            lines[#lines + 1] = { fs = fs, indent = 10, gap = 3 }
        end
    end

    card.entry = entry
    card.body = body
    card.chevron = chevron
    card.lines = lines
    card.width = 300
    card.folded = index > 1   -- только самая новая версия развёрнута

    --- Перекладывает строки тела под ширину card.width и задаёт высоту
    --- карточки: свёрнутая — только версия и дата, развёрнутая — тело.
    local function ApplyFold()
        local folded = card.folded
        body:SetShown(not folded)
        chevron:SetRotation(folded and math.rad(180) or 0)
        body:SetWidth(math.max(1, (card.width or 300) - pad * 2))
        local y = 0
        for _, line in ipairs(lines) do
            local fs = line.fs
            fs:SetWordWrap(true)
            fs:ClearAllPoints()
            fs:SetPoint("TOPLEFT", body, "TOPLEFT", line.indent or 0, y)
            fs:SetPoint("TOPRIGHT", body, "TOPRIGHT", 0, y)
            y = y - (fs:GetStringHeight() or 14) - (line.gap or 4)
        end
        body:SetHeight(math.max(1, -y))
        card:SetHeight(folded and 34 or (pad + 22 + (body:GetHeight() or 0) + 8))
    end
    card.ApplyFold = ApplyFold

    card:EnableMouse(true)
    card:SetScript("OnMouseDown", function(self)
        self.folded = not self.folded
        ApplyFold()
        if self.Relayout then self.Relayout() end
        C_Timer.After(0, function()
            if self.Relayout then self.Relayout() end
        end)
    end)
    ApplyFold()
    return card
end

--- Собирает прокручиваемый список карточек версий (новые сверху).
local function BuildWhatsNewView(parent)
    local view = CreateFrame("Frame", nil, parent)
    view:SetAllPoints(parent)
    view:Hide()

    local scroll = LPS:CreateScrollFrame(view)
    scroll:SetPoint("TOPLEFT", view, "TOPLEFT", CONTENT_PAD, -CONTENT_PAD)
    scroll:SetPoint("BOTTOMRIGHT", view, "BOTTOMRIGHT", -CONTENT_PAD, CONTENT_PAD)

    local cards = {}
    local list = LPS.WhatsNew or {}
    for i, entry in ipairs(list) do
        local card = BuildNewsCard(scroll.content, entry, i)
        card.Relayout = function() view:Layout() end
        cards[#cards + 1] = card
    end
    view.cards = cards
    view.scroll = scroll

    --- Пересборка высот/позиций карточек под текущую ширину.
    function view:Layout()
        local w = scroll:GetWidth()
        if not w or w <= 1 then return end
        scroll.content:SetWidth(w)
        local y = 0
        for _, card in ipairs(cards) do
            card:ClearAllPoints()
            card:SetPoint("TOPLEFT", scroll.content, "TOPLEFT", 0, y)
            card:SetPoint("TOPRIGHT", scroll.content, "TOPRIGHT", 0, y)
            card.width = w
            card:ApplyFold()
            y = y - (card:GetHeight() or 34) - 8
        end
        scroll.content:SetHeight(math.max(1, -y))
        if scroll.SetContentHeight then scroll:SetContentHeight(math.max(1, -y)) end
    end
    view:HookScript("OnShow", function(self)
        self:Layout()
        -- При первом открытии ширина/раскладка могут ещё не устояться —
        -- второй проход на следующем кадре добивает высоты карточек.
        C_Timer.After(0, function()
            if self:IsShown() then self:Layout() end
        end)
    end)
    scroll:HookScript("OnSizeChanged", function() view:Layout() end)
    return view
end

--------------------------------------------------
-- Каркас окна
--------------------------------------------------
function LPS:CreateMainFrame()
    local themeKey = LPS:ThemeGet() and LPS:GetThemeKey()
    if frame and frame.themeKey == themeKey then
        return frame
    end
    if frame then
        frame:Hide()
    end
    frame = CreateFrame("Frame", "ArpeksLPSConfigFrame", UIParent)
    frame.themeKey = themeKey
    local savedUi = LPS:GetDB() and LPS:GetDB().uiOptions
    local savedWidth = savedUi and tonumber(savedUi.width)
    local savedHeight = savedUi and tonumber(savedUi.height)
    frame:SetSize(math.max(savedWidth or DEFAULT_WIDTH, MIN_WIDTH), math.max(savedHeight or DEFAULT_HEIGHT, MIN_HEIGHT))
    frame:SetPoint("CENTER")
    frame:SetMovable(true)
    frame:SetResizable(false)
    frame:SetClampedToScreen(true)
    frame:SetFrameStrata("DIALOG")
    frame:SetFrameLevel(150)
    frame:EnableMouse(true)
    if frame.SetResizeBounds then
        frame:SetResizeBounds(MIN_WIDTH, MIN_HEIGHT)
    end
    frame:Hide()

    local T = LPS:ThemeGet()
    LPS:ThemeWindow(frame, TITLE_HEIGHT + 1, true)

    -- Текстурный фон окна (если тема задала bgImage) — поверх заливки окна.
    if T.bgImage then
        local bg = frame:CreateTexture(nil, "BACKGROUND", nil, 0)
        bg:SetAllPoints()
        bg:SetTexture(T.bgImage)
    end

    -- Заголовок.
    frame.titleBar = CreateFrame("Frame", nil, frame)
    frame.titleBar:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    frame.titleBar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
    frame.titleBar:SetHeight(TITLE_HEIGHT)
    frame.titleBar:EnableMouse(true)
    frame.titleBar:RegisterForDrag("LeftButton")
    frame.titleBar:SetScript("OnDragStart", function() frame:StartMoving() end)
    frame.titleBar:SetScript("OnDragStop", function() frame:StopMovingOrSizing() end)
    frame.logo = frame.titleBar:CreateTexture(nil, "OVERLAY")
    frame.logo:SetSize(20, 20)
    frame.logo:SetPoint("LEFT", frame.titleBar, "LEFT", 10, 0)
    frame.logo:SetTexture(LPS.icons.PathLogoModern)
    frame.title = frame.titleBar:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    frame.title:SetPoint("LEFT", frame.logo, "RIGHT", 8, 0)
    LPS:ThemeSetTitle(frame.title, LPS.addon.title or "Location Plus")
    LPS:ApplyFontColor(frame.title, "title")
    frame.version = frame.titleBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.version:SetPoint("LEFT", frame.title, "RIGHT", 8, -1)
    frame.version:SetText("v" .. tostring(LPS.addon.version or ""))
    LPS:ApplyFontColor(frame.version, "textMuted", 0.8)

    if LPS:GetThemeKey() == "classic" then
        frame.closeBtn = LPS:CreateCircleButton(frame.titleBar, "icon_close", true)
    else
        frame.closeBtn = LPS:ThemeIconButton(frame.titleBar, 22, "icon_close")
    end
    frame.closeBtn:SetPoint("RIGHT", frame.titleBar, "RIGHT", -8, 0)
    frame.closeBtn:SetScript("OnClick", function()
        LPS:PanelHide()
    end)

    if LPS:GetThemeKey() == "classic" then
        frame.minBtn = LPS:CreateCircleButton(frame.titleBar, "icon_minus")
    else
        frame.minBtn = LPS:ThemeIconButton(frame.titleBar, 22, "icon_minus")
    end
    frame.minBtn:SetPoint("RIGHT", frame.closeBtn, "LEFT", -6, 0)
    frame.minBtn:SetScript("OnClick", function()
        LPS:PanelSetMinimized(not frame._minimized)
    end)
    frame.minBtn:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText(frame._minimized and (L.EXPAND or "Expand") or (L.MINIMIZE or "Minimize"), 1, 1, 1)
        GameTooltip:Show()
    end)
    frame.minBtn:HookScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    -- Верхние вкладки «Настройки / Окно / Что нового».
    frame.topTabs = {}
    frame.tabsBar = CreateFrame("Frame", nil, frame)
    frame.tabsBar:SetPoint("TOPLEFT", frame.titleBar, "BOTTOMLEFT", 8, 0)
    frame.tabsBar:SetPoint("TOPRIGHT", frame.titleBar, "BOTTOMRIGHT", -8, 0)
    frame.tabsBar:SetHeight(TAB_BAND)
    local tabY = -4
    local prevTab = nil
    for _, def in ipairs({
        { key = "settings", label = L.SETTINGS_TAB or "Settings" },
        { key = "window", label = L.WINDOW_TAB or "Window" },
        { key = "whatsnew", label = L.WHATS_NEW or "What's New" },
    }) do
        local btn = LPS:CreateNavButton(frame.tabsBar, def.label)
        -- Вертикальные якоря у всех вкладок одни и те же: иначе каждая
        -- следующая вкладка оказывалась выше предыдущей.
        btn:SetPoint("TOP", frame.tabsBar, "TOP", 0, tabY)
        btn:SetPoint("BOTTOM", frame.tabsBar, "BOTTOM", 0, tabY)
        if prevTab then
            btn:SetPoint("LEFT", prevTab, "RIGHT", 4, 0)
        else
            btn:SetPoint("LEFT", frame.tabsBar, "LEFT", 0, 0)
        end
        btn.tabKey = def.key
        btn:SetScript("OnClick", function()
            if def.key == "whatsnew" then
                LPS:PanelSetMode("whatsnew")
            else
                LPS:PanelSetMode("settings")
                LPS:PanelShowPage(def.key == "window" and WINDOW_PAGE
                    or (frame._lastAddonPage or (pageOrder[1] and pageOrder[1].key)))
            end
        end)
        frame.topTabs[def.key] = btn
        prevTab = btn
    end
    LPS:PanelLayoutTabs()

    -- Тело: список категорий слева, настройки в центре, инфо-панель справа.
    frame.body = CreateFrame("Frame", nil, frame)
    frame.body:SetPoint("TOPLEFT", frame.tabsBar, "BOTTOMLEFT", -8, -2)
    frame.body:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)

    frame.nav = CreateFrame("Frame", nil, frame.body)
    frame.nav:SetPoint("TOPLEFT")
    frame.nav:SetPoint("BOTTOMLEFT")
    frame.nav:SetWidth(NAV_WIDTH)
    LPS:ThemeCornerFill(frame.nav, "nav", (LPS:ThemeGet()).windowRadius)
    frame.nav.divider = frame.nav:CreateTexture(nil, "ARTWORK")
    frame.nav.divider:SetPoint("TOPRIGHT", frame.nav, "TOPRIGHT", 0, 0)
    frame.nav.divider:SetPoint("BOTTOMRIGHT", frame.nav, "BOTTOMRIGHT", 0, 0)
    frame.nav.divider:SetWidth(1)
    LPS:ApplyTextureColor(frame.nav.divider, "border", 0.8)

    frame.info = CreateFrame("Frame", nil, frame.body)
    frame.info:SetPoint("TOPRIGHT")
    frame.info:SetPoint("BOTTOMRIGHT")
    frame.info:SetWidth(INFO_WIDTH)
    LPS:ThemeCornerFill(frame.info, "nav", (LPS:ThemeGet()).windowRadius)
    frame.info.divider = frame.info:CreateTexture(nil, "ARTWORK")
    frame.info.divider:SetPoint("TOPLEFT", frame.info, "TOPLEFT", 0, 0)
    frame.info.divider:SetPoint("BOTTOMLEFT", frame.info, "BOTTOMLEFT", 0, 0)
    frame.info.divider:SetWidth(1)
    LPS:ApplyTextureColor(frame.info.divider, "border", 0.8)
    frame.info.title = frame.info:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.info.title.themeRole = "heading"
    frame.info.title:SetPoint("TOPLEFT", frame.info, "TOPLEFT", 10, -10)
    frame.info.title:SetPoint("TOPRIGHT", frame.info, "TOPRIGHT", -10, -10)
    frame.info.title:SetJustifyH("LEFT")
    frame.info.title:SetWordWrap(true)
    frame.info.title:SetText(L.INFO_PANEL_TITLE or "")
    LPS:ApplyFontColor(frame.info.title, "accentGold")
    frame.info.body = frame.info:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.info.body:SetPoint("TOPLEFT", frame.info.title, "BOTTOMLEFT", 0, -6)
    frame.info.body:SetPoint("TOPRIGHT", frame.info, "TOPRIGHT", -10, -6)
    frame.info.body:SetJustifyH("LEFT")
    frame.info.body:SetWordWrap(true)
    frame.info.body:SetText("")
    LPS:ApplyFontColor(frame.info.body, "textMuted")

    frame.navButtons = {}
    local navY = -8
    for _, def in ipairs(pageOrder) do
        local btn = LPS:CreateNavButton(frame.nav, (def.labelKey and LPS.L[def.labelKey]) or def.label)
        btn:SetPoint("TOPLEFT", frame.nav, "TOPLEFT", 0, navY)
        btn:SetPoint("TOPRIGHT", frame.nav, "TOPRIGHT", -1, navY)
        btn:SetScript("OnClick", function()
            LPS:PanelSetMode("settings")
            LPS:PanelShowPage(def.key)
        end)
        -- Путь в реестре НОВИНКА: у страниц дерева ключ «tree_show» — убираем префикс.
        local newPath = def.key
        if newPath then newPath = newPath:match("^tree_(.+)$") or newPath end
        btn.newPath = newPath
        if LPS.HasNewInPath and LPS:HasNewInPath(newPath) then
            btn.newBadge = LPS:CreateNewBadge(btn)
            -- Метка сразу за видимым текстом названия и чуть выше (как
            -- надстрочная); у текста убираем правый якорь, чтобы ширина была
            -- по содержимому, а не по всей кнопке.
            btn.text:ClearAllPoints()
            btn.text:SetPoint("LEFT", btn, "LEFT", 12, 0)
            btn.newBadge:SetPoint("LEFT", btn.text, "RIGHT", 6, 0)
            btn.newBadge:SetPoint("TOP", btn.text, "TOP", 0, 5)
            btn:HookScript("OnEnter", function(self)
                LPS:MarkOptionSeen(newPath)
                LPS:RefreshNewBadges()
            end)
        end
        frame.navButtons[def.key] = btn
        navY = navY - 28
    end

    frame.content = CreateFrame("Frame", nil, frame.body)
    frame.content:SetPoint("TOPLEFT", frame.nav, "TOPRIGHT", CONTENT_PAD, -CONTENT_PAD)
    frame.content:SetPoint("BOTTOMRIGHT", frame.info, "BOTTOMLEFT", -CONTENT_PAD, CONTENT_PAD)
    frame.content:SetScript("OnSizeChanged", function()
        LPS:PanelSyncPagesGeometry()
    end)
    frame.pageFrames = {}

    -- Представление «Что нового» (поверх тела).
    frame.news = BuildWhatsNewView(frame.body)

    frame.resizeHandle = CreateFrame("Button", nil, frame)
    frame.resizeHandle:SetSize(16, 16)
    frame.resizeHandle:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
    frame.resizeHandle:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    frame.resizeHandle:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    frame.resizeHandle:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    frame.resizeHandle:SetScript("OnMouseDown", function()
        frame:StartSizing("BOTTOMRIGHT")
    end)
    frame.resizeHandle:SetScript("OnMouseUp", function()
        frame:StopMovingOrSizing()
        LPS:PanelSaveFrameSize()
        if frame.news and frame.news:IsShown() then frame.news:Layout() end
    end)
    tinsert(UISpecialFrames, "ArpeksLPSConfigFrame")
    frame:SetScript("OnHide", function() end)
    LPS:ThemeApplyFonts(frame)
    LPS:PanelLayoutTabs()
    return frame
end

--- Ширина верхних вкладок под текущий шрифт (пересчёт после смены
--- темы/шрифтов и при создании окна).
function LPS:PanelLayoutTabs()
    if not frame or not frame.topTabs then return end
    for _, btn in pairs(frame.topTabs) do
        local tw = btn.text:GetStringWidth() or 0
        if tw < 1 then tw = 60 end
        btn:SetWidth(math.max(80, tw + 24))
    end
end
--- Подсветка активной верхней вкладки: «Настройки», «Окно» (страница window)
--- или «Что нового» (режим журнала).
function LPS:PanelSyncTopTabs()
    if not frame or not frame.topTabs then return end
    local news = (frame._mode == "whatsnew")
    local win = (not news and frame._activePage == WINDOW_PAGE)
    for key, btn in pairs(frame.topTabs) do
        btn:SetActive((key == "whatsnew" and news)
            or (key == "window" and win)
            or (key == "settings" and not news and not win))
    end
end
--- Видимость меток «НОВИНКА» по текущим отметкам: категории держат метку,
--- пока внутри есть непрочитанные новинки.
function LPS:RefreshNewBadges()
    if not frame then return end
    for _, btn in pairs(frame.navButtons or {}) do
        if btn.newBadge and btn.newPath then
            btn.newBadge:SetShown(LPS:HasNewInPath(btn.newPath))
        end
    end
end

--- Переключение режима: "settings" (основное окно) или "whatsnew" (журнал).
--- Представление «Что нового» — ребёнок тела, поэтому в режиме журнала скрываем
--- категории/настройки/инфо-панель, а не всё тело.
function LPS:PanelSetMode(mode)
    if not frame then return end
    local news = (mode == "whatsnew")
    frame._mode = mode
    if frame.nav then frame.nav:SetShown(not news) end
    if frame.content then frame.content:SetShown(not news) end
    if frame.info then frame.info:SetShown(not news) end
    if frame.news then frame.news:SetShown(news) end
    -- В журнале «Что нового» ручка изменения размера окна не нужна.
    if frame.resizeHandle then frame.resizeHandle:SetShown(not news) end
    LPS:PanelSyncTopTabs()
    if news and frame.news then
        frame.news:Layout()
    end
end

function LPS:PanelOnThemeChanged()
    local current = frame
    if not current or not current:IsShown() then
        if current then
            current:Hide()
        end
        frame = nil
        return
    end
    local page = current._activePage
    local lastAddonPage = current._lastAddonPage
    local point, relativeTo, relativePoint, x, y = current:GetPoint(1)
    current:Hide()
    frame = nil
    LPS:PanelShow()
    if frame and point then
        frame:ClearAllPoints()
        frame:SetPoint(point, relativeTo, relativePoint, x, y)
    end
    if page and pages[page] and frame._activePage ~= page then
        LPS:PanelShowPage(page)
        frame._lastAddonPage = lastAddonPage or frame._lastAddonPage
    end
end
function LPS:GetPageFrame(key)
    local container = frame.pageFrames[key]
    if container then return container end
    local def = pages[key]
    if not def then return nil end
    container = CreateFrame("Frame", nil, frame.content)
    container:SetAllPoints(frame.content)
    container:Hide()
    container.page = def.create(container) or {}
    LPS:ThemeApplyFonts(container)
    frame.pageFrames[key] = container
    return container
end
function LPS:PanelShowPage(key)
    if not frame or not pages[key] then return end
    for pageKey, container in pairs(frame.pageFrames) do
        if pageKey ~= key then
            container:Hide()
        end
    end
    for pageKey, btn in pairs(frame.navButtons) do
        btn:SetActive(pageKey == key)
    end
    local container = LPS:GetPageFrame(key)
    container:Show()
    LPS:PanelSyncPagesGeometry()
    if container.page.Refresh then
        container.page:Refresh()
    end
    frame._activePage = key
    if key ~= WINDOW_PAGE then
        frame._lastAddonPage = key
    end
    LPS:PanelSyncTopTabs()
end
function LPS:PanelRefreshActivePage()
    if not frame or not frame:IsShown() or not frame._activePage then return end
    local container = frame.pageFrames[frame._activePage]
    if container and container.page.Refresh then
        container.page:Refresh()
    end
end
function LPS:PanelGetFrame()
    return frame
end
function LPS:PinTopLeft()
    local left, top = frame:GetLeft(), frame:GetTop()
    if not left or not top then return nil end
    local scale = frame:GetScale()
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    return left * scale, top * scale
end
local SCALE_ANIM_TIME = 0.18
--- Плавно меняет масштаб окна и сохраняет значение в БД.
function LPS:PanelSetWindowScale(scale)
    if not frame or not scale then return end
    local db = LPS:GetDB()
    if db then
        db.uiOptions = db.uiOptions or {}
        db.uiOptions.scale = scale
    end
    local from = frame:GetScale()
    if math.abs(scale - from) < 0.001 then return end
    local screenLeft, screenTop = LPS:PinTopLeft()
    local elapsed = 0
    frame:SetScript("OnUpdate", function(self, dt)
        elapsed = elapsed + dt
        local t = math.min(elapsed / SCALE_ANIM_TIME, 1)
        local eased = 1 - (1 - t) * (1 - t)
        local s = from + (scale - from) * eased
        self:SetScale(s)
        if screenLeft then
            self:ClearAllPoints()
            self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", screenLeft / s, screenTop / s)
        end
        if t >= 1 then
            self:SetScript("OnUpdate", nil)
        end
    end)
end
function LPS:PanelSetMinimized(on)
    if not frame then return end
    on = on and true or false
    if (frame._minimized or false) == on then return end
    LPS:PinTopLeft()
    frame._minimized = on
    frame.tabsBar:SetShown(not on)
    frame.body:SetShown(not on)
    frame.resizeHandle:SetShown(not on and frame._mode ~= "whatsnew")
    if on then
        frame._expandedHeight = frame:GetHeight()
        if frame.SetResizeBounds then
            frame:SetResizeBounds(MIN_WIDTH, TITLE_HEIGHT + 2)
        end
        frame:SetHeight(TITLE_HEIGHT + 2)
    else
        frame:SetHeight(math.max(frame._expandedHeight or DEFAULT_HEIGHT, MIN_HEIGHT))
        if frame.SetResizeBounds then
            frame:SetResizeBounds(MIN_WIDTH, MIN_HEIGHT)
        end
    end
    frame.minBtn.icon:SetTexture(LPS:GetThemeArt() .. (on and "icon_chevron_down" or "icon_minus"))
end
function LPS:PanelOpen()
    LPS:PanelShow()
end
function LPS:PanelShow()
    if InCombatLockdown() then
        LPS:Print(L.CANNOT_OPEN_OPTIONS_DURING_COMBAT)
        return
    end
    LPS:CreateMainFrame()
    LPS:PanelApplyVersionColor()
    frame:SetFrameStrata("DIALOG")
    frame:SetFrameLevel(150)
    frame:SetScript("OnUpdate", nil)
    local db = LPS:GetDB()
    frame:SetScale((db and db.uiOptions and db.uiOptions.scale) or 1.0)
    LPS:PanelSetMinimized(false)
    frame:Show()
    LPS:PanelRefreshTheme()
    LPS:PanelSetMode("settings")
    LPS:PanelShowPage(frame._activePage or (pageOrder[1] and pageOrder[1].key))
    LPS:PanelSyncPagesGeometry()
    LPS:PanelRefreshActivePage()
end
function LPS:PanelHide()
    if frame then
        frame:Hide()
    end
end
function LPS:PanelToggle()
    if frame and frame:IsShown() then
        LPS:PanelHide()
    else
        LPS:PanelShow()
    end
end
function LPS:PanelIsShown()
    return frame and frame:IsShown()
end

--- Инфо-панель: показать название и описание наведённой строки настроек.
function LPS:PanelSetInfo(label, desc)
    if not frame or not frame.info then return end
    frame.info.title:SetText(label or "")
    frame.info.body:SetText(desc or "")
end

LPS:ThemeOnChange(LPS.PanelOnThemeChanged)