# Testar só com o celular

## Teste rápido, no Rustudio

1. Baixe o `Battlegrounds-Rustudio.rbxl` desta pasta.
2. No Rustudio, toque em **File**, escolha o arquivo e aperte **Play**, com o celular deitado.

O Rustudio não é o Studio oficial: nele o corpo do jogador atravessa o chão que vem do servidor.
Esta versão contorna isso com cópias invisíveis do cenário e tem um botão para encher a Ultimate.
O botão **Menu**, no alto, tem os personagens, os ajustes e a tela de mover os botões.
**Não publique esse arquivo.** Não é preciso entrar com a conta do Roblox no aplicativo.

## Teste de verdade, no app do Roblox

O GitHub envia o `Battlegrounds.rbxlx` para a sua conta do Roblox, e você joga pelo app. A
configuração é feita uma vez. Depois, cada atualização do arquivo publica sozinha.

Se alguma página do Roblox ficar ruim no celular, ative **Site para computador** no navegador.

## 1. Escolher o jogo que vai receber o envio

1. Abra [create.roblox.com/dashboard/creations](https://create.roblox.com/dashboard/creations).
2. Toque em um jogo que você **não usa**. O envio substitui tudo o que há nele.
3. Abra a parte de **Places** e toque no lugar.
4. O endereço fica assim: `.../experiences/111/places/222/configure`. Copie o número depois de
   `places/`. Esse é o número do lugar.

Se a lista estiver vazia, pare aqui: o Roblox só documenta a criação de jogos pelo Studio.

## 2. Criar a chave no Roblox

1. Abra [create.roblox.com/dashboard/credentials](https://create.roblox.com/dashboard/credentials)
   e toque em **Create API Key**. Crie na sua conta, não em um grupo.
2. Dê um nome, como `github`.
3. Em **Access Permissions**, adicione **universe**, escolha só o jogo do passo 1 e marque a
   operação de **publicar** (`universe:publish`).
4. Deixe a restrição de IP desligada, porque o GitHub usa endereços variados. Uma data de
   validade curta, como 30 dias, é mais segura.
5. Salve e copie a chave. Ela aparece uma vez só.

**Nunca mande essa chave para ninguém, nem no chat.** Quem a tiver pode publicar no seu jogo. Se
vazar, apague-a nessa mesma página.

## 3. Guardar no GitHub

No navegador, abra o repositório e vá em **Settings > Secrets and variables > Actions > New
repository secret**. Crie dois:

| Nome | Valor |
|---|---|
| `ROBLOX_API_KEY` | a chave do passo 2 |
| `ROBLOX_PLACE_ID` | o número do passo 1 |

O GitHub guarda os dois criptografados e não os mostra de novo.

## 4. Enviar e jogar

1. Em **Actions > Publicar no Roblox**, abra a última execução e toque em **Re-run all jobs**.
2. Quando ficar verde, com "Publicado", abra o app do Roblox e procure o jogo no seu perfil, em
   **Criações**.

Um jogo novo começa privado, só para você e quem você autorizar. Se o escolhido já era público,
ele **continua público**: mude isso no painel antes de enviar.

Siga as partes "Básico", "Habilidades", "Voo" e "Android" do [roteiro](ROTEIRO_STUDIO.md). As
teclas H, K e L só existem no Studio: no celular, a barra da Ultimate enche batendo nos bonecos.
