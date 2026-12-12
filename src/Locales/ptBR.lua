local _, ns = ...

if GetLocale() ~= "ptBR" then
	return
end

-- Same column as Depósito. "Comissão" is the sale cut, not the listing deposit.
ns.L.CUT_LABEL = "Comissão"
-- Replaces the Preço total label. This is the gold left after the cut.
ns.L.RECEIVE_LABEL = "Você recebe"
ns.L.PRICE_BLIZZARD = "Mínimo da casa de leilões."
ns.L.PRICE_EXACT = "Menor preço deste afixo."
ns.L.PRICE_TYPE = "Não há anúncios deste afixo, então este é o mínimo padrão deste item."
ns.L.PRICE_SUGGESTED = "Este item não está à venda. A casa de leilões sugere o próprio mínimo."
ns.L.UNIT_PRICE = "Preço unitário"
ns.L.UNIT_PRICE_OPTION = "Preço unitário na dica"
ns.L.UNIT_PRICE_OPTION_TIP = "Se a pilha tiver mais de um item, mostrar o preço do comerciante de um item, como o preço de venda."
ns.L.OPTIONS_UNAVAILABLE = "Não foi possível registrar a opção de preço unitário."
-- Draft. Not reviewed by a speaker.
ns.L.DIM_BAGS_OPTION = "Escurecer itens enquanto a casa de leilões estiver aberta"
ns.L.DIM_BAGS_OPTION_TIP = "Enquanto a casa de leilões estiver aberta, os itens das bolsas que não podem ser anunciados ficam escurecidos como os que não correspondem à busca."
ns.L.DIM_POOR_OPTION = "Escurecer também itens cinza"
ns.L.DIM_POOR_OPTION_TIP = "Itens de qualidade pobre também ficam escurecidos, mesmo quando podem ser anunciados. Só muda enquanto o escurecimento estiver ligado."
-- Draft. Not reviewed by a speaker.
ns.L.AUC_PRICE = "Preço do leilão"
-- Draft. Not reviewed by a speaker.
ns.L.AUC_PRICE_HOURS = "%d h"
-- Draft. Not reviewed by a speaker.
ns.L.AUC_PRICE_DAYS = "%d d"
ns.L.REMEMBER_PRICE_OPTION = "Lembrar o último preço de venda"
ns.L.REMEMBER_PRICE_OPTION_TIP = "Quando a busca da casa de leilões preenche um preço unitário, ele é salvo para este item exato. O preço sugerido não é salvo."
ns.L.SHOW_PRICE_OPTION = "Mostrar o último preço de venda na dica"
ns.L.SHOW_PRICE_OPTION_TIP = "«Preço do leilão» é o que você ficaria desse preço unitário após uma comissão de 5%. Segure Shift para 15%. Só muda enquanto a memória estiver ligada."
-- Draft. Not reviewed by a speaker.
ns.L.SHOW_FULL_PRICE_OPTION = "Mostrar o preço de leilão completo"
ns.L.SHOW_FULL_PRICE_OPTION_TIP = "«Preço do leilão» vale para a pilha: quantidade vezes o preço unitário, menos a comissão. Desligado, fica o preço de uma unidade após a comissão. Segure Shift para 15%. Só muda enquanto o preço está sendo mostrado."
-- Draft. Not reviewed by a speaker.
ns.L.TRASH_PROFIT_OPTION = "Lucro mínimo acima do comerciante"
ns.L.TRASH_PROFIT_OPTION_TIP = "Cobre de lucro que você exige acima do preço do comerciante. Um preço igual é sempre lixo: o depósito pode ser perdido, e a venda ao comerciante não. 0 não pede nada além disso. 15 conta qualquer lucro abaixo de 15 de cobre."
-- Draft. Not reviewed by a speaker.
ns.L.SELL_TRASH_OPTION = "Vender nosso lixo junto com a sucata"
ns.L.SELL_TRASH_OPTION_TIP = "Confirmar «Vender sucata» também vende os itens que o addon conta como lixo. Começa desligado: esses você vende à mão. Se estiver ligada, o botão pode ser pressionado mesmo sem sucata cinza. O cinza continua com o jogo. A recompra guarda as 12 últimas vendas."
ns.L.TRASH_CLICK_OPTION = "Clique para alternar o lixo"
ns.L.TRASH_CLICK_OPTION_TIP = "Este clique substitui o preço daquele mesmo item, nível, afixo e mascote. O mesmo clique de novo tira essa escolha, e o preço decide. O padrão é Alt e clique direito. Um clique que o jogo já usa para dividir, vincular, provar ou engastar não muda a marca."
ns.L.TRASH_CLICK_ALT_RIGHT = "Alt + clique direito"
ns.L.TRASH_CLICK_CTRL_RIGHT = "Ctrl + clique direito"
ns.L.TRASH_CLICK_SHIFT_RIGHT = "Shift + clique direito"
ns.L.TRASH_CLICK_SHIFT_ALT_RIGHT = "Shift + Alt + clique direito"
ns.L.TRASH_CLICK_RIGHT = "Clique direito"
ns.L.MARK_TRASH = "Marcado à mão como lixo"
ns.L.MARK_NOT_TRASH = "Marcado à mão como NÃO lixo"
ns.L.TRASH_CLICK_HINT = "%s — tirar o lixo / marcar como lixo"
-- Draft. Not reviewed by a speaker.
ns.L.OUTDATED_ADDON = "tabu-auc-ext está desatualizado. Há uma versão mais recente na CurseForge."
-- Draft. Not reviewed by a speaker.
ns.L.SHARE_HEARD = "%s[%s]: %s - %s"
ns.L.SHARE_SENT = "%s - %s"
-- Draft. Not reviewed by a speaker.
ns.L.SHARE_SEND_RESULT = "Resultado do envio no canal: %s"
-- Draft. Not reviewed by a speaker.
ns.L.SHARE_SEND_QUIET = "Sem envio: o item %s já foi compartilhado"
-- Draft. Not reviewed by a speaker.
ns.L.SHARE_SEND_WAITING = "Ainda sem envio: o canal do addon não está pronto (%s)"
-- Draft. Not reviewed by a speaker.
ns.L.SHARE_CHANNEL_JOINED = "Conectado ao canal do addon %s"
-- Draft. Not reviewed by a speaker.
ns.L.SHARE_CHANNEL_FAILED = "Falha ao conectar ao canal do addon %s"
-- Draft. Not reviewed by a speaker.
ns.L.FORGET_PRICE_HINT = "Ctrl + Alt apaga o preço de leilão memorizado"
