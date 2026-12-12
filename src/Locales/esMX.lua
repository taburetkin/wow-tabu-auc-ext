local _, ns = ...

if GetLocale() ~= "esMX" then
	return
end

-- Same column as Depósito. "Comisión" is the sale cut, not the listing deposit.
-- These two labels match esES; the wording is the same in both Spanish clients.
ns.L.CUT_LABEL = "Comisión"
-- Replaces the Precio total label. This is the gold left after the cut.
ns.L.RECEIVE_LABEL = "Recibes"
ns.L.PRICE_BLIZZARD = "Mínimo de la casa de subastas."
ns.L.PRICE_EXACT = "Precio más bajo de este afijo."
ns.L.PRICE_TYPE = "No hay subastas de este afijo, así que este es el mínimo predeterminado de este objeto."
ns.L.PRICE_SUGGESTED = "Este objeto no está a la venta. La casa de subastas propone su propio mínimo."
ns.L.UNIT_PRICE = "Precio por unidad"
ns.L.UNIT_PRICE_OPTION = "Precio por unidad en la descripción"
ns.L.UNIT_PRICE_OPTION_TIP = "Si la pila tiene más de un objeto, mostrar el precio del vendedor de uno solo, igual que el precio de venta."
ns.L.OPTIONS_UNAVAILABLE = "No se pudo registrar el ajuste del precio por unidad."
-- Draft. Not reviewed by a speaker.
ns.L.DIM_BAGS_OPTION = "Atenuar objetos mientras la casa de subastas está abierta"
ns.L.DIM_BAGS_OPTION_TIP = "Mientras la casa de subastas está abierta, los objetos de las bolsas que no se pueden publicar se atenúan igual que los que no coinciden con la búsqueda."
ns.L.DIM_POOR_OPTION = "Atenuar también los objetos grises"
ns.L.DIM_POOR_OPTION_TIP = "Los objetos de calidad pobre también se atenúan, aunque se puedan publicar. Solo se cambia si la atenuación está activada."
-- Draft. Not reviewed by a speaker.
ns.L.AUC_PRICE = "Precio de subasta"
-- Draft. Not reviewed by a speaker.
ns.L.AUC_PRICE_HOURS = "%d h"
-- Draft. Not reviewed by a speaker.
ns.L.AUC_PRICE_DAYS = "%d d"
ns.L.REMEMBER_PRICE_OPTION = "Recordar el último precio de venta"
ns.L.REMEMBER_PRICE_OPTION_TIP = "Cuando la búsqueda de la casa de subastas rellena un precio unitario, se guarda para este objeto exacto. El precio sugerido no se guarda."
ns.L.SHOW_PRICE_OPTION = "Mostrar el último precio de venta en la descripción"
ns.L.SHOW_PRICE_OPTION_TIP = "«Precio de subasta» sale del precio limpio guardado. La opción de abajo elige la línea. Mantén Mayús para el 15 %. Solo se cambia si el recuerdo está activado."
-- Draft. Not reviewed by a speaker.
ns.L.AUC_PRICE_STYLE_OPTION = "Cómo mostrar el precio de subasta"
ns.L.AUC_PRICE_STYLE_OPTION_TIP = "Limpio es el precio guardado. Tras la comisión es lo que queda. El número entre paréntesis es el importe de la comisión o el precio limpio. El tiempo queda en los últimos paréntesis. Mantén Mayús para el 15 %."
ns.L.AUC_PRICE_STYLE_CLEAN = "Precio limpio"
ns.L.AUC_PRICE_STYLE_CUT = "Tras la comisión"
ns.L.AUC_PRICE_STYLE_CUT_COMMISSION = "Tras la comisión (importe)"
ns.L.AUC_PRICE_STYLE_CUT_CLEAN = "Tras la comisión (precio limpio)"
ns.L.AUC_PRICE_STYLE_CLEAN_COMMISSION = "Precio limpio (importe)"
-- Draft. Not reviewed by a speaker.
ns.L.SHOW_FULL_PRICE_OPTION = "Mostrar el precio de subasta completo"
ns.L.SHOW_FULL_PRICE_OPTION_TIP = "Activado, la línea es la pila entera. Desactivado, una unidad. La opción de arriba elige la forma. Mantén Mayús para el 15 %. Solo se cambia mientras se muestra el precio."
-- Draft. Not reviewed by a speaker.
ns.L.TRASH_PROFIT_OPTION = "Ganancia mínima sobre el vendedor"
ns.L.TRASH_PROFIT_OPTION_TIP = "Cobre de ganancia que exiges sobre el precio del vendedor. Un precio igual siempre es basura: el depósito se puede perder y una venta al vendedor no. 0 no pide nada más. 15 cuenta toda ganancia menor de 15 de cobre."
-- Draft. Not reviewed by a speaker.
ns.L.SELL_TRASH_OPTION = "Vender nuestra basura con la chatarra"
ns.L.SELL_TRASH_OPTION_TIP = "Confirmar «Vender chatarra» también vende los objetos que el addon cuenta como basura. Empieza apagado: esos los vendes a mano. Si está activada, el botón se puede pulsar aunque no haya chatarra gris. Lo gris lo sigue vendiendo el juego. La recompra guarda las 12 últimas ventas."
ns.L.TRASH_CLICK_OPTION = "Clic para alternar la basura"
ns.L.TRASH_CLICK_OPTION_TIP = "Este clic sustituye el precio de ese mismo objeto, nivel, afijo y mascota. El mismo clic otra vez quita esa elección y el precio decide. Por defecto es Alt y clic derecho. Un clic que el juego ya usa para dividir, enlazar, probar o engarzar no cambia la marca."
ns.L.TRASH_CLICK_ALT_RIGHT = "Alt + clic derecho"
ns.L.TRASH_CLICK_CTRL_RIGHT = "Ctrl + clic derecho"
ns.L.TRASH_CLICK_SHIFT_RIGHT = "Mayús + clic derecho"
ns.L.TRASH_CLICK_SHIFT_ALT_RIGHT = "Mayús + Alt + clic derecho"
ns.L.TRASH_CLICK_RIGHT = "Clic derecho"
ns.L.MARK_TRASH = "Marcado a mano como basura"
ns.L.MARK_NOT_TRASH = "Marcado a mano como NO basura"
ns.L.TRASH_CLICK_HINT = "%s — quitar la basura / marcar como basura"
-- Draft. Not reviewed by a speaker.
ns.L.OUTDATED_ADDON = "tabu-auc-ext está desactualizado. Hay una versión más reciente en CurseForge."
-- Draft. Not reviewed by a speaker.
ns.L.SHARE_HEARD = "%s[%s]: %s - %s"
ns.L.SHARE_SENT = "%s - %s"
-- Draft. Not reviewed by a speaker.
ns.L.SHARE_SEND_RESULT = "Resultado del envío al canal: %s"
-- Draft. Not reviewed by a speaker.
ns.L.SHARE_SEND_QUIET = "Sin envío: el objeto %s ya fue compartido"
-- Draft. Not reviewed by a speaker.
ns.L.SHARE_SEND_WAITING = "Aún no hay envío: el canal del addon no está listo (%s)"
-- Draft. Not reviewed by a speaker.
ns.L.SHARE_CHANNEL_JOINED = "Conectado al canal del addon %s"
-- Draft. Not reviewed by a speaker.
ns.L.SHARE_CHANNEL_FAILED = "Error al conectar con el canal del addon %s"
-- Draft. Not reviewed by a speaker.
ns.L.FORGET_PRICE_HINT = "Ctrl + Alt borra el precio de subasta recordado"
