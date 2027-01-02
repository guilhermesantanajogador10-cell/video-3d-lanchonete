# Limitações e pendências

## Não verificado

- **O jogo nunca foi aberto no Roblox Studio nem no app do Roblox.** Os testes usam um simulador
  escrito para este projeto, que não reproduz a física real. Siga o
  [roteiro do Studio](ROTEIRO_STUDIO.md) antes de publicar.
- **No Rustudio, em um Android, ele abre e roda**, mas o corpo do jogador atravessa o chão que vem
  do servidor. Uma cópia local do chão resolve, e só a versão para o Rustudio a usa. As medidas
  apontam para uma limitação do Rustudio, ainda sem confirmação no Roblox.
- **Câmera travada no Rustudio.** Um jogador relatou que arrastar o dedo não gira a câmera. A causa é
  desconhecida. Só na versão para o Rustudio há uma câmera de reserva, que assume quando a normal não
  acompanha o dedo. Ela passou no simulador, mas ainda não foi confirmada em um aparelho.
- **Os efeitos só foram vistos em desenhos** (`tools/effect-sheet.luau`), que mostram forma,
  tamanho e momento. Brilho, luz, partículas, rastros e o clarão de impacto nunca foram vistos.
- **A interface só foi vista em desenhos** (`tools/ui-sheet.luau`), feitos a partir do código. Falta
  ver em aparelho, arrastar botões com o dedo e navegar pelo menu com um controle.
- **O mapa só foi visto em desenhos**, sem a luz, a névoa e os materiais do Roblox. Falta ver se
  aparecem linhas finas nas emendas do terreno e quanto ele pesa em um celular.
- **Guardar os ajustes** depende do DataStore, que só funciona com o jogo publicado, e ainda não foi
  testado de verdade. Sem ele, os ajustes valem até você sair.
- **Ninguém ouviu os sons.** Eles foram conferidos por gráfico e medida: volume, duração, estalos
  e quanto sobra em um alto-falante de celular.
- **FPS não foi medido.** A meta de 60 FPS no Android continua sem confirmação.
- **Sons e texturas embutidos** não foram conferidos em um cliente real. Se algum faltar, o
  efeito fica mudo ou invisível, sem afetar o combate.
- **O envio automático para o Roblox** segue a documentação oficial, mas ainda não publicou nada
  de verdade: depende da chave e do lugar configurados por você.
- **O lint (`selene`) não rodou.** Ele baixa a lista de APIs do Roblox de um endereço que a
  rede deste ambiente bloqueia. Na sua máquina, `./check.sh` inclui o lint.

## Limitações conhecidas

- A vítima vê o próprio empurrão com o atraso da rede (ver "Custódia" na arquitetura).
- O cliente ainda simula o próprio movimento. Exploits de velocidade são limitados e
  corrigidos, não impossibilitados: um excesso pequeno e intermitente ainda passa.
- Escalar treliças (`TrussPart`) seria tratado como voo. O mapa não tem nenhuma; para usá-las, ajuste
  antes o `MovementGuard`.
- A água do lago é só visual: o lutador anda no fundo, não nada.
- Quem voa muito rápido para longe pode ver rochas e árvores aparecerem de repente. O chão não.
- No teletransporte, o próprio jogador só se vê no destino depois de uma ida e volta da rede,
  porque quem escolhe o alvo é o servidor.
- O Phantom Step não escolhe quem está caído, porque o golpe da chegada não acerta quem está no
  chão.
- O corpo da vítima conta sempre como em pé para os acertos, mesmo voando deitado.
- Lock-on e Descer aparecem por um instante se o servidor recusar a decolagem.
- Teclado e controle usam o `ContextActionService`, que o Roblox planeja aposentar.
- O direcional e o botão de pulo no celular são do Roblox: não mudam de lugar nem de tamanho.
- Com o menu aberto o personagem continua no mundo e pode apanhar. A vida fica visível.
- Os números de balanceamento são um ponto de partida e precisam de partidas reais.

## Decisões que dependem de você

O briefing não menciona estas mecânicas, então nenhuma foi incluída:

- **Escape ativo de combo**, como gastar um recurso para sair do ragdoll.
- **Quebra de guarda ou golpes que ignoram a defesa.** Hoje a defesa frontal segura todos os
  golpes, inclusive os raios e a Ultimate. Cada golpe já tem o campo `blockable`, caso você
  queira usar.
- **Energia ou tempo limite de voo.** Hoje dá para voar sem limite.
- **Dano ou atordoamento de queda.** Hoje cair de qualquer altura não machuca.
- **Golpes que perseguem o alvo do Lock-on.** Hoje o corpo se volta para o alvo só no começo de
  cada golpe.
- **Transformação invulnerável.** Hoje ativar o Instinto Divino é instantâneo e não protege
  nem trava o jogador. Por isso a cinemática só aproxima a câmera e mostra faixas, sem girá-la, e
  some se ele agir.
