# Relatório de testes

## Onde os testes rodam

Fora do Roblox, com o Lune. O servidor e o cliente reais do projeto são ligados por um
simulador (`tests/engine.luau`) que imita instâncias, sinais, rede com atraso e uma física
simples. Ele pega erro de lógica, de ordem e de rede. **Não prova nada sobre física, FPS,
aparência ou som no Roblox**, e o jogo ainda não foi aberto no Studio.

Para repetir: `lune run tests/run`.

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
