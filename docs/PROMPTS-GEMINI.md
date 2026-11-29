# Corrida do Matheus — prompts para o Gemini

Imagens para deixar mais bonitas a **câmera de trás** (corridas em 3D) e o **Enduro**, que o pacote da Kenney não cobre.

## Como gerar (vale para todas)

1. Copie **o estilo fixo** e cole no começo de cada pedido, seguido do prompt da imagem.
2. Gere **uma imagem por vez**. Se sair diferente do pedido (fundo que não é verde puro, cortado, com texto, de frente em vez de costas), peça de novo antes de mandar.
3. Me mande as imagens aqui na conversa, com o nome do arquivo que está em cada prompt (ex.: `kart-ursinho-tras.png`). Eu recorto o fundo verde, ajusto o tamanho e coloco no jogo.

### Estilo fixo (colar antes de cada prompt)

> Ilustração para um jogo infantil de kart para celular, no estilo de desenho animado 3D colorido e fofo, com contornos suaves, cores vivas e iluminação de dia ensolarado. Objeto único, inteiro, centralizado, sem cortar nenhuma parte, ocupando cerca de 80% da imagem. Fundo totalmente liso na cor verde pura #00FF00, sem sombra no chão, sem cenário, sem texto, sem letras, sem números, sem logotipos e sem marca d'água. Imagem quadrada 1024×1024. Personagem original, que não seja parecido com nenhum personagem conhecido de filme, desenho ou videogame.

## Parte 1 — Pilotos no kart, vistos por trás (12 imagens)

Esse é o ângulo da câmera do jogo: o kart está **de costas para quem olha**, um pouco de cima, indo para a frente. A carroceria do kart é **sempre vermelha pura e lisa** (eu troco a cor dentro do jogo conforme a pintura escolhida na garagem). Rodas pretas, detalhes cinza e nenhum número pintado.

Prompt base (troque o trecho entre colchetes):

> Um kart de corrida pequeno visto exatamente de trás e levemente de cima, com a carroceria vermelha pura e lisa, quatro rodas pretas largas, escapamento cinza e um aerofólio baixo. Sentado no kart, de costas para a câmera e com as mãos no volante, está [PILOTO]. Dá para ver a nuca e as costas do piloto, e as orelhas ou o capacete aparecendo acima do encosto do banco.

| Arquivo | [PILOTO] |
|---|---|
| `kart-capacete-tras.png` | uma criança com capacete de corrida branco com uma faixa azul e macacão azul |
| `kart-ursinho-tras.png` | um ursinho de pelúcia marrom e fofo, com orelhas redondas e um cachecol vermelho |
| `kart-cachorro-tras.png` | um cachorrinho caramelo de orelhas caídas, com coleira azul |
| `kart-gato-tras.png` | um gato laranja listrado, com rabo para cima |
| `kart-panda-tras.png` | um panda gordinho preto e branco |
| `kart-coelho-tras.png` | um coelho branco de orelhas compridas em pé |
| `kart-raposa-tras.png` | uma raposa laranja com rabo peludo de ponta branca |
| `kart-pinguim-tras.png` | um pinguim preto e branco com um gorro azul |
| `kart-sapo-tras.png` | um sapo verde-claro sorridente |
| `kart-leao-tras.png` | um leão com juba grande e volumosa cor de mel |
| `kart-robo-tras.png` | um robô redondo prateado com uma antena com luz azul na ponta |
| `kart-dino-tras.png` | um dinossauro verde fofinho com placas laranja nas costas |

## Parte 2 — Os mesmos karts de lado, em diagonal (12 imagens)

Serve para quando o kart faz curva ou aparece de lado na câmera. Gere **só o lado esquerdo**: o direito eu espelho no jogo.

> O mesmo kart de corrida e o mesmo piloto da imagem anterior, agora vistos em diagonal de trás pela esquerda (três quartos), um pouco de cima, com o kart apontando para a direita da imagem e para longe da câmera. Carroceria vermelha pura e lisa, rodas pretas, piloto de costas com as mãos no volante: [PILOTO].

Nomes: `kart-capacete-diagonal.png`, `kart-ursinho-diagonal.png` … (o mesmo nome da Parte 1, trocando `tras` por `diagonal`).

**Dica:** no Gemini, gere a diagonal na mesma conversa logo depois da imagem de trás do mesmo piloto, para ele manter a cara igual.

## Parte 3 — Beira da estrada do Enduro (10 imagens)

Vistos **de frente**, como se você estivesse na estrada olhando para eles. A base do objeto encosta na parte de baixo da imagem.

| Arquivo | Prompt |
|---|---|
| `enduro-arvore.png` | Uma árvore redonda e cheia, de copa verde-clara, com tronco marrom curto, vista de frente. |
| `enduro-pinheiro.png` | Um pinheiro alto em formato de cone, verde-escuro, visto de frente. |
| `enduro-pinheiro-neve.png` | Um pinheiro alto em formato de cone com neve branca nos galhos, visto de frente. |
| `enduro-cacto.png` | Um cacto verde de deserto com dois braços para cima e uma florzinha rosa no topo, visto de frente. |
| `enduro-pedra.png` | Uma pedra cinza grande e arredondada, com musgo verde em cima, vista de frente. |
| `enduro-boneco-neve.png` | Um boneco de neve sorridente com cachecol vermelho e nariz de cenoura, visto de frente. |
| `enduro-predio-1.png` | Um prédio de cidade colorido (vermelho), estreito e alto, com muitas janelas acesas, visto de frente, sem placas. |
| `enduro-predio-2.png` | Um prédio de cidade colorido (azul), largo e médio, com janelas e uma porta, visto de frente, sem placas. |
| `enduro-casinha.png` | Uma casinha de campo com telhado vermelho e cerca branca, vista de frente. |
| `enduro-placa-vazia.png` | Uma placa de estrada retangular verde com borda branca, presa em dois postes, totalmente vazia, sem nenhuma letra. |

## Ordem sugerida

1. Parte 1 do **ursinho** (é o piloto que o jogo usa por padrão): eu coloco no jogo e você vê se o estilo agrada.
2. Se gostar, o resto da Parte 1, depois a Parte 2.
3. Parte 3 por último. É a que menos muda o visual.
