# Pacote de sons

Os 23 sons do jogo estão em um arquivo só: [`assets/aurabreak-sons.ogg`](../assets/aurabreak-sons.ogg).
Todos foram sintetizados por código (`tools/sounds.py`), sem gravação nem biblioteca de terceiros.

O Roblox só toca áudio enviado por uma conta. **Até você enviar o pacote, o jogo usa dois sons
embutidos do Roblox como reserva**, e ficam mudos o vento do voo, o zumbido da aura e a postura do
Divine Counter.

## Enviar pelo celular (uma vez)

1. Abra o arquivo acima no GitHub e baixe-o.
2. Abra [create.roblox.com/dashboard/creations](https://create.roblox.com/dashboard/creations), em
   **Site para computador** se a página ficar ruim.
3. Vá em **Development Items > Audio > Upload Asset**, escolha o arquivo e envie.
4. Espere a aprovação da moderação. Só você pode usar o áudio, e isso basta para o seu jogo.
5. Toque no áudio. O número no endereço da página é o ID. Ele não é segredo: pode mandar no chat.

O limite do Roblox é de 100 áudios grátis por mês, ou 2.000 com a identidade verificada. Aqui é um.

## Ligar no jogo

Em `src/shared/Config/Audio.luau`, troque a linha por:

```lua
return { PackId = "rbxassetid://NUMERO" }
```

A conta que enviou o áudio precisa ser a mesma que publica o jogo.

## Mudar os sons

Edite `tools/sounds.py` e rode `python3 tools/sounds.py` (precisa de `numpy` e `soundfile`). Ele
regera o arquivo e `src/client/SoundPack.luau`, que diz onde cada som começa. **Os dois andam
juntos:** depois de mudar, envie o áudio de novo e troque o ID.
