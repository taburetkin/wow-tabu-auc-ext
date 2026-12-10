# tabu-auc-ext implementation matrix

- Updated: 2026-12-10
- Requirements: `docs/requirements.md`

| Slice | REQ | Files | Status | Validation |
|---|---|---|---|---|
| Строка комиссии 5% / 15% от количества × цены | REQ-001 … REQ-007 | `Core.lua` | implemented | Хук перенесён на `ItemSellFrame` и `CommoditiesSellFrame`. `node --test test/Core.test.js`. В клиенте после правки не запускалось. |
| Французские подписи | REQ-007 | `Locales/frFR.lua`, `tabu-auc-ext.toc` | implemented | `node --test test/Core.test.js`. В клиенте frFR не запускалось. Перевод черновой. |
| Немецкие подписи | REQ-007 | `Locales/deDE.lua`, `tabu-auc-ext.toc` | implemented | `node --test test/Core.test.js`. В клиенте deDE не запускалось. Перевод черновой. |
| Испанские и португальская подписи | REQ-007 | `Locales/esES.lua`, `Locales/esMX.lua`, `Locales/ptBR.lua`, `tabu-auc-ext.toc` | implemented | `node --test test/Core.test.js`. В клиентах esES, esMX и ptBR не запускалось. Перевод черновой. |
| Две строки под штатным итогом | REQ-003, REQ-008, REQ-011 | `Core.lua` | implemented | `node --test test/Core.test.js`. В клиенте после правки не запускалось. |
| Нейтральный гоблин без тега фракции | REQ-004, REQ-005 | `Core.lua` | implemented | `node --test test/Core.test.js`. В клиенте после правки не переоткрывалось. |
| Цена за штуку в подсказке | REQ-012 | `UnitPrice.lua`, `Locales`, `tabu-auc-ext.toc` | implemented | `node --test test/UnitPrice.test.js`. В клиенте не открывалось. |
| Непродаваемые и серые по качеству предметы в сумке, две галочки | REQ-013 | `BagSell.lua`, `UnitPrice.lua`, `Locales` | implemented | `node --test test/BagSell.test.js test/UnitPrice.test.js`. После объявления лота затемнение держится по видимости окна аукциона и повторно наносится на следующем кадре. В клиенте после этой правки не смотрелось. |
| Последняя цена продажи в подсказке | REQ-014 | `LastPrice.lua`, `SellPrice.lua`, `UnitPrice.lua`, `Locales`, `info.txt` | implemented | По умолчанию цена одной штуки после комиссии. Галочка `showFullAuctionPrice` показывает пачку: количество × цена − комиссия. `node --test test/LastPrice.test.js test/Locales/Base.test.js`. В клиенте не смотрелось. |
| Треш, если на руки меньше торговца | REQ-015 | `LastPrice.lua`, `SellPrice.lua`, `BagSell.lua`, `Core.lua`, `info.txt` | implemented | `node --test test/LastPrice.test.js test/BagSell.test.js`. В клиенте не смотрелось. |
| Монетка треша у вендора с кнопкой продажи мусора | REQ-016 | `BagSell.lua`, `Core.lua`, `info.txt` | implemented | `node --test test/BagSell.test.js test/Core.test.js`. В клиенте монетка не появилась: процент треша был привязан к последнему дому. |
| Треш и память цены только с 5% | REQ-014, REQ-015, REQ-016 | `LastPrice.lua`, `SellPrice.lua`, `BagSell.lua`, `Core.lua`, `info.txt` | implemented | `node --test test/LastPrice.test.js test/BagSell.test.js test/Core.test.js`. В клиенте не смотрелось. |
| Иконка треша на аукционе без затемнения | REQ-015 | `BagSell.lua`, `info.txt` | implemented | Своя текстура `bags-junkcoin`. Иконка ячейки Blizzard на аукционе сразу прячется, поэтому монетка на ней не держалась. `node --test test/BagSell.test.js`. В клиенте не смотрелось. |
| Продажа нашего треша и клик-переключатель | REQ-017 | `BagSell.lua`, `LastPrice.lua`, `Locales`, `info.txt` | implemented | Клик сумки не хукается. Пока закрыты и вендор, и аукцион, аддон сумки не трогает, покупка ячейки банка не блокируется. `node --test test/BagSell.test.js`. В клиенте не смотрелось. |
| Обмен котировкой в канале аддона | REQ-018 | `PriceShare.lua`, `LastPrice.lua`, `Locales`, `tabu-auc-ext.toc` | implemented | Котировка хранится по миру. Пустое имя мира заменяется регионом и набором правил, не номером из GUID. К ключу добавляется сторона: Альянс и Орда не делят цену. Чужой мир из сообщения не пишется. Старая котировка без мира не читается. `node --test test/PriceShare.test.js test/LastPrice.test.js test/Locales/Base.test.js`. Два клиента в канале не проверялись. В рабочей копии входящая цена печатается, в опубликованной нет. В клиенте эта строка не смотрелась. В 1.5.2 отправка выключена: клиент запрещает сообщения аддона в свой канал. Приём оставлен. Следующий патч включит отправку после разрешения клиента, даты нет. `info.txt` для 1.5.2 правит Shared prices. Summary без изменений. |

## Checkpoint

- Revision: патч 1.1.1. Нейтральный аукционист без тега фракции читается по реакции и по текущей цели.
- Last verified: пользователь подтвердил, что у гоблина строки появляются. `node --test test/Core.test.js`.
- Next: нет.
- Open: точный возврат `UnitFactionGroup` у гоблина по-прежнему не снят. Сверка суммы 15% по медякам в клиенте не записана.
