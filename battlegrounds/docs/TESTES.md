# Relatório de testes

## Onde os testes rodam

Fora do Roblox, com o Lune. O servidor e o cliente reais do projeto são ligados por um
simulador (`tests/engine.luau`) que imita instâncias, sinais, rede com atraso e uma física
simples. Ele pega erro de lógica, de ordem e de rede. **Não prova nada sobre física, FPS,
aparência ou som no Roblox**, e o jogo ainda não foi aberto no Studio.

Para repetir: `lune run tests/run`.

## Fase 5: resultado

| Verificação | Resultado |
|---|---|
| Testes automatizados (todas as fases) | 303 passaram, 0 falharam, em 8 execuções seguidas |
| Análise de tipos (`luau-lsp`, modo estrito) | 0 erros |
| Regras da Fase 5 quebradas de propósito, uma por vez | 90 de 90 detectadas pelos testes |
| Regras das Fases 2, 3 e 4, de novo | 34 de 34, 71 de 71 e 47 de 47 |
| Telas de celular, tablet, computador e console | Vistas em desenhos (`tools/ui-sheet.luau`) |
| Lint (`selene`) | **Não rodou**, pelo mesmo motivo da Fase 1 |
| Roblox Studio, celular e DataStore de verdade | **Não testado** |

Três regras escaparam nas primeiras rodadas. Cada uma ganhou um teste mais rígido ou teve o
momento do teste corrigido.

## Revisão da Fase 5

Os desenhos e um revisor independente apontaram problemas. O que foi corrigido:

| Problema | Correção |
|---|---|
| Mudar uma opção antes de o salvo chegar apagava o resto do salvo | O cliente manda só o que mudou, e o servidor junta |
| Uma única falha de leitura impedia guardar durante a partida inteira | Três tentativas, com espera entre elas |
| Os gráficos escolhidos no computador valiam também no celular | Guardados à parte |
| Em primeira pessoa ou com Shift Lock, o cursor não chegava ao menu | O menu solta o cursor. Falta confirmar no Studio |
| No controle, escolher com A fazia o personagem voando subir | Com o menu em foco, A só escolhe |
| No controle, o toque que abria o menu podia já andar nele | É consumido ao abrir. Falta confirmar com um controle |
| O menu cobria a vida, e em telas estreitas ela saía pela direita | A vida vai para o lado e encolhe se precisar |
| Trocar de aparelho no meio do voo deixava o Lock-on no lugar antigo | Lugar e tecla acompanham a troca |
| Desligar o controle podia deixar o celular sem botões | Há mais dois sinais de reserva. Falta confirmar em aparelho |
| Um botão solto embaixo da barra de edição não podia mais ser pego | Os botões param abaixo dela |
| Texto e lâminas da Ultimate sumiam no céu claro | Placa escura atrás e lâminas maiores |

## Fase 4: resultado

| Verificação | Resultado |
|---|---|
| Testes automatizados (todas as fases) | 258 passaram, 0 falharam, em 8 execuções seguidas |
| Análise de tipos (`luau-lsp`, modo estrito) | 0 erros |
| Regras da Fase 4 quebradas de propósito, uma por vez | 47 de 47 detectadas pelos testes |
| Regras das Fases 2, 3 e dos botões, de novo | 34 de 34, 71 de 71 e 10 de 10 |
| Forma, tamanho e momento dos efeitos | Vistos em desenhos (`tools/effect-sheet.luau`), sem brilho, luz nem partículas |
| Sons | Medidos: nenhum estoura o volume nem fica mudo. **Ninguém ouviu** |
| Lint (`selene`) | **Não rodou**, pelo mesmo motivo da Fase 1 |
| Roblox Studio e celular | **Não testado** |

Na primeira rodada, 32 de 36 regras quebradas foram detectadas. Três das que escaparam levaram a
testes mais rígidos, e a quarta era uma linha sem efeito, removida.

## Revisão da Fase 4

Os desenhos e um revisor independente apontaram problemas. O que foi corrigido:

| Problema | Correção |
|---|---|
| O corpo atingido piscava até 10 vezes por segundo nas sequências | Todos os clarões têm limite e um ajuste que os desliga |
| A abertura da transformação podia dobrar um clarão | Respeita o mesmo intervalo |
| O clarão podia não aparecer depois de um Divine Counter | O intervalo é contado até o fim |
| A cinemática continuava na tela de quem era atingido | Ser atingido a encerra |
| Encerrar a cinemática no meio dava um salto no zoom | O zoom volta aos poucos |
| O rastro dos golpes sumia cedo nas sequências rápidas | Cada golpe renova o rastro |
| A carga dos outros jogadores passava por cima do raio | Acaba quando o raio sai |
| A aura continuava no corpo derrotado | Some na derrota |
| O rastro de voo podia ficar em quem já tinha pousado | Conferido quando o lutador volta à tela |
| As faixas podiam não cobrir telas com recorte de câmera | Vão até as bordas. Falta confirmar em aparelho |
| As fitas do raio pareciam uma gaiola, e o dragão, um tubo listrado | Redesenhados |
| Sons acima do volume máximo, e graves que o celular não toca | Volume e frequências refeitos |

## Depois da Fase 3: botões de toque e envio ao Roblox

| Verificação | Resultado |
|---|---|
| Testes automatizados (todas as fases) | 232 passaram, 0 falharam |
| Regras dos botões quebradas de propósito, uma por vez | 10 de 10 detectadas |
| Posição dos botões | Nenhum cobre outro nem o pulo em telas de 667 x 375 e 1024 x 768, pelas medidas. Falta ver em aparelho |
| Envio ao Roblox | Ensaiado contra um servidor falso: sucesso, recusas, falha de rede e dados errados. **Nunca publicou de verdade** |

## Fase 3: resultado

| Verificação | Resultado |
|---|---|
| Testes automatizados (todas as fases) | 226 passaram, 0 falharam, em 8 execuções seguidas |
| Análise de tipos (`luau-lsp`, modo estrito) | 0 erros |
| Regras da Fase 3 quebradas de propósito, uma por vez | 71 de 71 detectadas pelos testes |
| Regras da Fase 2, de novo | 34 de 34 |
| Poses do voo e dos golpes aéreos | Vistas na folha de poses (`tools/pose-sheet.luau`) |
| Lint (`selene`) | **Não rodou**, pelo mesmo motivo da Fase 1 |
| Roblox Studio e celular | **Não testado** |

Na primeira rodada, 49 de 56 regras quebradas foram detectadas. As que escaparam levaram a testes
novos ou mais rígidos, e a revisão abaixo acrescentou outras 15.

## Revisão da Fase 3

Um revisor independente leu o código do voo. O que ele encontrou e foi corrigido:

| Problema | Correção |
|---|---|
| Ligar e desligar o voo sem parar zerava o controle de velocidade | O caminho percorrido e as infrações são mantidos |
| Quem parasse acima do teto ficava preso lá | Volta para o teto e continua no controle |
| Dash e investida para cima passavam do teto e eram puxados de volta | Param de subir no teto |
| Com o alvo quase na vertical, o corpo dava voltas | Vai em linha reta até o alvo e freia antes de chegar |
| Decolar caindo perto do chão encerrava o voo na hora | A queda é anulada e há um impulso |
| Repetir o pedido de voo mantinha alguém "voando" parado no chão | O prazo não recomeça |
| A câmera voltava a girar de repente quando o alvo se afastava | Volta aos poucos |
| Com Lock-on, um golpe já iniciado acompanhava o alvo | A mira é feita só no começo de cada golpe |
| O corpo podia ficar sem andar depois de ser derrubado do ar | Cliente e servidor recuperam o estado. Falta confirmar no Studio |
| O botão Descer podia ficar preso se o dedo deslizasse para fora | O toque é acompanhado na tela inteira. Falta confirmar em aparelho |
| No controle, R3 também mudava o zoom | Em voo ele é só do Lock-on. Falta confirmar no Studio |

## Fase 2: resultado

| Verificação | Resultado |
|---|---|
| Testes automatizados | 162 passaram, 0 falharam, em 9 execuções seguidas |
| Análise de tipos (`luau-lsp`, modo estrito) | 0 erros |
| Regras da Fase 2 quebradas de propósito, uma por vez | 34 de 34 detectadas pelos testes |
| Lint (`selene`) | **Não rodou**, pelo mesmo motivo da Fase 1 |
| Roblox Studio, celular e aparência dos efeitos | **Não testado** |

Na primeira rodada, só 25 de 32 regras quebradas foram detectadas. As sete restantes levaram a
testes novos ou mais rígidos, menos no caso de duas defesas contra posição inválida (NaN) que
se cobrem: elas agora são quebradas juntas.

Maior tempo preso em um combo com o kit real, em 300 lutas aleatórias: 5,23 s (limite: 8,80 s).

## Revisão da Fase 2

Um revisor independente leu o código e montou um simulador mais fiel, em que o servidor vê o
corpo do jogador com o atraso da rede. Esse modo agora faz parte de `tests/engine.luau`
(`split = true`). O que ele encontrou e foi corrigido:

| Problema | Correção |
|---|---|
| Dragon Impact passava por baixo da vítima depois do Limitless Rush | O cancelamento espera a vítima descer |
| Ser atingido logo após o Phantom Step devolvia o jogador ao ponto de partida | O servidor assume o corpo no ponto de chegada |
| Quem acabava de se teletransportar era procurado no lugar antigo | Acerto, mira e bloqueio usam a chegada decidida pelo servidor |
| Uma posição inválida (NaN) enviada na chegada deixava o jogador intocável | É recusada e nunca guardada |
| Divine Counter não alcançava quem atirava o Supreme Wave de longe | Alcance da resposta maior que o do raio |
| Dava para subir ou atravessar parede enquanto a chegada era confirmada | Limites separados de altura e distância, e parede conferida |
| Phantom Step podia mirar em quem estava caído, chegar dentro do chão ou passar do alvo | Caídos são ignorados, e a chegada respeita o chão e a distância |
| Barra em 99,97 aparecia como 100, e o servidor recusava a Ultimate | O valor mostrado é arredondado para baixo |
| A transformação podia tocar duas vezes | Repetição próxima é ignorada |
| A ordem de entrada na luta decidia se um golpe pegava quem se teletransportava | Todos se movem antes de qualquer acerto |
| Uma habilidade na fila virava outra quando a Ultimate acabava | A fila é descartada na troca |
| Divine Counter podia ir atrás de outra pessoa se o atacante saísse do jogo | Vale só quem atacou |
| Efeitos criavam objetos a cada quadro, e cópias do corpo podiam esgotar as peças do raio | Valores reaproveitados e peças reservadas |
| A aura continuava escutando lutadores que já saíram | Desconectada na saída |

## Fase 1: resultado

| Verificação | Resultado |
|---|---|
| Testes automatizados | 104 passaram, 0 falharam, em 8 execuções seguidas |
| Análise de tipos (`luau-lsp`, modo estrito) | 0 erros |
| Regras quebradas de propósito, uma por vez | 27 de 27 detectadas pelos testes |
| Geração do `Battlegrounds.rbxlx` | Funcionou |
| Lint (`selene`) | **Não rodou**: a rede deste ambiente bloqueia o que ele precisa baixar |
| Roblox Studio e celular | **Não testado** |

Medidas do simulador:

- Maior tempo preso em um combo, com 400 sequências aleatórias: 6,43 s (limite de projeto: 8,80 s).
- Tráfego lutando sem parar: 1,4 mensagem por segundo enviada e 4,0 recebidas por jogador.
- Golpes do jogador executados só no servidor, em luta aleatória com 0, 100 e 200 ms de ping: zero.

## Revisão da Fase 1

Dois revisores independentes leram o código. O que eles encontraram e foi corrigido:

| Problema | Correção |
|---|---|
| Um salto de qualquer distância era aceito, e dava para bater e voltar | O caminho é somado quadro a quadro, e salto grande é desfeito antes do acerto |
| Voar, flutuar ou correr a quase 2x passava despercebido | Altura e tempo no ar são medidos, e a folga de velocidade agora se esgota |
| Defender ou atacar não reduzia a velocidade no servidor | O limite segue o estado do lutador |
| No celular, o botão de pulo sumia a cada golpe, e o uppercut ficava impossível | O pulo é travado sem zerar a força. Falta confirmar em aparelho |
| Soltar a defesa na hora errada deixava o jogador sem atacar | A correção do servidor respeita o botão |
| Depois de um combo longo, um único soco derrubava de novo, sem fim | Levantar encerra o combo |
| Cliente e servidor podiam executar golpes diferentes | O cliente adota o golpe do servidor, e os dois medem "no ar" do mesmo jeito |
| A reação de quem apanhava atacando não aparecia para os outros | A interrupção é avisada antes do acerto |
| Quem enchia a barra só batendo não conseguiria usar a Ultimate | A barra chega ao cliente |
| Velocidade enviada com atraso podia travar ou soltar o jogador | O cliente mantém o valor previsto |
| Travamento do servidor empatava trocas de golpe | Quadros longos são divididos |
| Falha ao criar o personagem deixava o jogador sem corpo | Até 5 tentativas |
| Sair do jogo podia deixar um registro para trás | Limpeza também na saída |
| Apagar o próprio corpo confundia a validação | Conta como morte, e a exclusão é recusada |
| Streaming podia quebrar a animação de um lutador | O modelo entra e sai inteiro. Falta confirmar no Studio |
| Membros sem colisão e sem dono no ragdoll | Colisores próprios, e o servidor controla cada membro. Falta confirmar no Studio |
| Botões sobrepostos ao pulo em tablets | Posições por tamanho de tela. Falta confirmar em aparelho |
| Um teste falhava às vezes, e várias regras não tinham teste | Ordem fixa no simulador e um teste direto por regra |
