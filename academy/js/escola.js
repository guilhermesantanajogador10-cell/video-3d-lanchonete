// Conteúdo fixo da escola. Para mudar um texto, edite aqui.
// TEMPS: temporadas. mods: nome do módulo -> [aplicação comercial, explicação alternativa].
window.TEMPS = [null,
{t:'Fundamentos digitais',d:'Como estudar, como uma agência funciona e como enxergar um problema de verdade.',labs:['briefing'],mods:{
 'Como estudar':['Mostre sua organização ao cliente: uma pasta limpa e um cronograma simples dão confiança antes da primeira arte.','Estudar é como treinar bola. Assistir ao jogo ajuda, mas quem aprende é o pé que toca na bola todo dia, um pouco.'],
 'A agência por dentro':['',''],
 'O negócio':['Explique o seu serviço em uma frase, dizendo para quem é e o que muda. Se o dono entende sem pedir explicação, a oferta está pronta.','Pense numa barraca de feira. Tem um produto principal, um preço à vista e um jeito de atender. Seu negócio precisa das mesmas três coisas.']},
 caso:['Uma padaria diz que precisa de "um site moderno". Você descobre que as pessoas ligam o dia inteiro para saber o horário e o preço do bolo. O que você proporia primeiro e que perguntas faria antes?',['Separei o pedido do problema real','Fiz pelo menos três perguntas ao dono','Propus o caminho mais simples antes do mais caro','Escrevi o que fica fora do trabalho']]},
{t:'Design gráfico',d:'Hierarquia, cor, letra e composição, com motivo para cada escolha.',labs:['cor','tipo','comp'],mods:{
 'Fundamentos visuais':['Quando o cliente pedir "destaca tudo", mostre duas versões lado a lado e pergunte o que ele leu primeiro em cada uma.','Uma peça é uma conversa. Se dez pessoas falam ao mesmo tempo, você não entende ninguém. Escolha quem fala primeiro.'],
 'Cor e letra':['Leve a paleta aplicada numa fachada e num post. Cor solta em quadradinho não ajuda o dono a decidir.','Cor é tempero e letra é voz. Tempero demais estraga a comida, e voz gritada cansa quem escuta.'],
 'Olhar crítico':['Ofereça uma revisão curta das artes atuais do cliente, com três ajustes explicados. É um serviço pequeno que abre conversa.','Olho crítico se treina como paladar. Prove, diga o nome do que sentiu e só depois mude a receita.']},
 caso:['Um panfleto de pizzaria tem fundo vermelho, texto amarelo, cinco fontes, nove sabores com foto e telefone pequeno. Escreva como você reorganizaria e por quê.',['Escolhi uma mensagem principal','Reduzi fontes e cores com motivo','Cuidei do contraste do texto','Deixei a ação fácil de achar']]},
{t:'Logos e identidade visual',d:'Do briefing ao manual: uma marca que funciona pequena, grande e em uma cor.',labs:['logo','briefing'],mods:{
 'Pesquisa e briefing':['Cobre a etapa de pesquisa dentro do projeto e mostre o resumo ao cliente. Ele vê que a marca nasceu do negócio dele.','Antes de costurar uma roupa, alguém tira medida. Pesquisa e briefing são a fita métrica da marca.'],
 'Criação do símbolo':['Apresente poucas opções, cada uma com uma frase de motivo. Muitas opções passam a decisão difícil para o cliente.','Imagine explicar o desenho por telefone. Se precisa de cinco frases, ele tem coisa demais.'],
 'Aula demonstrativa':['',''],
 'Identidade e entrega':['Entregue a pasta com nomes claros e uma página dizendo qual arquivo usar em cada lugar. Isso reduz pedidos de ajuda depois.','A marca é uma pessoa: o logo é o rosto, as cores são a roupa e o texto é o jeito de falar. O manual evita que ela apareça diferente a cada dia.']},
 caso:['A dona de um salão quer no logo uma tesoura, um espelho, uma coroa, o nome e "desde 2019". Escreva como você conduziria a conversa e que conceito defenderia.',['Perguntei o motivo de cada item','Expliquei o teste de tamanho pequeno','Defendi um conceito em uma frase','Dei um lugar útil para o que saiu do logo']]},
{t:'Fotografia e edição de imagens',d:'Luz, enquadramento, tratamento e criativos feitos com o celular.',labs:['comp','prompt'],mods:{
 'Captura':['Uma hora de fotos bem planejada rende material para site, post e cardápio. Leve a lista de usos pronta.','A câmera só anota a luz que existe. Procure a janela antes de procurar o filtro.'],
 'Tratamento':['',''],'Imagem com IA e criativos':['','']},
 caso:['Um restaurante quer trocar as fotos reais do cardápio por imagens feitas com IA, porque "ficam mais bonitas". O que você responde e o que propõe?',['Expliquei o risco de mostrar o que não será entregue','Propus melhorar luz e enquadramento','Indiquei um uso honesto para IA','Combinei por escrito quais imagens são geradas']]},
{t:'Edição de vídeo e motion design',d:'Gancho, ritmo, som, legenda e movimento que ajuda a entender.',labs:['video','anim'],mods:{
 'Roteiro e retenção':['Venda o roteiro como parte do serviço. O cliente aprova a ideia antes da gravação e você regrava menos.','Vídeo é fofoca bem contada: a pessoa fica porque quer saber o que vem depois. Mostre a pergunta primeiro.'],
 'Gravação e corte':['Combine um dia de gravação por mês com uma lista de cenas. Um dia organizado rende várias peças.','Cortar é tirar os "éééé" da conversa. O que sobra parece mais inteligente, e é a mesma pessoa.'],
 'Texto, som e acabamento':['Crie um padrão de legenda e abertura para cada cliente. O vídeo seguinte sai mais rápido e a marca fica reconhecível.','Som é metade do vídeo. Feche os olhos e escute: se cansou, a imagem não salva.'],
 'Publicação e cliente':['Entregue o arquivo final, a capa e a legenda juntos. O dono só precisa publicar.','Entregar vídeo sem capa e sem texto é como entregar comida sem prato.']},
 caso:['Um vídeo de 45 segundos começa com logo por 4 segundos, tem música alta sobre a fala e termina sem dizer o que fazer. Descreva sua versão de 20 segundos, cena por cena.',['O gancho aparece antes de 3 segundos','A fala ficou mais alta que a música','Cada cena traz algo novo','Existe uma chamada clara no fim']]},
{t:'UI e UX design',d:'O caminho da pessoa, a estrutura da tela e uma interface que todos conseguem usar.',labs:['comp','html'],mods:{
 'Fundamentos de UX':['',''],
 'Estrutura da experiência':['Aprove a estrutura antes do visual. Mudar uma caixa cinza leva um minuto; mudar a página pronta leva uma tarde.','A página é um corredor de mercado. O que a pessoa mais procura não pode ficar na última prateleira.'],
 'Interface e sistema':['','']},
 caso:['No site de uma clínica, três pessoas procuraram "quanto custa a avaliação" e desistiram. O botão de contato está só no rodapé. Proponha as mudanças e como você testaria.',['Parti da tarefa da pessoa','Reduzi passos ou dúvidas','Pensei em contraste, toque e texto','Descrevi um teste com pessoas']]},
{t:'Desenvolvimento de sites',d:'HTML, CSS, JavaScript, dados, domínio e publicação, sem pular segurança.',labs:['html','anim'],mods:{
 'Escolhas técnicas':['Explique a escolha em linguagem do dia a dia: quanto custa por mês, quem cuida e o que acontece se você sair.','Escolher tecnologia é escolher transporte. Para ir à esquina você não precisa de caminhão.'],
 'Construção':['Mostre a página no celular do próprio dono. É ali que o cliente dele vai abrir.','Site se monta como lanche: o pão é o HTML, o recheio visível é o CSS e quem entrega na mesa é o JavaScript.'],
 'Sistemas e dados':['',''],
 'Publicar e entregar':['Domínio e contas no nome do cliente, sempre. Escreva isso na proposta: é honestidade que vira argumento de venda.','Domínio é o endereço, hospedagem é o terreno e o site é a casa. Você pode reformar a casa sem mudar de endereço.']},
 caso:['Um cliente pede um cardápio digital com preços que mudam toda semana e um botão de pedido. Compare duas soluções, diga custo, manutenção e risco, e escolha uma.',['Comparei pelo menos dois caminhos','Falei de custo mensal e de quem atualiza','Cuidei de segurança e acesso','Justifiquei a escolha pelo problema']]},
{t:'IA e automação',d:'Pedir bem, conferir sempre e gastar pouco.',labs:['prompt'],mods:{
 'Método com IA':['Use a IA para chegar a três caminhos rápido e gaste seu tempo escolhendo e conferindo. É essa parte que o cliente paga.','A IA é um estagiário rápido que nunca visitou a loja. Sem contexto, ele chuta com confiança.'],
 'Ferramentas':['',''],
 'Biblioteca e revisão':['Uma biblioteca de prompts testados reduz seu tempo de produção sem baixar o preço do projeto.','Prompt bom é receita escrita. Quem anota não precisa adivinhar da próxima vez.']},
 caso:['A IA escreveu para um cliente: "mais de 500 clientes satisfeitos e nota 4,9 no Google". Você não tem essas informações. O que faz com o texto e como evita que aconteça de novo?',['Retirei a informação sem fonte','Pedi o dado real ao cliente','Reescrevi com algo verificável','Mudei o prompt para proibir invenção']]},
{t:'Marketing digital',d:'Texto que vende sem enganar, vitrine arrumada e busca local.',labs:['prompt'],mods:{
 'Copywriting':['Reescreva o título da bio do cliente usando as palavras que os clientes dele usam. É a mudança mais barata que existe.','Copy não é falar bonito. É responder à pergunta que a pessoa já estava fazendo na cabeça.'],
 'Vitrine e conteúdo':['Arrume a vitrine antes de vender conteúdo mensal. Post bom levando a um perfil confuso desperdiça visita.','Instagram é a vitrine da loja. Se ela não diz o que vende, ninguém entra para perguntar.'],
 'Busca local e ritmo':['Deixar horário, telefone e fotos certos no mapa costuma ser rápido e útil para o dono desde o primeiro dia.','Busca local é a placa na esquina. Quem procura já quer comprar; só precisa achar a porta.']},
 caso:['Uma loja de roupas posta todo dia "chegou novidade", tem muitas curtidas e poucas mensagens. Monte um plano de uma semana e diga como saberá se funcionou.',['Usei as três fases do funil','Cada conteúdo tem uma ação','Defini o que vou medir','Não usei urgência falsa']]},
{t:'Publicidade e métricas',d:'Anúncio planejado, testado e lido com calma. Tudo simulado, sem gastar.',labs:['metricas'],mods:{
 'Antes de anunciar':['Diga ao cliente o que precisa estar pronto antes de colocar dinheiro. Recusar um anúncio na hora errada constrói confiança.','Anúncio é um megafone. Se a mensagem está confusa, mais gente escuta a confusão.'],
 'Montar a campanha':['Registre por escrito objetivo, verba, prazo e quem paga a plataforma. A conta de anúncio fica no nome do cliente, com adulto responsável.','Montar campanha é preparar uma festa: quem convida, onde é, o que tem e a que horas acaba.'],
 'Ler e decidir':['Entregue um relatório de uma página: o que aconteceu, o que aprendemos e o que muda na próxima semana.','Métrica é painel do carro. Olhar só a velocidade não avisa que acabou a gasolina.']},
 caso:['Campanha fictícia: R$ 140 em 7 dias, 20 mil exibições, 400 cliques, 8 conversas, 1 venda. O CTR está bom. Faça as contas, ache o ponto fraco e proponha um teste.',['Calculei CTR, custo por clique e por conversa','Localizei a perda depois do clique','Propus um teste com uma variável','Não prometi resultado']]},
{t:'Prospecção, comunicação e vendas',d:'Pesquisar, abordar com respeito, ouvir, negociar e saber parar.',labs:['vendas','briefing'],mods:{
 'Encontrar e abordar':['Cinco abordagens pesquisadas valem mais que cinquenta copiadas, e não queimam seu nome no bairro.','Você bate na porta de alguém. Primeiro diz quem é, depois por que veio, e espera a pessoa abrir.'],
 'Conexão':['',''],
 'Descobrir e apresentar':['Comece a apresentação repetindo o problema com as palavras do cliente. Só depois mostre a solução.','Vendedor bom é igual a médico bom: pergunta antes de receitar.'],
 'Proposta e continuidade':['Envie a proposta com prazo de validade verdadeiro e o próximo passo escrito. Ninguém precisa adivinhar como começar.','Proposta é o cardápio do trabalho: o que vem no prato, quanto custa e quanto demora.']},
 caso:['O dono de uma oficina respondeu: "já paguei um cara e ele sumiu". Escreva a conversa até um próximo passo pequeno e honesto.',['Reconheci a experiência dele','Fiz uma pergunta antes de oferecer','Propus um passo pequeno e verificável','Não ataquei o outro profissional']]},
{t:'Administração de agência',d:'Preço, acordo, prazo, caixa e entrega sem confusão.',labs:['preco'],mods:{
 'Preço':['Mostre o que entra em cada valor. O cliente aceita melhor um preço maior quando entende o que está comprando.','Preço baixo demais é balde furado: quanto mais você trabalha, mais falta.'],
 'Acordos':['Escreva o acordo em linguagem simples e peça um "de acordo" por mensagem. Contratos e assinaturas passam por um adulto responsável se você for menor de idade.','Combinado é a regra do jogo antes de a bola rolar. Depois do gol, ninguém concorda com a regra.'],
 'Dinheiro e formalização':['Separe o dinheiro do negócio do seu desde o primeiro trabalho, mesmo que seja em um caderno.','Caixa é a caixa d\'água de casa. Não importa só quanto entra, mas se vai ter água no dia 20.'],
 'Entrega e suporte':['Faça da entrega um momento: mostre funcionando, ensine a usar e diga o que está incluído depois.','Entregar é passar a chave da casa. Você mostra onde fica o registro de água antes de ir embora.']},
 caso:['No meio do projeto o cliente pede uma loja virtual que não estava no escopo e lembra que "é rapidinho". Escreva sua resposta e calcule como apresentaria o adicional.',['Mantive o tom educado','Apontei o escopo combinado','Informei prazo e valor do adicional','Pedi aprovação por escrito']]},
{t:'Projetos profissionais',d:'Tudo junto: projetos conceito completos, portfólio e plano de execução.',labs:['avaliador','briefing'],mods:{
 'Portfólio':['Mostre três casos bem explicados. Processo e motivo convencem mais que uma galeria cheia.','Portfólio é prova de matemática: o professor quer ver a conta, não só o resultado.'],
 'Projetos completos':['',''],
 'Plano de execução':['Transforme o plano em rotina visível: uma lista de prospecção, uma de produção e uma de estudo por semana.','Um prédio sobe um andar por vez. O plano diz qual é o andar desta semana.']},
 caso:['Apresente um projeto conceito em cinco parágrafos: contexto, problema, decisão, resultado visual e o que você faria diferente.',['Está rotulado como projeto conceito','Explica o motivo das decisões','Não inventa resultado','Mostra o que aprendi']]}
];

window.CASOS_ETAPAS = [
 ['Pesquisa de mercado','Liste cinco concorrentes, o que todos fazem e o que ninguém mostra.',['h1-4','h3-1']],
 ['Briefing','Resuma em uma página: público, problema, serviços, perguntas repetidas e três palavras.',['lab-briefing','h1-3']],
 ['Logo','Escreva o conceito em uma frase e descreva o símbolo escolhido. Teste em 16 px e em uma cor.',['n3-1','lab-logo']],
 ['Identidade visual','Defina cores com código, fontes e tom de voz.',['n2-2','lab-cor','lab-tipo']],
 ['Fotografias comerciais','Faça a lista de fotos: uso, enquadramento, luz e o que não pode aparecer.',['n4-1','n4-2']],
 ['Criativos publicitários','Escreva três ideias diferentes, uma por peça, com título de até seis palavras.',['n4-5']],
 ['Vídeo publicitário','Escreva o storyboard de 20 segundos, com duração e som de cada cena.',['n5-1','lab-video']],
 ['Cardápio ou catálogo digital','Organize os itens, os preços de exemplo e a ação de pedido.',['n6-2','lab-html']],
 ['Site','Descreva as seções na ordem das dúvidas e o texto do botão principal.',['n6-1','n7-1']],
 ['Estratégia de marketing','Planeje duas semanas de conteúdo e o que será medido.',['n9-2','n10-1']],
 ['Proposta comercial','Escreva escopo, o que fica fora, prazo, valor de exemplo e pagamento.',['lab-preco','v8-5']],
 ['Apresentação final','Conte o caso em cinco parágrafos e avalie com critérios.',['lab-avaliador','n13-1']]
];
window.PROJETOS = [
 {id:'brasa',n:'Brasa 71',r:'Hamburgueria',p:'quente, direto, de casa',b:'Casal com chapa pequena em Salvador. Abre de quinta a domingo à noite. Oito lanches, a maioria para retirada. As pessoas perguntam preço, se está aberto e se entrega. Quer parecer artesanal sem parecer caro. Não quer caveira, neon nem personagem.',c:'Foto do cardápio precisa ser do lanche real.'},
 {id:'corte',n:'Corte Certo',r:'Barbearia',p:'firme, limpo, pontual',b:'Barbearia de bairro com duas cadeiras. Atende por ordem de chegada e quer passar para hora marcada. O perfil tem fotos escuras e o preço nunca aparece. O dono responde no intervalo entre um corte e outro.',c:'Comece pelo WhatsApp com mensagem pronta antes de pensar em sistema.'},
 {id:'mare',n:'Maré',r:'Loja de roupas',p:'leve, colorida, perto',b:'Loja pequena de roupa de praia. Vende pelo Instagram e na loja. Muita curtida, pouca mensagem. As dúvidas são tamanho, troca e entrega. A dona quer um catálogo fácil de atualizar.',c:'Mostre tabela de medidas, regra de troca e cor fiel nas fotos.'},
 {id:'pulso',n:'Pulso',r:'Academia',p:'constante, claro, acolhedor',b:'Academia de bairro com sala de musculação e três aulas em grupo. Quer mais aulas experimentais. Quem nunca treinou tem vergonha de entrar. Os horários mudam e ninguém sabe onde ver.',c:'Não prometa corpo nem prazo de resultado.'},
 {id:'sorriso',n:'Sorriso Claro',r:'Clínica odontológica',p:'calma, precisa, humana',b:'Duas profissionais atendendo de segunda a sexta. Pacientes têm medo e perguntam se dói, quanto custa a avaliação e se aceita convênio. O site atual não abre bem no celular.',c:'Publicidade de saúde tem regras do conselho profissional. Quem confirma o que pode é a responsável técnica.'},
 {id:'atelie',n:'Ateliê 27',r:'Barbearia premium',p:'silêncio, precisão, tempo',b:'Uma cadeira, um cliente por hora. O barbeiro largou o salão cheio para atender com calma. Cobra mais e precisa explicar o motivo sem parecer arrogante.',c:'Este é o projeto do curso em HTML. Compare com a Corte Certo: mesmo ramo, posição diferente.'}
];

window.GLOSSARIO = `Hierarquia|Ordem em que o olho lê os elementos de uma peça.|2
Contraste|Diferença entre dois elementos, como claro e escuro ou grande e pequeno.|2
Alinhamento|Organização dos elementos em linhas invisíveis.|2
Respiro|Espaço vazio que separa e valoriza o que importa.|2
Kerning|Ajuste do espaço entre duas letras específicas.|2
Tracking|Espaço igual entre todas as letras de uma palavra.|2
Entrelinha|Distância entre as linhas de um texto.|2
Serifa|Pequeno acabamento nas pontas das letras de algumas fontes.|2
Matiz|O nome da cor no círculo: vermelho, azul, verde.|2
Saturação|Força da cor, de apagada a viva.|2
HEX|Código de cor usado na tela, como #1F4BFF.|2
RGB|Mistura de luz vermelha, verde e azul. Usada em telas.|2
CMYK|Mistura de quatro tintas. Usada em impressão.|2
Briefing|Documento que reúne o que o cliente precisa, para quem e com quais limites.|3
Conceito|A ideia que orienta a criação, escrita em uma frase.|3
Monograma|Símbolo desenhado com iniciais.|3
Assinatura visual|Símbolo e nome juntos, na proporção definida.|3
Manual de marca|Guia com regras de uso do logo, cores, fontes e tom.|3
Vetor|Imagem feita de formas matemáticas. Aumenta sem perder qualidade.|3
Rebranding|Mudança planejada na forma como a marca se apresenta.|3
Projeto conceito|Trabalho criado para estudo ou portfólio, sem cliente real. Sempre rotulado.|3
Regra dos terços|Guia que divide a imagem em nove partes para posicionar o assunto.|4
Exposição|Quantidade de luz registrada na foto.|4
Temperatura|Aparência mais quente ou mais fria da luz.|4
PNG|Formato de imagem que guarda transparência.|4
WebP|Formato de imagem leve para sites.|4
Criativo|Peça de anúncio: imagem ou vídeo, com texto.|4
Gancho|Primeiros segundos que fazem a pessoa continuar assistindo.|5
Retenção|Quanto do vídeo as pessoas assistem.|5
Storyboard|Quadrinhos que planejam as cenas antes da gravação.|5
Corte J|O som da próxima cena entra antes da imagem.|5
Corte L|O som da cena anterior continua sobre a próxima imagem.|5
B-roll|Imagens de apoio que cobrem a fala.|5
Keyframe|Marca na linha do tempo que guarda o estado de um objeto.|5
Área segura|Parte da tela que os botões do aplicativo não cobrem.|5
CTA|Chamada para ação: o que a pessoa deve fazer agora.|5
UX|Experiência de quem usa: o caminho, as dúvidas e o resultado.|6
UI|Interface: o que se vê e toca.|6
Wireframe|Esqueleto da tela, sem cor nem foto.|6
Protótipo|Simulação clicável de um produto.|6
Design system|Regras e peças reutilizáveis de uma interface.|6
Acessibilidade|Permitir que pessoas com condições diferentes usem o mesmo produto.|6
Texto alternativo|Descrição de uma imagem para leitores de tela.|6
HTML|Linguagem que organiza o conteúdo de uma página.|7
CSS|Linguagem que define a aparência.|7
JavaScript|Linguagem que dá comportamento à página.|7
Responsivo|Que se adapta a tamanhos de tela diferentes.|7
Landing page|Página com um só objetivo.|7
Domínio|Endereço do site, como exemplo.com.br.|7
DNS|Sistema que liga o domínio ao servidor.|7
Hospedagem|Serviço que mantém o site no ar.|7
Repositório|Pasta do projeto com histórico de versões.|7
Commit|Registro do estado do projeto, com uma mensagem.|7
Deploy|Publicação de uma versão do site.|7
Banco de dados|Lugar organizado para guardar informações.|7
RLS|Regra que define quem acessa cada linha do banco.|7
Cache|Cópia guardada pelo navegador para abrir mais rápido.|7
Prompt|Pedido escrito para uma IA.|8
Contexto|Tudo o que a IA considera ao responder.|8
Alucinação|Informação falsa dita pela IA com segurança.|8
Skill|Pasta com instruções que a IA carrega quando a tarefa combina.|8
Token (IA)|Pedaço de texto usado para contar o uso da IA.|8
Copywriting|Texto feito para levar a uma ação, com clareza e verdade.|9
Funil|Caminho da descoberta até a compra.|9
Bio|Texto curto do perfil que diz o que é, para quem e como chamar.|9
SEO local|Cuidados para aparecer em buscas da região.|9
CPM|Custo por mil exibições.|10
CTR|Porcentagem de pessoas que clicam depois de ver.|10
CPC|Custo por clique.|10
CPA|Custo por aquisição ou por ação combinada.|10
ROAS|Receita dividida pelo gasto em anúncio. Não é lucro.|10
Teste A/B|Comparação de duas versões com uma só diferença.|10
Conversão|Quando a pessoa faz a ação desejada.|10
Prospecção|Busca e contato com possíveis clientes.|11
Rapport|Sintonia que nasce da atenção ao outro.|11
Objeção|Dúvida ou motivo que impede a decisão.|11
Follow-up|Retorno educado depois de um contato.|11
SPIN|Sequência de perguntas: situação, problema, implicação e necessidade.|11
Escopo|Lista do que está e do que não está incluído.|12
Sinal|Parte do valor paga antes de começar.|12
Margem|Parte do preço que sobra depois dos custos.|12
Receita recorrente|Valor que se repete todo mês.|12
Fluxo de caixa|Registro do que entra e do que sai, com datas.|12
LGPD|Lei brasileira de proteção de dados pessoais.|12`.split('\n').map(l=>{const [t,d,s]=l.split('|');return {t,d,s:+s}}).sort((a,b)=>a.t.localeCompare(b.t,'pt'));

// [temporada, título, endereço, tipo]. Vídeos: título e link vieram da busca; não foram assistidos.
window.REFS = [
[2,'Os princípios do Design Gráfico','https://www.youtube.com/watch?v=lnhbFOzgGac','v'],
[2,'Tipografia: guia para iniciantes','https://www.youtube.com/watch?v=HwGuL7EsWRI','v'],
[2,'Teoria das cores para iniciantes','https://www.youtube.com/watch?v=p1Nzg5wLdaI','v'],
[2,'Curso de Design Gráfico (playlist)','https://www.youtube.com/playlist?list=PLlSoD8PAohqSxr1GardoHDXh0o43bfOXm','v'],
[2,'Google Fonts: catálogo de fontes gratuitas','https://fonts.google.com','s'],
[3,'Curso de Identidade Visual (playlist)','https://www.youtube.com/playlist?list=PLwgL9IEA0PxUg2vmcU7zQj83VKcyLuTNX','v'],
[3,'INPI: registro de marca no Brasil','https://www.gov.br/inpi/pt-br','s'],
[4,'Foto de produto com o celular: iluminação','https://www.youtube.com/watch?v=57KaQ6es_9A','v'],
[4,'Como fotografar produtos com uma fonte de luz','https://www.youtube.com/watch?v=n3GIailBjFc','v'],
[4,'Configurar o celular para fotografar produto','https://www.youtube.com/watch?v=iayxukX7KN0','v'],
[5,'Aulão de keyframe no CapCut','https://www.youtube.com/watch?v=L5hrWkmg-YI','v'],
[5,'Como editar no CapCut: guia para iniciantes','https://www.youtube.com/watch?v=0VL0ybjvqrg','v'],
[6,'Curso de Figma, UX e UI','https://www.youtube.com/watch?v=XCIeljTsCVI','v'],
[6,'Como criar wireframes do zero','https://www.youtube.com/watch?v=-khZLAsG3d4','v'],
[6,'WCAG: regras internacionais de acessibilidade','https://www.w3.org/WAI/standards-guidelines/wcag/','s'],
[7,'Curso em Vídeo: HTML5 e CSS3 (playlist)','https://www.youtube.com/playlist?list=PLHz_AreHm4dkZ9-atkcmcBaMZdmLHft8n','v'],
[7,'Git e GitHub para iniciantes','https://www.youtube.com/watch?v=_BGPayFgzQ4','v'],
[7,'Controle de acesso com RLS no Supabase','https://www.youtube.com/watch?v=iFzkI4whgTI','v'],
[7,'MDN: documentação de HTML, CSS e JavaScript','https://developer.mozilla.org/pt-BR/','s'],
[7,'Supabase: planos e limites','https://supabase.com/pricing','s'],
[7,'Vercel: limites do plano','https://vercel.com/docs/limits','s'],
[8,'Claude Code: documentação de skills (inglês)','https://code.claude.com/docs/en/skills','s'],
[8,'Criando um site com Claude Code','https://www.youtube.com/watch?v=XG7ldFCRq70','v'],
[9,'Google Meu Negócio: criar e otimizar o perfil','https://www.youtube.com/watch?v=me5G8XUL87s','v'],
[9,'SEO local passo a passo','https://www.youtube.com/watch?v=kMunScSKgbc','v'],
[10,'CPA, ROAS, CTR e CPM: quais métricas analisar','https://www.youtube.com/watch?v=gGpzEOWitb8','v'],
[10,'Biblioteca de Anúncios da Meta: veja anúncios ativos','https://www.facebook.com/ads/library','s'],
[11,'SPIN Selling: perguntas de situação','https://www.youtube.com/watch?v=g2LqmgCIRO8','v'],
[12,'Sebrae: como definir o preço','https://www.youtube.com/watch?v=4McVGNGz5fs','v'],
[12,'Sebrae: como calcular o preço de venda','https://respostas.sebrae.com.br/pergunta/como-calcular-o-preco-de-venda-do-produto-e-servico/','s'],
[12,'LGPD: texto da lei','https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm','s']
];
