# Aurabreak

Battlegrounds para Roblox, com combate inspirado no Jujutsu Shenanigans.
As **fases 1 a 7 de 8 estão prontas**: três personagens, voo, Lock-on, mapa, interface e controles.
Falta a fase 8: testes em aparelho, balanceamento e otimização.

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
| Menu | M ou o botão no alto | Direcional para a direita; B fecha | Botão "Menu", no alto |

Só no Studio: **H** mostra hitboxes e um painel de leitura, **K** enche a barra de Ultimate, **L** recria os bonecos.

## Guerreiro Instintivo

| Tecla | Normal | O que faz | Instinto Divino (30 s) | O que faz |
|---|---|---|---|---|
| 1 | Impact Rush | Quatro socos e uma joelhada, avançando | Dragon Impact | Investida com o dragão e gancho que derruba |
| 2 | Rising Strike | Chute que lança para o alto | Divine Counter | Postura: quem bater leva o contra-ataque pelas costas |
| 3 | Phantom Step | Teletransporte para trás do alvo e golpe | Limitless Rush | Oito golpes e um chute que lança |
| 4 | Blue Burst | Raio de 44 studs que derruba no fim | Supreme Wave | Raio de 74 studs, mais largo e mais forte |

O combo completo é: três golpes, 1, 2, 3 e 4. Na Ultimate: três golpes, 3 e 1.

## Príncipe Orgulhoso

95 de vida. Luta a distância e pune quem foge.

| Tecla | Golpe | O que faz | Dano | Recarga |
|---|---|---|---|---|
| 1 | Royal Assault | Três golpes avançando e um chute que afasta | 11,5 | 9 s |
| 2 | Bullet Storm | Oito tiros que prendem, até 39 studs | 11,2 | 12 s |
| 3 | Crushing Drop | Salta e crava o alvo no chão; pega quem está no ar | 14 | 11 s |
| 4 | Purple Cannon | Projétil que derruba, até 56 studs | 16 | 14 s |

Na Ultimate, **Orgulho Absoluto** (30 s):

| Tecla | Golpe | O que faz | Dano | Recarga |
|---|---|---|---|---|
| 1 | Final Judgment | Coluna que cai 15 studs à frente e lança para o alto | 13 | 13 s |
| 2 | Royal Explosion | Explosão em volta, com 14 studs de raio | 16 | 13 s |
| 3 | Destruction Sphere | Esfera lenta que explode no caminho todo, até 63 studs | 18 ou mais | 16 s |
| 4 | Ultimate Flash | Raio largo que derruba no fim, até 75 studs | 32,4 | 20 s |

Combos: três golpes, 1, 2 e 4, ou três golpes, 2 e 3. Na Ultimate: três golpes, 1 e qualquer outra.

## Fúria Incontrolável

110 de vida. Corpo a corpo pesado, com golpes básicos que alcançam meio stud a mais.

| Tecla | Golpe | O que faz | Dano | Recarga |
|---|---|---|---|---|
| 1 | Savage Grip | Agarra, aperta duas vezes e joga para o alto | 13 | 11 s |
| 2 | Wild Rush | Atropela em linha reta e bate de novo | 10 | 10 s |
| 3 | Ground Breaker | Soco no chão, com 10 studs de raio, que derruba | 15 | 13 s |
| 4 | Emerald Burst | Rajada larga que derruba no fim, até 31 studs | 17,5 | 14 s |

Na Ultimate, **Fúria Lendária** (30 s):

| Tecla | Golpe | O que faz | Dano | Recarga |
|---|---|---|---|---|
| 1 | Primal Rampage | Seis golpes avançando e um último que prende | 18,8 | 14 s |
| 2 | Giant Crusher | Salta e esmaga o alvo no chão | 18 | 13 s |
| 3 | Omega Roar | Rugido em volta que prende, com 14 studs de raio | 5 | 14 s |
| 4 | Emerald Catastrophe | Erupção em volta, que termina com 22 studs de raio | 32 | 20 s |

Combos: três golpes, 2, 1 e 4 (ou 3 no fim). Na Ultimate: três golpes, 1 ou 3, e depois 2 ou 4.

O dano é a soma de todos os acertos, sem a redução que ele sofre dentro de um combo.

## Voo e Lock-on

- O direcional leva para onde a câmera olha, inclusive para cima e para baixo.
- Em voo, a sequência de M1 tem três golpes aéreos e termina no downslam. Dash, defesa e as oito
  habilidades também funcionam no ar e seguem a mira, com até 60 graus de inclinação.
- O voo termina ao apertar de novo, ao tocar o chão, ao ser derrubado ou ao morrer. Ser atordoado
  não o encerra: a vítima fica parada no ar, e o combo pode continuar.
- O botão de Lock-on só existe durante o voo. Ele trava em quem está mais perto do centro da tela.
  A câmera gira até o alvo, e o corpo se volta para ele no começo de cada golpe. Os golpes não
  perseguem ninguém.

## Mapa: a Bacia

Um impacto antigo abriu uma cratera, e tudo em volta ainda se inclina para longe dela.

| Lugar | O que tem |
|---|---|
| Chegada | Onde você nasce, de frente para a cratera, com degraus até o treino |
| Área de treino | Piso marcado, quatro bonecos, parede, mureta e plataforma com rampa |
| Arena | O fundo da cratera: piso plano e aberto, cercado por doze lâminas de pedra |
| Desfiladeiro | A oeste, com arcos de rocha e passagem estreita |
| Mata, lago e planalto | Árvores inclinadas, água rasa e terreno alto para luta aberta |
| Ilhas | Oito, flutuando, onde dá para pousar e lutar |

O céu é livre até a altura 180. Montanhas e uma parede invisível fecham o mapa em volta.

## Interface e menu

A vida e a Ultimate ficam no alto no celular e embaixo no computador e no console. Cada uma das
quatro habilidades mostra nome e recarga: no celular, dentro do próprio botão.

- **Personagem:** os três do elenco. A troca vale quando você renasce.
- **Ajustes:** mudam na hora.
- **Controles:** no celular, mover e redimensionar cada botão. Nos outros, a lista de teclas.

| Ajuste | Opções | Efeito |
|---|---|---|
| Efeitos | Baixa, Média, Alta | Quantidade de efeitos. Na Baixa não há luz, cópias do corpo nem grama alta. Brilho e raios de sol, só na Alta. No toque começa na Média |
| Sombras | Não, Sim | Sombras do mapa, só na sua tela. No toque começa em Não |
| Tremor da câmera | Sem, Metade, Total | Vale também para o zoom de impacto e velocidade |
| Clarões de impacto | Não, Sim | Clarão da tela e do corpo atingido. No máximo três por segundo |
| FPS e ping | Não, Sim | Indicadores ao lado do botão Menu |

Tudo fica guardado na conta do jogador quando o jogo está publicado. Efeitos e sombras têm um valor
para aparelhos de toque e outro para os demais.

Para revisar fora do Studio: `lune run tools/ui-sheet tela.html` desenha as telas,
`lune run tools/pose-sheet` as poses e `lune run tools/effect-sheet` os efeitos.

## Documentos

- [Arquitetura e plano das 8 fases](docs/ARQUITETURA.md)
- [Relatório de testes](docs/TESTES.md)
- [Roteiro de teste no Studio](docs/ROTEIRO_STUDIO.md)
- [Limitações e pendências](docs/LIMITACOES.md)
- [Recursos externos e identidade](docs/RECURSOS.md)
- [Pacote de sons](docs/SONS.md)
