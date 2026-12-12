# Portal3D — Melhorias e implementações futuras

Registro de propostas levantadas após os testes da versão consolidada (`release/portal3d`). São ideias para desenvolvimento posterior, não funcionalidades implementadas nem requisitos da entrega acadêmica (`Final`). As prioridades e a complexidade abaixo são estimativas iniciais, não compromissos de execução.

## Backlog

| ID | Proposta | Prioridade sugerida | Complexidade estimada | Estado |
| --- | --- | --- | --- | --- |
| M01 | Continuidade visual na travessia do jogador | Alta | Alta | Proposta |
| M02 | Renderização parcial durante a travessia | Alta | Alta | Proposta |
| M03 | Pegar e manipular objetos através dos portais | Alta | Média | Proposta |
| M04 | Propagação de luz através dos portais | Média | Muito alta | Proposta |
| M05 | Portais em superfícies transparentes (janela) | Média | Alta | Proposta |

### M01 — Continuidade da visão

**Motivação:** pequenas descontinuidades perceptíveis durante o teletransporte, inclusive em travessias repetidas. A câmera recebe um ajuste próximo à abertura e o jogador é reposicionado com folga de colisão na saída. Esses mecanismos podem gerar descontinuidade visual; a contribuição de cada um deve ser medida antes de alterar a física.

**Proposta:** investigar a transição da câmera entre referenciais, o plano near, o instante de cruzamento e a separação entre posição visual e posição física. Avaliar renderização com recorte no plano de saída e transição de câmera consistente com a transformação espacial. Não simplesmente interpolar entre pontos distantes do cenário, eliminar a folga de segurança ou recentralizar o jogador.

**Critério de conclusão:** transição visual contínua nas travessias parede–parede, parede–chão e chão–teto, sem passagem indevida por paredes, alterações artificiais de trajetória ou perda da orientação e velocidade esperadas. Considerar a decisão existente de manter o personagem vertical.

### M02 — Renderização parcial durante a travessia

**Motivação:** representar visualmente um objeto ou personagem enquanto ocupa os dois espaços conectados. A tolerância de clipping do cubo corrige o desaparecimento de faces junto à superfície, mas não implementa por si só essa representação simultânea.

**Proposta:** criar uma representação visual auxiliar transformada para o referencial do outro portal, com recortes complementares em ambos os lados. Manter um único corpo físico por objeto; investigar separadamente colisões nos dois espaços se necessário. Integrar as representações às máscaras de câmera, sombras e renderização recursiva, evitando duplicação visível e descarte incorreto.

**Critério de conclusão:** cubo visível parcialmente em ambos os portais durante a passagem, inclusive quando segurado; ausência de desaparecimento prematuro, duplicação integral ou corpos físicos duplicados. Verificar também o personagem quando observado através de um portal.

### M03 — Pegar o bloco do outro lado do portal

**Motivação:** permitir iniciar a interação com um objeto observado através da abertura sem atravessar o portal. O transporte de um cubo já segurado é uma funcionalidade existente e deve ser preservado.

**Proposta:** detectar a interseção do raio de interação com a abertura, transformar origem e direção pelo par de portais e continuar a consulta física no destino com o alcance restante. Verificar obstáculos, limite de alcance e validade do par. Integrar ao controlador de retenção do objeto e tratar a remoção ou o reposicionamento de um portal durante a interação. Começar com uma única travessia do raio; múltiplas travessias podem ser uma extensão.

**Critério de conclusão:** pegar, mover e soltar o cubo através do portal sem atravessar fisicamente a abertura; respeitar obstáculos e alcance, inclusive quando o par é desativado.

### M04 — Propagação de luz através dos portais

**Motivação:** uma conexão espacial ideal deveria permitir que raios luminosos cruzassem a abertura. A renderização por câmeras virtuais representa o cenário de destino, mas não equivale ao transporte de energia luminosa entre regiões.

**Proposta:** começar com iluminação direta aproximada, utilizando luzes virtuais transformadas, restrição à abertura e verificação de oclusão. Investigar sombras consistentes e prevenção de dupla contagem. Posteriormente, avaliar iluminação indireta, reflexos, múltiplas passagens e custo computacional. A iluminação fisicamente consistente é um problema de maior escopo; uma luz virtual isolada não basta para reproduzi-la.

**Critério de conclusão:** uma fonte de luz de um lado ilumina a região de saída de forma coerente com a posição, orientação e abertura dos portais; o efeito deixa de existir ao desativar o par e respeita obstáculos. Medir o impacto no desempenho.

### M05 — Portal na janela

**Motivação:** ampliar o conjunto de superfícies elegíveis. A janela atual possui transparência e uma abertura circular que permite disparar através dela, mas não aceita o posicionamento de portais.

**Proposta:** definir em quais regiões da janela um portal pode ser colocado; adaptar raycasting, validação de suporte, encaixe e obstruções à geometria não retangular da janela. Investigar recorte da superfície transparente, composição de profundidade e colisão da abertura de teletransporte. Não permitir que um portal invalide indiscriminadamente toda a colisão da janela.

**Critério de conclusão:** posicionar e atravessar um portal em uma região válida da janela, com visualização correta de ambos os lados, preservando a transparência e a colisão fora da abertura e o comportamento da abertura circular existente.

## Ordem recomendada e limites

- Investigar M01 e M02 em conjunto, pois compartilham questões de recorte e transição visual; validar cada mudança separadamente.
- Implementar M03 depois de confirmar a interação física com objetos na fronteira dos portais.
- Tratar M05 como extensão independente de geometria, materiais e colisões; M04 como frente de pesquisa de iluminação e desempenho.
- Preservar a liberdade de posicionamento e as transformações espaciais: não introduzir alinhamento automático de pares opostos nem recentralização artificial apenas para forçar ciclos infinitos. Diferenças de posição e orientação podem produzir deriva ou rotação geometricamente esperadas.
- Manter como pendências de validação o teste físico do gamepad e a confirmação dos termos de uso da ferramenta que gerou a textura do cubo.
- Não modificar a branch `Final` nem a `main` para implementar este backlog. A versão acadêmica permanece preservada; estas propostas não bloqueiam a publicação da versão consolidada.
