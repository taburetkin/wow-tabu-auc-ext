local _, ns = ...

if GetLocale() ~= "deDE" then
	return
end

-- Same column as Anzahlung. "Provision" is the sale cut, not the listing deposit.
ns.L.CUT_LABEL = "Provision"
-- Replaces the Gesamtpreis label. This is the gold left after the cut.
ns.L.RECEIVE_LABEL = "Ihr erhaltet"
ns.L.PRICE_BLIZZARD = "Minimum des Auktionshauses."
ns.L.PRICE_EXACT = "Niedrigster Preis für diese Eigenschaft."
ns.L.PRICE_TYPE = "Keine Angebote für diese Eigenschaft, daher ist dies der Standardmindestpreis für diesen Gegenstand."
ns.L.PRICE_SUGGESTED = "Dieser Gegenstand ist nicht gelistet. Das Auktionshaus schlägt sein eigenes Minimum vor."
ns.L.UNIT_PRICE = "Stückpreis"
ns.L.UNIT_PRICE_OPTION = "Stückpreis im Tooltip"
ns.L.UNIT_PRICE_OPTION_TIP = "Wenn ein Stapel mehr als einen Gegenstand enthält, den Händlerpreis für einen Gegenstand anzeigen, wie den Verkaufspreis."
ns.L.OPTIONS_UNAVAILABLE = "Die Stückpreis-Einstellung konnte nicht registriert werden."
-- Draft. Not reviewed by a speaker.
ns.L.DIM_BAGS_OPTION = "Gegenstände abdunkeln, solange das Auktionshaus offen ist"
ns.L.DIM_BAGS_OPTION_TIP = "Solange das Auktionshaus offen ist, werden Gegenstände in Euren Taschen, die nicht eingestellt werden können, so abgedunkelt wie Gegenstände, die nicht zur Suche passen."
ns.L.DIM_POOR_OPTION = "Graue Gegenstände ebenfalls abdunkeln"
ns.L.DIM_POOR_OPTION_TIP = "Gegenstände schlechter Qualität werden ebenfalls abgedunkelt, auch wenn sie eingestellt werden können. Änderbar nur, solange das Abdunkeln aktiv ist."
-- Draft. Not reviewed by a speaker.
ns.L.AUC_PRICE = "AH-Preis"
-- Draft. Not reviewed by a speaker.
ns.L.AUC_PRICE_HOURS = "%d Std."
-- Draft. Not reviewed by a speaker.
ns.L.AUC_PRICE_DAYS = "%dT"
ns.L.REMEMBER_PRICE_OPTION = "Letzten Verkaufspreis merken"
ns.L.REMEMBER_PRICE_OPTION_TIP = "Trägt die Auktionssuche einen Stückpreis ein, wird er für genau diesen Gegenstand gespeichert. Der vorgeschlagene Preis wird nicht gespeichert."
ns.L.SHOW_PRICE_OPTION = "Letzten Verkaufspreis im Tooltip anzeigen"
ns.L.SHOW_PRICE_OPTION_TIP = "„AH-Preis“ kommt vom gespeicherten reinen Preis. Die Option darunter wählt die Zeile. Umschalt hält 15 %. Änderbar nur, solange das Merken aktiv ist."
-- Draft. Not reviewed by a speaker.
ns.L.AUC_PRICE_STYLE_OPTION = "Anzeige des Auktionspreises"
ns.L.AUC_PRICE_STYLE_OPTION_TIP = "Rein ist der gespeicherte Preis. Nach Provision ist der Betrag, der bleibt. Die Zahl in Klammern ist die Höhe der Provision oder der reine Preis. Die Zeit bleibt in den letzten Klammern. Umschalt hält 15 %."
ns.L.AUC_PRICE_STYLE_CLEAN = "Reiner Preis"
ns.L.AUC_PRICE_STYLE_CUT = "Nach Provision"
ns.L.AUC_PRICE_STYLE_CUT_COMMISSION = "Nach Provision (Höhe)"
ns.L.AUC_PRICE_STYLE_CUT_CLEAN = "Nach Provision (reiner Preis)"
ns.L.AUC_PRICE_STYLE_CLEAN_COMMISSION = "Reiner Preis (Höhe)"
-- Draft. Not reviewed by a speaker.
ns.L.SHOW_FULL_PRICE_OPTION = "Vollen Auktionspreis anzeigen"
ns.L.SHOW_FULL_PRICE_OPTION_TIP = "Ein: die Zeile gilt für den ganzen Stapel. Aus: für ein Stück. Die Option darüber wählt die Form. Umschalt hält 15 %. Änderbar nur, solange der Preis angezeigt wird."
-- Draft. Not reviewed by a speaker.
ns.L.TRASH_PROFIT_OPTION = "Mindestgewinn über dem Händler"
ns.L.TRASH_PROFIT_OPTION_TIP = "Kupfer Gewinn, den Ihr über dem Händlerpreis verlangt. Ein gleicher Preis ist immer Plunder: Die Anzahlung kann verloren gehen, ein Händlerverkauf nicht. 0 fordert nichts darüber hinaus. 15 zählt jeden Gewinn unter 15 Kupfer."
-- Draft. Not reviewed by a speaker.
ns.L.SELL_TRASH_OPTION = "Unseren Plunder mit dem Schrott verkaufen"
ns.L.SELL_TRASH_OPTION_TIP = "Die Bestätigung „Schrott verkaufen“ verkauft auch Gegenstände, die das Addon als Plunder zählt. Anfangs aus: die verkauft Ihr von Hand. Ist sie an, lässt sich die Schaltfläche auch ohne grauen Schrott drücken. Graues verkauft weiter das Spiel. Der Rückkauf merkt sich die letzten 12 Verkäufe."
ns.L.TRASH_CLICK_OPTION = "Klick zum Umschalten von Plunder"
ns.L.TRASH_CLICK_OPTION_TIP = "Dieser Klick setzt den Preis für denselben Gegenstand, dieselbe Stufe, dieselbe Eigenschaft und dasselbe Haustier außer Kraft. Derselbe Klick noch einmal hebt das auf, und der Preis entscheidet. Voreinstellung ist Alt und Rechtsklick. Ein Klick, mit dem das Spiel schon teilt, verlinkt, anprobiert oder sockelt, ändert die Markierung nicht."
ns.L.TRASH_CLICK_ALT_RIGHT = "Alt + Rechtsklick"
ns.L.TRASH_CLICK_CTRL_RIGHT = "Strg + Rechtsklick"
ns.L.TRASH_CLICK_SHIFT_RIGHT = "Umschalt + Rechtsklick"
ns.L.TRASH_CLICK_SHIFT_ALT_RIGHT = "Umschalt + Alt + Rechtsklick"
ns.L.TRASH_CLICK_RIGHT = "Rechtsklick"
ns.L.MARK_TRASH = "Von Hand als Plunder markiert"
ns.L.MARK_NOT_TRASH = "Von Hand als KEIN Plunder markiert"
ns.L.TRASH_CLICK_HINT = "%s — Plunder aufheben / als Plunder markieren"
-- Draft. Not reviewed by a speaker.
ns.L.OUTDATED_ADDON = "tabu-auc-ext ist veraltet. Eine neuere Version gibt es auf CurseForge."
-- Draft. Not reviewed by a speaker.
ns.L.SHARE_HEARD = "%s[%s]: %s - %s"
ns.L.SHARE_SENT = "%s - %s"
-- Draft. Not reviewed by a speaker.
ns.L.SHARE_SEND_RESULT = "Ergebnis der Kanalübertragung: %s"
-- Draft. Not reviewed by a speaker.
ns.L.SHARE_SEND_QUIET = "Kein Versand: Gegenstand %s wurde kürzlich geteilt"
-- Draft. Not reviewed by a speaker.
ns.L.SHARE_SEND_WAITING = "Noch kein Versand: der Addon-Kanal ist nicht bereit (%s)"
-- Draft. Not reviewed by a speaker.
ns.L.SHARE_CHANNEL_JOINED = "Mit dem Addon-Kanal %s verbunden"
-- Draft. Not reviewed by a speaker.
ns.L.SHARE_CHANNEL_FAILED = "Verbindung mit dem Addon-Kanal %s fehlgeschlagen"
-- Draft. Not reviewed by a speaker.
ns.L.FORGET_PRICE_HINT = "Strg + Alt löscht den gemerkten Auktionspreis"
