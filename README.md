**Location Plus** – standalone World of Warcraft addon that enhances player location and zone information without requiring ElvUI. Provides detailed coordinates, customizable tooltips, and useful info about the surrounding area, making it easy to track zones, dungeons, raids, and more.

**Features:**

*   Display of the player's location in a movable frame
*   Many useful information frames. You can add up to **3** frames on __each side__.
*   <span>A detailed tooltip with information about:</span>
    *   <span>Continent and zone</span>
    *   <span>Subzone</span>
    *   <span>Dungeons, raids, and PvP zones in the current zone</span>
    *   <span>Recommended zones and dungeons by character level</span>
    *   <span>Profession tracking</span>
    *   <span>Fishing skill level and the player's fishing level for the zone</span>
    *   <span>Battle pet levels in the zone</span>  
        <span>and much more</span>

**Click actions:**

*   __Left Click__: Toggle World Map
*   __Shift + Click__: Send your location in chat
*   __Right Click__: Open addon configuration

**Manual installation:**

1.  Download and unzip the addon into your World of Warcraft folder.
    
    <div class="spoiler"><p><code>World of Warcraft/<strong>[_retail_, _forever_, _classic_, _classic_era_, _anniversary_]</strong>/Interface/AddOns/<span style="text-decoration:underline">LocationPlus</span>/</code></p></div>
    
2.  Restart the game or type `/reload` in chat.
    

**Credits:**

*   Original concept inspired by [ElvUI Location Plus](https://www.curseforge.com/wow/addons/elvui-location-plus)
*   Thank you to the WoW add‑on development community for the tips and examples
*   Special thanks to contributors who helped with localization and testing

***

**Location Plus** — автономный аддон для World of Warcraft, который улучшает отображение локации и зоны игрока, не требуя ElvUI. Показывает точные координаты, настраиваемые подсказки и полезную информацию о текущей зоне, подземельях и рейдах.

**Возможности:**

*   Отображение локации игрока во фрейме, который можно перемещать
*   Много полезных фреймов с информацией. Можно добавить до **3** фреймов с __каждой__ стороны.
*   Детализированная подсказка с информацией о:
    *   Континенте и зоне
    *   Подзоне
    *   Подземельях, рейдах и PvP-зонах в текущей зоне
    *   Рекомендуемых зонах и подземельях по уровню персонажа
    *   Отслеживание профессий
    *   Уровне рыбалки и уровне игрока в рыбалке для зоны
    *   Уровнях боевых питомцев в зоне  
        и многое другое

**Действия по клику:**

*   __ЛКМ__: открыть/закрыть карту
*   __Shift + ЛКМ:__ отправить координаты в чат
*   __ПКМ__: конфигурация аддона

**Ручная установка:**

1.  Скачайте и распакуйте аддон в папку с игрой.
    
    <div class="spoiler"><p><code>World of Warcraft/<strong>[_retail_, _forever_, _classic_, _classic_era_, _anniversary_]</strong>/Interface/AddOns/<span style="text-decoration:underline">LocationPlus</span>/</code></p></div>
    
2.  Перезагрузите игру или введите `/reload` в чат.

 

**Благодарности:**

*   Концепт вдохновлён [ElvUI Location Plus](https://www.curseforge.com/wow/addons/elvui-location-plus)
*   Спасибо сообществу разработчиков WoW-аддонов за советы и примеры
*   Особая благодарность участникам, помогавшим с локализацией и тестированием

---

## Разработчикам: подсказки и картинки в окне настроек

**Подсказка (описание).** В окне настроек описание пункта показывается в правой инфо-панели при наведении (тултипы не используются). Описание задаётся в дереве настроек (`Game/Options/Pages/*.lua`) в поле `desc` узла, название — в поле `name`:

```lua
locCoords = {
    order = 4,
    type = "toggle",
    name = L.LOC_COORDS,        -- название пункта
    desc = L.LOC_COORDS_DESC,   -- описание для инфо-панели
    get = function() return LPS:GetOptionDB().show.locCoords end,
    set = function(_, v) LPS:GetOptionDB().show.locCoords = v end,
},
```

Тексты локализуются: ключи (`L.LOC_COORDS`, `L.LOC_COORDS_DESC`) добавляются в `Locales/*.lua` (ruRU, enUS и остальные локали).

**Картинка.** Строка-картинка добавляется в дерево узлом типа `image` — пример с логотипом, вкладка «О модификации» (`Game/Options/Pages/about.lua`):

```lua
aboutLogo = {
    order = 2,
    type = "image",
    file = "Interface\\AddOns\\LocationPlus\\Media\\Logo-Modern.png",
    width = 64,   -- размер блока на экране, по умолчанию 64×64
    height = 64,
},
```

**Формат и размер.** PNG с альфа-каналом (прозрачность) — рекомендуемый и основной формат для иконок настроек. Аддон вписывает картинку в блок `width × height` с сохранением пропорций, поэтому исходник стоит держать квадратным и в два раза больше блока: рекомендуемый размер — **128×128** для стандартного блока 64×64 (не будет мылить при масштабировании интерфейса). Путь в `file` — от папки AddOns: `Interface\AddOns\LocationPlus\...`.
