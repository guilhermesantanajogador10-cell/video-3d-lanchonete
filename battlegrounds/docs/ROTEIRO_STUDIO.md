# Roteiro de teste no Studio

Marque cada item. Se algum falhar, anote o que aconteceu e copie as mensagens da janela Output.

## Básico (1 jogador, F5)

- [ ] O personagem de blocos aparece, anda e pula com animação.
- [ ] Nenhuma mensagem vermelha no Output.
- [ ] Quatro golpes seguidos no boneco parado: o 4º derruba.
- [ ] Segurar o pulo no 4º golpe faz o uppercut. Pular antes do 4º faz o downslam.
- [ ] O boneco derrubado cai mole, sem tremer nem atravessar o chão, e levanta em pé.
- [ ] O boneco que bloqueia não perde vida de frente e perde pelas costas.
- [ ] O boneco que ataca acerta você. Segurar F bloqueia.
- [ ] Dash para os quatro lados. O lateral tem recarga separada do frontal e do traseiro.
- [ ] Braços e pernas do boneco caído encostam no chão, sem afundar.
- [ ] Pular, correr e cair da borda da arena nunca puxam você de volta.
- [ ] H mostra as hitboxes na posição do golpe.
- [ ] Resetar o personagem: ele renasce e o combate continua normal.

## Habilidades (1 jogador, com teclado)

K enche a barra e G ativa o Instinto Divino.

- [ ] 1 a 4 funcionam no boneco parado, e a animação combina com o momento do acerto.
- [ ] Três golpes, 1, 2, 3 e 4 em seguida: o boneco não escapa até o estouro final.
- [ ] Phantom Step (3) leva você para as costas do boneco, sem puxar de volta nem tremer.
- [ ] Phantom Step contra uma parede para antes dela.
- [ ] Blue Burst (4) sai das mãos, segue para onde você vira e some se você for atingido.
- [ ] Instinto Divino mostra a transformação e a aura, e a aura some depois de 30 s.
- [ ] Dragon Impact: o dragão tem cabeça e corpo reconhecíveis e sobe com o gancho.
- [ ] Divine Counter contra o boneco que ataca: você não perde vida e aparece atrás dele.
- [ ] Limitless Rush e Supreme Wave acertam até o fim.
- [ ] Nenhum efeito fica preso na tela depois de usar tudo.
- [ ] Repetir com `EffectsQuality` 1, 2 e 3 (atributo do seu jogador em Players).

## Rede (2 jogadores, teste com servidor local)

- [ ] As oito habilidades aparecem iguais para quem usa e para quem assiste.
- [ ] Quem entra durante um Instinto Divino já vê a aura.

- [ ] Um acerta o outro: os dois veem o mesmo golpe e a mesma vida.
- [ ] A vítima atordoada não consegue andar e volta a controlar logo depois.
- [ ] Depois de cada queda o controle volta, sem travar nem dar pulos de posição.
- [ ] Com **Are Owners Shown** ligado, a vítima caída aparece como do servidor, inclusive os
      braços e as pernas.
- [ ] Um jogador sai no meio do combo: o outro continua sem erro.
- [ ] Repetir tudo com atraso simulado: nas configurações do Studio, em Network, defina
      `IncomingReplicationLag` como 0.1.

## Android

- [ ] Os botões Golpe, Defesa e Dash aparecem e não cobrem o pulo nem o direcional.
- [ ] O botão de pulo **não some** durante os golpes, e segurá-lo no 4º golpe faz o uppercut.
- [ ] Em um tablet, os três botões também ficam livres do pulo.
- [ ] Dá para andar e atacar ao mesmo tempo.
- [ ] Todos os sons e faíscas aparecem.
- [ ] Anotar o modelo do aparelho e o FPS, parado e lutando com os três bonecos.
