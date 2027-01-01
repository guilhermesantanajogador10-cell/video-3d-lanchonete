# Aurabreak

Battlegrounds para Roblox, com combate inspirado no Jujutsu Shenanigans.
Esta é a **Fase 4 de 8: animações, efeitos e áudio**, com o Guerreiro Instintivo, voo e Lock-on.

"Aurabreak" é um título provisório. Para trocá-lo, edite `name` em `default.project.json`.

## Abrir sem instalar nada

1. Abra `Battlegrounds.rbxlx` no Roblox Studio.
2. Aperte **Play** (F5). Só os sons finais precisam de um envio; sem ele, tocam os de reserva
   ([como enviar](docs/SONS.md)).

Editar scripts direto no `.rbxlx` funciona, mas o arquivo é regerado a partir de `src/` e as
edições se perdem. Para trabalhar no projeto, use o Rojo.

Sem computador, veja [como testar só com o celular](docs/TESTAR_NO_CELULAR.md).

## Trabalhar com Rojo

1. Instale o [Rokit](https://github.com/rojo-rbx/rokit) e rode `rokit install` nesta pasta.
   Ele baixa Rojo, Lune e Selene nas versões do `rokit.toml`.
2. Rode `rojo plugin install` e reinicie o Studio.
3. Rode `rojo serve`. No Studio, abra um lugar vazio e clique em **Connect** no plugin Rojo.
4. Para gerar o arquivo do lugar: `rojo build -o Battlegrounds.rbxlx`.

`./check.sh` faz a verificação completa: lint, testes e geração do lugar.

## Controles

| Ação | PC | Controle | Celular |
|---|---|---|---|
| Golpe (M1) | Botão esquerdo, pode segurar | R2 | Botão "Golpe" |
| Uppercut | 4º golpe no chão com o pulo segurado | igual | igual |
| Downslam | 4º golpe no ar | igual | igual |
| Defesa | F, segurar | L2 | Botão "Defesa" |
| Dash, na direção do movimento | Q | B | Botão "Dash" |
| Habilidades 1 a 4 | 1, 2, 3, 4 | X, Y, L1, R1 | Botão com o nome de cada uma |
| Ultimate, com a barra cheia | G | Direcional para cima | Botão "Ultimate", que mostra a barra |
| Voar e parar de voar | V | Direcional para baixo | Botão "Voar" |
| Subir, em voo | Espaço | A | Botão de pulo |
| Descer, em voo | C ou Ctrl esquerdo | L3 | Botão "Descer" |
| Lock-on, só em voo | T ou o botão na tela | R3 | Botão "Lock-on" |

Só no Studio: **H** mostra hitboxes, **K** enche a barra de Ultimate, **L** recria os bonecos.

## Guerreiro Instintivo

| Tecla | Normal | O que faz | Instinto Divino (30 s) | O que faz |
|---|---|---|---|---|
| 1 | Impact Rush | Quatro socos e uma joelhada, avançando | Dragon Impact | Investida com o dragão e gancho que derruba |
| 2 | Rising Strike | Chute que lança para o alto | Divine Counter | Postura: quem bater leva o contra-ataque pelas costas |
| 3 | Phantom Step | Teletransporte para trás do alvo e golpe | Limitless Rush | Oito golpes e um chute que lança |
| 4 | Blue Burst | Raio de 44 studs que derruba no fim | Supreme Wave | Raio de 74 studs, mais largo e mais forte |

O combo completo é: três golpes, 1, 2, 3 e 4. Na Ultimate: três golpes, 3 e 1.

## Voo e Lock-on

- O direcional leva para onde a câmera olha, inclusive para cima e para baixo.
- Em voo, a sequência de M1 tem três golpes aéreos e termina no downslam. Dash, defesa e as oito
  habilidades também funcionam no ar e seguem a mira, com até 60 graus de inclinação.
- O voo termina ao apertar de novo, ao tocar o chão, ao ser derrubado ou ao morrer. Ser atordoado
  não o encerra: a vítima fica parada no ar, e o combo pode continuar.
- O botão de Lock-on só existe durante o voo. Ele trava em quem está mais perto do centro da tela.
  A câmera gira até o alvo, e o corpo se volta para ele no começo de cada golpe. Os golpes não
  perseguem ninguém.

## Efeitos

Ajustes do próprio jogador, como atributos do seu `Player`. O menu para eles é da Fase 5.

| Atributo | Valores | Efeito |
|---|---|---|
| `EffectsQuality` | 1, 2 ou 3 | Quantidade de efeitos. Em 1 não há luz nem cópias do corpo |
| `ShakeScale` | 0 a 1 | Tremor da câmera e zoom de impacto e velocidade. 0 desliga |
| `ImpactFrames` | `false` desliga | Clarão da tela nos golpes fortes e do corpo atingido. Somados, no máximo três por segundo |

Para revisar fora do Studio: `lune run tools/pose-sheet` desenha as poses e
`lune run tools/effect-sheet` desenha os efeitos.

## Documentos

- [Arquitetura e plano das 8 fases](docs/ARQUITETURA.md)
- [Relatório de testes](docs/TESTES.md)
- [Roteiro de teste no Studio](docs/ROTEIRO_STUDIO.md)
- [Limitações e pendências](docs/LIMITACOES.md)
- [Recursos externos e identidade](docs/RECURSOS.md)
- [Pacote de sons](docs/SONS.md)
