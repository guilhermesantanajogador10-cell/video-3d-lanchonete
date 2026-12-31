# Aurabreak

Battlegrounds para Roblox, com combate inspirado no Jujutsu Shenanigans.
Esta é a **Fase 2 de 8: Guerreiro Instintivo completo**, sobre a arquitetura e o combate da Fase 1.

"Aurabreak" é um título provisório. Para trocá-lo, edite `name` em `default.project.json`.

## Abrir sem instalar nada

1. Abra `Battlegrounds.rbxlx` no Roblox Studio.
2. Aperte **Play** (F5). Nada precisa de upload nem de IDs.

Editar scripts direto no `.rbxlx` funciona, mas o arquivo é regerado a partir de `src/` e as
edições se perdem. Para trabalhar no projeto, use o Rojo.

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
| Habilidades 1 a 4 | 1, 2, 3, 4 | X, Y, L1, R1 | Fase 5 |
| Ultimate, com a barra cheia | G | Direcional para cima | Fase 5 |

Só no Studio: **H** mostra hitboxes, **K** enche a barra de Ultimate, **L** recria os bonecos.

## Guerreiro Instintivo

| Tecla | Normal | O que faz | Instinto Divino (30 s) | O que faz |
|---|---|---|---|---|
| 1 | Impact Rush | Quatro socos e uma joelhada, avançando | Dragon Impact | Investida com o dragão e gancho que derruba |
| 2 | Rising Strike | Chute que lança para o alto | Divine Counter | Postura: quem bater leva o contra-ataque pelas costas |
| 3 | Phantom Step | Teletransporte para trás do alvo e golpe | Limitless Rush | Oito golpes e um chute que lança |
| 4 | Blue Burst | Raio de 44 studs que derruba no fim | Supreme Wave | Raio de 74 studs, mais largo e mais forte |

O combo completo é: três golpes, 1, 2, 3 e 4. Na Ultimate: três golpes, 3 e 1.

## Documentos

- [Arquitetura e plano das 8 fases](docs/ARQUITETURA.md)
- [Relatório de testes](docs/TESTES.md)
- [Roteiro de teste no Studio](docs/ROTEIRO_STUDIO.md)
- [Limitações e pendências](docs/LIMITACOES.md)
- [Recursos externos e identidade](docs/RECURSOS.md)
