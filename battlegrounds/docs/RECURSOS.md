# Recursos externos e identidade

## Usados pelo jogo

| Recurso | Origem | Uso | Situação |
|---|---|---|---|
| `rbxasset://sounds/action_jump.mp3` | Embutido no Roblox | Som de golpe | Provisório |
| `rbxasset://sounds/action_jump_land.mp3` | Embutido no Roblox | Som de acerto e bloqueio | Provisório |
| `rbxasset://textures/particles/sparkles_main.dds` | Embutido no Roblox | Faíscas | Provisório |
| `rbxasset://textures/particles/smoke_main.dds` | Embutido no Roblox | Poeira | Provisório |

Corpo, animações, arena e código foram feitos para este projeto. Não há modelo, imagem, áudio
ou script de terceiros, nem IDs de catálogo.

Os raios, anéis e o dragão das habilidades são geometria gerada por código. Os sons delas
reaproveitam os dois arquivos acima em outros tons.

**Publicação manual nas Fases 1 e 2: nenhuma.** Na Fase 4, sons e texturas finais precisarão ser
enviados pela sua conta do Roblox, que é quem gera os IDs.

## Ferramentas de desenvolvimento

Rojo, Lune, Selene e luau-lsp. Nenhuma delas vai dentro do jogo.

## Identidade dos personagens

Nome e cores ficam isolados em `src/shared/Characters/Identity.luau`. O combate não lê esse
arquivo, portanto trocar a identidade não altera nenhuma regra.

Os lutadores usam os títulos do briefing, com corpo neutro e cores originais. O projeto não
contém nome, modelo, imagem ou som de Goku, Vegeta ou Broly. Esses personagens pertencem aos
seus detentores, e publicar sem licença pode levar à remoção do jogo e a punição da conta.
