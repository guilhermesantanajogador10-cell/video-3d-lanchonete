# Arquitetura e plano

## Ideia central

O combate inteiro é uma máquina de estados em Luau puro, `src/shared/Combat/CombatCore.luau`,
que não usa nenhuma API do Roblox.

- O **servidor** roda uma instância com todos os lutadores. Só ela decide dano, estado,
  recarga, barra e acertos.
- O **cliente** roda outra instância, só com o próprio lutador e sem alvos, para responder
  no mesmo quadro do toque. Quando as duas discordam, o cliente adota
  a do servidor.

Como o núcleo não depende do Roblox, as regras podem ser testadas fora do Studio.

## Pastas

| Pasta | Destino no Roblox | Conteúdo |
|---|---|---|
| `src/shared` | ReplicatedStorage/Shared | Núcleo, balanceamento, personagens, rede, animação |
| `src/server` | ServerScriptService/Server | Um script de entrada e os sistemas |
| `src/serverStorage` | ServerStorage | Limites de validação, invisíveis ao cliente |
| `src/client` | StarterPlayerScripts/Client | Um script de entrada e os controladores |
| `src/starterCharacter` | StarterCharacterScripts | Desliga animação e regeneração padrão |
| `src/gui` | StarterGui | Painel de desenvolvimento |
| `src/world` | Workspace | O mapa, gerado por `tools/map` |

## Caminho de um golpe

1. O jogador toca. O cliente prevê a ação, anima e envia `(tipo, argumento)`. Ele nunca envia
   alvo, dano, posição nem se está no ar.
2. O servidor limita a taxa, valida o formato e pergunta ao núcleo se a ação é permitida.
3. Na janela ativa, o servidor cruza a hitbox com a posição que o atacante via (volta até
   0,20 s) e confere se há parede no caminho.
4. O núcleo aplica bloqueio, dano, stun, proteção de combo e barra.
5. O servidor aplica o empurrão e avisa os clientes próximos, que tocam impacto, som e efeito.

Golpe, som e efeito saem da mesma linha do tempo do ataque, por isso ficam sincronizados.

## Decisões principais

**Custódia da vítima.** Normalmente o cliente simula o próprio corpo. Durante stun, ragdoll e
levantada, o servidor assume a simulação. Sem isso, bastaria um exploit ignorar o empurrão
para ser imune a combos. O custo é que a vítima vê o próprio empurrão com o atraso da rede.

**Animações por código.** As poses são escritas em `Motor6D.Transform`. Não existe
AnimationId, portanto nada precisa ser publicado para o jogo funcionar.

**Proteção contra combo infinito** (`ComboGuard`). A partir do 5º acerto, stun e dano caem.
Há teto de 7 s e de 22 acertos, e só um lançamento por combo. Ao atingir o teto, a vítima é
derrubada e levanta com invulnerabilidade curta.

**Movimento.** O servidor soma o caminho percorrido a cada quadro, conforme a velocidade
permitida no estado atual, e dá crédito extra para dash e investida. Salto grande é desfeito na
hora. Excesso leve só é punido se repetir, porque atraso de rede acontece.

**Teletransporte.** O cliente só pede a habilidade. O servidor escolhe o alvo (perto, à frente e
sem parede no meio), calcula a chegada e move o corpo. Como o corpo é do cliente, que ainda
manda a posição antiga por um instante, os golpes saem da posição de chegada até ele confirmar.

**Contra-ataque.** É regra do núcleo: na janela da postura, o acerto é anulado e a resposta
começa contra quem bateu. O cliente não prevê isso, apenas adota a ação do servidor.

**Voo.** É uma marca do lutador, separada do estado: dá para voar atacando, defendendo ou
atordoado. O núcleo decide quando começa e termina, e o servidor mede sozinho se o corpo tocou
o chão. No cliente, o Humanoid fica no estado `Physics`, que não aplica força nenhuma, e quem
sustenta e move o corpo é o `Mover`. Durante o stun, a sustentação passa para o servidor. O
limite de velocidade passa a valer nas três direções, com um teto de altura.

**Mira em voo** (`Aim`). No chão, inclinar o corpo não inclina o golpe. Em voo inclina, até 60
graus. Hitbox, investida, teletransporte e desenho do raio usam essa mesma conta.

**Lock-on.** Só existe no cliente: escolhe o alvo, gira a câmera e vira o corpo. O servidor não
sabe do alvo. O `FlightHud` cria o botão ao decolar e o destrói ao pousar.

**Efeitos das habilidades** (`AbilityEffects`). São feitos só com peças e `Beam`, tirados de
reservas com teto. Há três níveis em `EffectsQuality`, e o laço por quadro só existe enquanto
há efeito na tela.

**Efeitos de tela** (`ScreenEffects`). Clarão, zoom e cinemática são só do próprio jogador e nunca
giram a câmera nem tiram o controle. Ele também controla o ritmo dos clarões, inclusive o do corpo
atingido: cada tipo espera meio segundo, e os dois juntos nunca passam de três por segundo.

**Som** (`SoundPlayer`). Todos os sons são trechos de um arquivo só, tocados com
`Sound.PlaybackRegion`, para exigir um único envio. Cargas e raios têm vozes próprias: param quando
o golpe é interrompido e não são cortados por outros sons.

**Interface.** A HUD lê a previsão local (`FighterView`) 20 vezes por segundo, em um laço só, e por
isso a recarga aparece junto com o toque. `Device` diz se o jogador está no toque, no teclado ou no
controle, e isso pode mudar no meio da partida. `TouchLayout` é o único que posiciona botões: usa o
lugar escolhido pelo jogador ou o padrão do aparelho. Com o menu aberto, o `InputController` não
deixa nenhuma ação começar.

**Preferências.** O cliente aplica na hora e manda só o que mudou, quando o jogador para de mexer. O
servidor valida, junta ao que estava salvo e grava no DataStore quando o jogador sai. Se a leitura
falha, ele tenta três vezes e, sem conseguir, não grava, para não apagar o que não viu. Qualidade e
sombras são guardadas à parte nos aparelhos de toque.

**Mapa** (`tools/map`). É código, não modelo: `layout.luau` decide cada peça a partir de uma semente
fixa e `build.luau` grava `src/world/Map.rbxm`. Para mudar o mapa, edite o `layout.luau` e rode
`lune run tools/map/build`. Uma alteração feita à mão no arquivo se perde na próxima geração. A ideia
que une tudo é a Bacia: um impacto antigo abriu a cratera, e por isso rochas e árvores se inclinam
para longe dela. As doze lâminas da borda são as mesmas da barra de Ultimate. São cerca de 2.300
peças simples, sem malha nem textura externa.

**Chão e streaming.** O terreno, a arena, o treino e a parede do limite são modelos `Persistent`, que
o Roblox nunca tira da memória. Rochas, árvores e ilhas entram e saem conforme a distância. Como esse
chão chega depois do jogador, o servidor espera o aviso `PersistentLoaded` para criar o corpo, por até
4 s. O `MapController` tira os enfeites na qualidade Baixa e o brilho na Baixa e na Média.

**Troca de personagem.** O servidor só aceita quem tem kit, e a escolha vale no próximo nascimento:
trocar no meio da luta encheria a vida.

**Server Authority do Roblox: avaliado e adiado.** O recurso faz o motor simular o movimento
no servidor, com previsão no cliente. Ele exige reescrever o movimento com `BindToSimulation`
e validar tudo no Studio, o que não é possível neste ambiente. A validação atual de dano,
recarga e movimento não depende dele. Referência:
[documentação oficial](https://create.roblox.com/docs/projects/server-authority).

## Como adicionar um personagem

1. Crie `src/shared/Characters/<Id>.luau` com vida, ajuste dos golpes básicos, 4 habilidades
   e 4 de Ultimate, usando `AttackBuilder`. Dados inválidos falham ao carregar.
2. Registre em `Kits.luau`.
3. Nome e cores ficam em `Identity.luau`.

Os testes conferem os nomes das habilidades com `Roster.luau`.

## Plano das 8 fases

| Fase | Entrega | Critério para avançar |
|---|---|---|
| 1 | Arquitetura e combate | Entregue. Falta passar o roteiro do Studio |
| 2 | Guerreiro Instintivo: 4 habilidades e Ultimate com 4 | Entregue. Falta passar o roteiro do Studio |
| 3 | Voo, combate aéreo e Lock-on só durante o voo | Entregue. Falta passar o roteiro do Studio |
| 4 | Animações, VFX e áudio | Entregue. Falta passar o roteiro do Studio |
| 5 | HUD, seleção e controles móveis personalizáveis | Entregue. Falta testar em aparelho |
| 6 | Mapa profissional | Entregue com StreamingEnabled. Falta medir o FPS no Android |
| 7 | Príncipe Orgulhoso e Fúria Incontrolável | Entregue. Falta testar em aparelho |
| 8 | Testes, balanceamento e otimização | Sessões reais em aparelho Android |

Cada fase começa pela revisão da anterior.
