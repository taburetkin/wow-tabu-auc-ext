# tabu-auc-ext

## 1.5.4

- The auction price in the tooltip can be the clean price, the price after the cut, either of those with the cut in parentheses, or the price after the cut with the clean price in parentheses. It starts as the price after the cut. The time stays in the last parentheses. Hold Shift for 15%.

## 1.5.3

- Sharing a scanned price is on again. The addon sends the clean unit price, the number in the sell box, and saves that same number.
- A price from another player on this auction house replaces the saved price. The tooltip still shows what you keep after a 5% cut, or 15% while Shift is held.
- The same item is not sent again for 5 minutes.
- A trash coin shows on a bag item that is not worth listing, even when the auction house and the vendor are closed.

## 1.5.2

- Sharing a scanned price with other players is turned off. A price from your own scan is still saved and still shows in the tooltip.
- The game does not allow addon messages in a custom chat channel. A price sent that way never arrived, and the client said the operation is not permitted.
- This version keeps sharing off. It comes back in a later version after the game allows addon messages in a custom chat channel again. There is no date yet.

## 1.5.1

- The last auction price is kept for your region and ruleset, and separately for Alliance and Horde. A price from the other faction is not kept.
- The realm name on this game is blank, so a scan could not save a price and the tooltip stayed empty. That scan now saves.
- An option shows the full stack in the tooltip: quantity times the unit price, minus the cut. It starts off. Off, the line stays the price of one item after the cut.

## 1.5.0

- A price learned at the auction house is shared with other players who use this addon on the same realm, and a price they learn is remembered here.
- A price from another realm is not kept. If another player has a newer version, the chat says this copy is out of date.

## 1.4.0

- A bag item is trash when the gold you keep after a 5% cut is not above the vendor price. An equal price counts. A setting asks for extra profit above the vendor, from 0 to 100 copper, and starts at 1. Exactly the amount you set is still worth listing.
- That 5% is used at a goblin auction house and at a vendor as well. A goblin price, the red suggested price, a different affix, and a different item level are not saved.
- While the auction house is open, that trash stays bright and gets a junk coin. Items that cannot be listed are dimmed. Gray items can be dimmed too. Both options start on.
- At a vendor, the same coin is drawn on that trash. Gray items keep the coin the game already draws. Sell Junk sells only gray items until you turn on an option that also sells our trash. The option starts off. With it on, the button can be used even when there is no gray junk. Buyback still keeps the last 12 sales.
- Alt and right-click overrides the price for that exact item. The same click again clears the override, and the price decides. The click can be changed in the options.
- While an override is on, the tooltip adds a red line: Manually marked as trash, or Manually marked as NO trash. While the auction house or a vendor is open, the tooltip also names the click that clears or sets trash.
- A unit price from the auction search is remembered and shown in the item tooltip as Auc price: the gold you would keep after 5%, or 15% while Shift is held, then the hours or days since that search in parentheses. Both options start on. The red suggested price is not saved. Remembered prices do not fill the sell box.

## 1.3.2

- Clicking an item no longer makes Blizzard report that tabu-auc-ext blocked the action. Taking the item back out of the sell slot picks it up again.

## 1.3.1

- Selling an item to a vendor no longer reports an addon error when the unit price option is on. A buyback tooltip has no bag slot, so the unit price is skipped there.

## 1.3.0

- A listing of this affix is purple. The cheapest listing of the same item, when this affix is absent, is blue. Vendor times 1.5 is red.
- Item tooltips can show a unit vendor price, drawn like Sell Price, when the stack is larger than one. The option is off until turned on in the tabu-auc-ext category.
- An item with no listings at all takes the auction house's suggested price: vendor price times 1.5, rounded up to the next silver. The digits are red, and the tooltip says the item is not listed.
- The multiplier options and remembered prices are gone.

## 1.2.1

- Using an item outside the auction house no longer reports an addon error. The sell price updates only while the auction window is open.

## 1.2.0

- Gear with an affix is priced from that affix. A Nobles Brand of the Sorcerer takes the cheapest Sorcerer listing, not the cheapest Nobles Brand of any other suffix.
- The unit-price digits show where the number came from. Blue is the lowest buyout for this affix. White is the auction house minimum. Purple is the last price you typed for this item. Orange is the vendor price times your multiplier. Hover the digits for the same note.
- A price is remembered only after you change the field yourself and the auction is created.
- Options, category tabu-auc-ext, sets that multiplier for weapons, armor, consumables, reagents, recipes, bags, and everything else. The default is 2, twice the vendor price. Type the number or use the slider. Herbs, cloth, and ore count as reagents.

## 1.1.1

- Goblin and other neutral auctioneers show the house cut and the amount you receive. The cut at those houses is 15%.

## 1.1.0

- The auction total stays the auction total. House cut and the amount you receive are separate rows under it, and the vendor comparison stays beside the amount you receive.
- French, German, Spanish, and Portuguese labels are included.
- The buyout checkbox stays in the bottom-left corner of the sell frame, and the post button stays in the bottom-right. Choosing an item no longer moves them.
- When the vendor difference is at least 1 gold, only the gold is shown, so the row stays inside the frame. Hover the difference for the exact amount.
