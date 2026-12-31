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

## Rede (2 jogadores, teste com servidor local)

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
