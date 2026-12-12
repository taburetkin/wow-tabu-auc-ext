local _, ns = ...

if GetLocale() ~= "frFR" then
	return
end

-- Same column as Dépôt. "Commission" is the sale cut, not the listing deposit.
ns.L.CUT_LABEL = "Commission"
-- Replaces the Prix total label. This is the gold left after the cut.
ns.L.RECEIVE_LABEL = "Vous recevez"
ns.L.PRICE_BLIZZARD = "Minimum de l'hôtel des ventes."
ns.L.PRICE_EXACT = "Prix le plus bas pour ce suffixe."
ns.L.PRICE_TYPE = "Aucune annonce pour ce suffixe, donc ceci est le minimum par défaut de cet objet."
ns.L.PRICE_SUGGESTED = "Cet objet n'est pas en vente. L'hôtel des ventes propose son propre minimum."
ns.L.UNIT_PRICE = "Prix unitaire"
ns.L.UNIT_PRICE_OPTION = "Prix unitaire dans l'infobulle"
ns.L.UNIT_PRICE_OPTION_TIP = "Si la pile contient plus d'un objet, afficher le prix marchand d'un seul objet, comme le prix de vente."
ns.L.OPTIONS_UNAVAILABLE = "Impossible d'enregistrer le réglage du prix unitaire."
-- Draft. Not reviewed by a speaker.
ns.L.DIM_BAGS_OPTION = "Assombrir les objets pendant que l'hôtel des ventes est ouvert"
ns.L.DIM_BAGS_OPTION_TIP = "Tant que l'hôtel des ventes est ouvert, les objets de vos sacs qui ne peuvent pas être mis en vente sont assombris comme ceux qui ne correspondent pas à la recherche."
ns.L.DIM_POOR_OPTION = "Assombrir aussi les objets gris"
ns.L.DIM_POOR_OPTION_TIP = "Les objets de qualité médiocre sont aussi assombris, même s'ils peuvent être mis en vente. Modifiable seulement si l'assombrissement est activé."
-- Draft. Not reviewed by a speaker.
ns.L.AUC_PRICE = "Prix HV"
-- Draft. Not reviewed by a speaker.
ns.L.AUC_PRICE_HOURS = "%d h"
-- Draft. Not reviewed by a speaker.
ns.L.AUC_PRICE_DAYS = "%dj"
ns.L.REMEMBER_PRICE_OPTION = "Mémoriser le dernier prix de vente"
ns.L.REMEMBER_PRICE_OPTION_TIP = "Quand la recherche de l'hôtel des ventes inscrit un prix unitaire, il est enregistré pour cet objet exact. Le prix suggéré n'est pas enregistré."
ns.L.SHOW_PRICE_OPTION = "Afficher le dernier prix de vente dans l'infobulle"
ns.L.SHOW_PRICE_OPTION_TIP = "« Prix HV » vient du prix brut enregistré. L'option ci-dessous choisit la ligne. Maintenez Maj pour 15 %. Modifiable seulement si la mémorisation est activée."
-- Draft. Not reviewed by a speaker.
ns.L.AUC_PRICE_STYLE_OPTION = "Affichage du prix d'enchère"
ns.L.AUC_PRICE_STYLE_OPTION_TIP = "Brut est le prix enregistré. Après commission est ce qui reste. Le nombre entre parenthèses est le montant de la commission ou le prix brut. Le délai reste dans les dernières parenthèses. Maintenez Maj pour 15 %."
ns.L.AUC_PRICE_STYLE_CLEAN = "Prix brut"
ns.L.AUC_PRICE_STYLE_CUT = "Après commission"
ns.L.AUC_PRICE_STYLE_CUT_COMMISSION = "Après commission (montant)"
ns.L.AUC_PRICE_STYLE_CUT_CLEAN = "Après commission (prix brut)"
ns.L.AUC_PRICE_STYLE_CLEAN_COMMISSION = "Prix brut (montant)"
-- Draft. Not reviewed by a speaker.
ns.L.SHOW_FULL_PRICE_OPTION = "Afficher le prix d'enchère complet"
ns.L.SHOW_FULL_PRICE_OPTION_TIP = "Activé, la ligne porte sur toute la pile. Désactivé, sur un seul objet. L'option au-dessus choisit la forme. Maintenez Maj pour 15 %. Modifiable seulement si l'affichage du prix est activé."
-- Draft. Not reviewed by a speaker.
ns.L.TRASH_PROFIT_OPTION = "Profit minimum au-dessus du vendeur"
ns.L.TRASH_PROFIT_OPTION_TIP = "Cuivre de profit exigé en plus du prix du vendeur. Un prix égal est toujours du rebut : le dépôt peut être perdu, une vente au vendeur non. 0 n'ajoute rien à cela. 15 compte tout profit inférieur à 15 cuivres."
-- Draft. Not reviewed by a speaker.
ns.L.SELL_TRASH_OPTION = "Vendre notre rebut avec la camelote"
ns.L.SELL_TRASH_OPTION_TIP = "Confirmer « Vendre la camelote » vend aussi les objets que l'addon compte comme rebut. Désactivé au départ : vous les vendez à la main. Activé, le bouton peut être pressé même sans camelote grise. Le gris reste vendu par le jeu. Le rachat garde les 12 dernières ventes."
ns.L.TRASH_CLICK_OPTION = "Clic pour basculer le rebut"
ns.L.TRASH_CLICK_OPTION_TIP = "Ce clic remplace le prix pour le même objet, niveau, suffixe et mascotte. Le même clic encore une fois retire ce choix, et le prix décide. Par défaut, Alt et clic droit. Un clic déjà utilisé pour diviser, lier, essayer ou sertir ne change pas la marque."
ns.L.TRASH_CLICK_ALT_RIGHT = "Alt + clic droit"
ns.L.TRASH_CLICK_CTRL_RIGHT = "Ctrl + clic droit"
ns.L.TRASH_CLICK_SHIFT_RIGHT = "Maj + clic droit"
ns.L.TRASH_CLICK_SHIFT_ALT_RIGHT = "Maj + Alt + clic droit"
ns.L.TRASH_CLICK_RIGHT = "Clic droit"
ns.L.MARK_TRASH = "Marqué à la main comme rebut"
ns.L.MARK_NOT_TRASH = "Marqué à la main comme PAS un rebut"
ns.L.TRASH_CLICK_HINT = "%s — retirer le rebut / marquer comme rebut"
-- Draft. Not reviewed by a speaker.
ns.L.OUTDATED_ADDON = "tabu-auc-ext est obsolète. Une version plus récente est disponible sur CurseForge."
-- Draft. Not reviewed by a speaker.
ns.L.SHARE_HEARD = "%s[%s]: %s - %s"
ns.L.SHARE_SENT = "%s - %s"
-- Draft. Not reviewed by a speaker.
ns.L.SHARE_SEND_RESULT = "Résultat de l'envoi sur le canal : %s"
-- Draft. Not reviewed by a speaker.
ns.L.SHARE_SEND_QUIET = "Pas d'envoi : l'objet %s a déjà été partagé"
-- Draft. Not reviewed by a speaker.
ns.L.SHARE_SEND_WAITING = "Pas encore d'envoi : le canal de l'addon n'est pas prêt (%s)"
-- Draft. Not reviewed by a speaker.
ns.L.SHARE_CHANNEL_JOINED = "Connexion au canal de l'addon %s"
-- Draft. Not reviewed by a speaker.
ns.L.SHARE_CHANNEL_FAILED = "Échec de la connexion au canal de l'addon %s"
-- Draft. Not reviewed by a speaker.
ns.L.FORGET_PRICE_HINT = "Ctrl + Alt efface le prix d'enchère mémorisé"
