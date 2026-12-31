# Limitações e pendências

## Não verificado

- **O jogo nunca foi aberto no Roblox Studio nem em um celular.** Os testes usam um simulador
  escrito para este projeto, que não reproduz a física real do Roblox. Siga o
  [roteiro do Studio](ROTEIRO_STUDIO.md) antes da Fase 2.
- **FPS não foi medido.** A meta de 60 FPS no Android continua sem confirmação.
- **Sons e texturas embutidos** não foram conferidos em um cliente real. Se algum faltar, o
  efeito fica mudo ou invisível, sem afetar o combate.
- **O lint (`selene`) não rodou.** Ele baixa a lista de APIs do Roblox de um endereço que a
  rede deste ambiente bloqueia. Na sua máquina, `./check.sh` inclui o lint.

## Limitações conhecidas

- A vítima vê o próprio empurrão com o atraso da rede (ver "Custódia" na arquitetura).
- O cliente ainda simula o próprio movimento. Exploits de velocidade são limitados e
  corrigidos, não impossibilitados: um excesso pequeno e intermitente ainda passa.
- Escalar treliças (`TrussPart`) seria tratado como voo. O mapa da Fase 6 não deve usá-las sem
  ajustar `MovementGuard`.
- Os números de balanceamento são um ponto de partida e precisam de partidas reais.

## Ainda não existe

- Habilidades 1 a 4 e Ultimate (Fase 2). As teclas já estão ligadas, mas não fazem nada. A
  barra enche e permanece cheia.
- Voo, combate aéreo e Lock-on (Fase 3). VFX e áudio finais (Fase 4).
- HUD, seleção de personagem e botões móveis próprios (Fase 5). Hoje há três botões nativos.
- Mapa (Fase 6). A arena atual é só para teste.
- Príncipe Orgulhoso e Fúria Incontrolável (Fase 7).

## Decisões que dependem de você

O briefing não menciona estas mecânicas, então nenhuma foi incluída:

- **Escape ativo de combo**, como gastar um recurso para sair do ragdoll.
- **Quebra de guarda ou golpes que ignoram a defesa.** Hoje a defesa frontal segura todos os
  golpes básicos. Cada golpe já tem o campo `blockable`, caso você queira usar.
