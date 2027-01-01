# Recursos externos e identidade

## Usados pelo jogo

| Recurso | Origem | Uso | Situação |
|---|---|---|---|
| `assets/aurabreak-sons.ogg` | Original, sintetizado por `tools/sounds.py` | Todos os sons | Pronto. Falta você enviar ([como](SONS.md)) |
| `rbxasset://sounds/action_jump.mp3` | Embutido no Roblox | Reserva de golpe e energia | Até o pacote ser enviado |
| `rbxasset://sounds/action_jump_land.mp3` | Embutido no Roblox | Reserva de acerto e explosão | Até o pacote ser enviado |
| `rbxasset://textures/particles/sparkles_main.dds` | Embutido no Roblox | Faíscas e chama da aura | Em uso |
| `rbxasset://textures/particles/smoke_main.dds` | Embutido no Roblox | Poeira | Em uso |
| `rbxasset://fonts/families/Oswald.json` | Embutido no Roblox | Letra de toda a interface | Em uso |

Corpo, animações, mapa e código foram feitos para este projeto. Não há modelo, imagem, áudio
ou script de terceiros, nem IDs de catálogo. O mapa usa só peças e materiais embutidos no Roblox.

Raios, ondas, estilhaços, pedras e o dragão são geometria gerada por código.

**Publicação manual: só o pacote de sons**, um arquivo e um ID. Sem ele o jogo funciona com os sons
de reserva. Animações e texturas não precisam de envio.

## Ferramentas de desenvolvimento

Rojo, Lune, Selene e luau-lsp. Nenhuma delas vai dentro do jogo.

## Identidade dos personagens

Nome e cores ficam isolados em `src/shared/Characters/Identity.luau`. O combate não lê esse
arquivo, portanto trocar a identidade não altera nenhuma regra.

Os lutadores usam os títulos do briefing, com corpo neutro e cores originais. O projeto não
contém nome, modelo, imagem ou som de Goku, Vegeta ou Broly. Esses personagens pertencem aos
seus detentores, e publicar sem licença pode levar à remoção do jogo e a punição da conta.
