# Portal3D — Melhorias, limitações e evolução futura

Registro técnico evolutivo da branch `release/portal3d`, com revisão de código no commit [`09023cfe573698c903af210f85f97e0fba8de417`](https://github.com/VRoccoT/Godot-Portal-Game/tree/09023cfe573698c903af210f85f97e0fba8de417). Preserva as cinco propostas iniciais e acrescenta uma avaliação de engenharia. Não são requisitos da entrega acadêmica (`Final`) nem funcionalidades já implementadas.

## Referência e estado

- Fontes: código remoto (`jogador.gd`, `portal.gd`, `CenarioComCorte.gdshader`, `portal.gdshader`, `project.godot`), README e versão anterior deste documento; relatos de testes do grupo durante a consolidação. A revisão foi estática, sem executar novas simulações no Godot.
- Resultados relatados: validação em clone limpo 6/6 antes da correção final do cubo; 4/4 testes direcionados depois da alteração de clipping. Foram preservados menu, travessia, transporte, posicionamento, recursão e janela. O mapeamento do gamepad segue sem teste físico. Não confundir os testes da release com os da branch `Final`.
- Estados: **limitação observada** = comportamento relatado; **limitação conhecida/constatada** = restrição verificável pelo código ou documentação; **risco a investigar** = hipótese ainda sem reprodução; **proposta/expansão/pesquisa** = desenvolvimento futuro. Prioridades e complexidades são estimativas técnicas, não prazos ou compromissos.

## Backlog consolidado

| ID | Proposta | Prioridade | Complexidade estimada | Estado |
| --- | --- | --- | --- | --- |
| M01 | Continuidade visual na travessia do jogador | Alta | Alta | Limitação observada |
| M02 | Renderização parcial durante a travessia | Alta | Alta | Proposta |
| M03 | Pegar e manipular objetos através dos portais | Alta | Média | Proposta |
| M04 | Propagação de luz através dos portais | Média | Muito alta | Pesquisa |
| M05 | Portais em superfícies transparentes (janela) | Média | Alta | Limitação conhecida |
| M06 | Instrumentação e diagnóstico de travessias | Alta | Baixa–média | Proposta; deriva observada |
| M07 | Passo físico e conservação da velocidade/energia | Alta | Alta | Limitação conhecida |
| M08 | Colisões robustas para formas e travessias parciais | Alta | Alta | Risco identificado por leitura do código |
| M09 | Sobreposição de portais e identificação da face | Alta | Média | Limitação demonstrável no código; caso a reproduzir |
| M10 | Posicionamento por geometria local e feedback | Média | Média–alta | Limitação de escopo |
| M11 | Plano de recorte e projeção das câmeras virtuais | Alta | Alta | Aproximação existente |
| M12 | Recursão e resolução adaptativas | Alta | Média–alta | Oportunidade de otimização |
| M13 | Consistência de cor, profundidade e sombras | Média | Média–alta | Risco de qualidade a investigar |
| M14 | Testes de regressão e benchmarks reproduzíveis | Alta | Média | Processo a melhorar |
| M15 | Modularização e fonte única de parâmetros | Alta | Média | Dívida técnica constatada |
| M16 | Generalização da interação e dos objetos | Média | Média–alta | Limitação de escopo |
| M17 | Orientação livre e gravidade alternativa | Baixa | Muito alta | Expansão opcional; decisão atual preservada |
| M18 | Suportes inclinados, móveis e geometria arbitrária | Média | Alta–muito alta | Expansão de escopo |
| M19 | Múltiplos pares e grafo de portais | Baixa | Muito alta | Expansão arquitetural |
| M20 | Demonstração, usabilidade e acessibilidade | Média | Baixa–média | Pendência e proposta |
| M21 | Design de níveis, mecanismos e acabamento audiovisual | Baixa | Média–alta | Expansão opcional |
| M22 | Som, raios e outros fenômenos através dos portais | Baixa | Alta | Pesquisa/expansão |
| M23 | Distribuição, documentação e procedência dos recursos | Alta | Baixa–média | Pendência documental confirmada |

## Detalhamento das propostas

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

### M06 — Instrumentação e diagnóstico de travessias

**Motivação:** desvios laterais em travessias repetidas e pequenas subidas ao sair de portais verticais foram observados. Não está demonstrado que sejam erros numéricos ou de transformação: centros e orientações distintos também geram deslocamentos e rotações acumulados.

**Abordagem:** registrar transformações de entrada/saída, posição no plano, posição mapeada teórica e aplicada, velocidade, ângulos, correções de colisão e tempo restante do passo físico. Comparar pares geometricamente alinhados, pares com rotação relativa conhecida e pares desalinhados. Adicionar modo de depuração opcional, sem logs por quadro em produção.

**Aceitação:** em testes controlados, explicar o deslocamento observado pela transformação esperada ou identificar o resíduo introduzido pelo controlador. Não aplicar alinhamento automático nem recentralizar o jogador para mascarar diferenças.

### M07 — Passo físico e conservação da velocidade/energia

**Motivação:** em `_finalizar_travessia`, o jogador é reposicionado no ponto de cruzamento interpolado e depois transportado com uma distância mínima de saída (0,55 m na parede; 1,05 m em superfícies horizontais). O bloco tem deslocamento fixo de 0,65 m. A compensação de energia atual trata especificamente o caso piso–piso. São aproximações úteis para evitar colisões, não uma simulação contínua completa.

**Abordagem:** usar detecção varrida do cruzamento, calcular o restante do passo e aplicá-lo no destino com consultas de colisão; determinar a distância de saída pelo suporte real da forma e obstáculos. Investigar energia potencial e impulso sem impor conservação global ingênua: a conexão entre alturas diferentes permite ganho ou perda de energia gravitacional na região percorrida. Tratar separadamente a energia artificial de reposicionamentos. Testar velocidades altas, saídas próximas de outra superfície e múltiplas travessias no mesmo passo com limite de segurança.

**Aceitação:** ausência de tunneling e de impulsos artificiais indevidos nos testes, comparação analítica da transformação de velocidade e das correções; preservar a resposta já validada de jogador e cubo.

### M08 — Colisões robustas para formas e travessias parciais

**Motivação:** a travessia do cubo livre usa sobreposição de `Area3D`, limites do centro (1,05 e 1,80 m), limiar de z e cooldown de 0,15 s. Esses critérios não descrevem todo o volume de um objeto orientado, nem garantem por si só que ele cruza na direção correta. A exceção de colisão desativa a colisão com o corpo de suporte, não apenas com a abertura. São pontos a testar, não falhas reproduzidas nesta revisão.

**Abordagem:** calcular projeção da forma sobre os eixos do portal, detectar passagem direcional e usar consultas varridas e volumes de saída. Substituir cooldown temporal fixo por estado de travessia e liberação após afastamento suficiente, se os testes sustentarem. Considerar representações de colisão complementares quando necessário, sem criar duas massas independentes (M02). Tratar reset, desaparecimento do suporte, reentrada e bloqueio na saída.

**Aceitação:** cubos rotacionados, corpos maiores que a abertura, múltiplos objetos, alta velocidade e tentativas de atravessar fora da moldura; sem passagens indevidas, objetos presos, duplicação de impulso ou colisões desativadas permanentemente.

### M09 — Sobreposição de portais e identificação da face

**Motivação:** `_atirar_portal` só chama `_portais_sobrepostos` quando os dois portais compartilham a mesma `superficie`. O SAT atual testa eixos tangenciais, sem verificar coplanaridade ou a identidade da face. Em faces opostas de um mesmo BoxShape3D, duas projeções coincidentes podem ser rejeitadas embora ocupem planos diferentes. Em suportes distintos com bordas vizinhas, sobreposição espacial não é testada pelo mesmo mecanismo.

**Abordagem:** identificar a face por normal e plano no referencial do suporte; aplicar SAT bidimensional apenas a aberturas coplanares e teste espacial de interferência para faces distintas. Considerar moldura e volumes de passagem, evitando proibir configurações válidas.

**Aceitação:** impedir sobreposição na mesma face, permitir pares válidos em faces opostas de um bloco e avaliar contatos junto a quinas ou entre suportes diferentes. Confirmar o comportamento no Godot antes de classificar como bug observado.

### M10 — Posicionamento por geometria local e feedback

**Motivação:** o suporte elegível é atualmente um StaticBody3D com filho `CollisionShape3D` do tipo BoxShape3D. A altura mínima absoluta de 2,20 m para candidatos verticais não expressa a altura local de pisos/plataformas. A busca usa quatro direções e distâncias discretas até 1,5 m; não garante a solução mais próxima e pode rejeitar uma alternativa diagonal válida.

**Abordagem:** definir superfícies portaláveis por componente/metadado, trabalhar no plano da face, calcular região de encaixe e procurar o candidato válido mais próximo dentro de um deslocamento máximo. Considerar piso local e a abertura necessária em vez de altura global fixa. Exibir prévia/mira válida e motivo de rejeição (suporte, área, obstrução, sobreposição). Preservar margem de 2 cm e tolerâncias existentes até validação específica; não confundir ajuste na própria face com alinhamento automático entre portais, que foi rejeitado.

**Aceitação:** suportes pequenos, plataformas em alturas diferentes, cantos e obstruções diagonais; feedback confiável e nenhuma posição fora do suporte.

### M11 — Plano de recorte e projeção das câmeras virtuais

**Motivação:** o recorte usa plano near dinâmico (calculado com os quatro cantos) e `discard` de fragmentos no plano de saída. O plano visual fica 5 cm à frente do suporte; a tolerância do cubo de 6 cm corrige um defeito observado, mas é um ajuste localizado. O near convencional é perpendicular à direção de visão, não necessariamente ao plano de saída.

**Abordagem:** avaliar recorte no plano físico/visual com convenção explícita, tolerâncias por material ou objeto e projeção oblíqua quando suportada pela arquitetura/versão do motor. Considerar composição por máscara e profundidade, sem presumir que a API Godot permita matriz de projeção arbitrária diretamente. Preservar a identificação por máscaras de câmera, que corrigiu recorte indevido da câmera principal. Medir interação com transparência, sombras, bordas e câmeras rasantes; integrar a M01/M02.

**Aceitação:** comparar capturas de referência em ângulos rasantes, câmera próxima, cubo encostado, janela e recursão. Sem faces indevidamente cortadas nem geometria atrás da abertura visível.

### M12 — Recursão e resolução adaptativas

**Motivação:** a versão atual possui 1 a 4 níveis por portal, padrão 3, escalas 0,75/0,50/0,35/0,25 e culling conservador. Com duas cadeias de três níveis há até seis SubViewports ativos, além da câmera principal. O custo varia com cobertura na tela, profundidade, resolução e hardware. A versão anterior otimizada teve cerca de 25 FPS em recursão no teste relatado; não é um benchmark universal nem medição atual.

**Abordagem:** medir tempo de GPU e CPU, área projetada e quantidade de níveis ativos. Selecionar resolução e profundidade por orçamento de quadro e cobertura efetiva da abertura; usar histerese para evitar oscilações. Avaliar recorte de renderização à área do portal, redução de atualizações quando o conteúdo realmente permanece estático e reúso de recursos. Ajustar ordem de renderização do nível mais profundo ao mais próximo quando necessário; medir latência temporal e evitar textura desatualizada.

**Aceitação:** ganho mensurável em frame time (mediana e percentis) nos mesmos cenários, sem regressões de recursão, atraso visível ou cintilação. Metas de FPS definidas após medir hardware/resolução.

### M13 — Consistência de cor, profundidade e sombras

**Motivação:** as telas de portal usam SCREEN_UV e conversão sRGB–linear; os materiais internos e o ambiente das câmeras são configurados para reduzir diferenças de exposição. Há correções empíricas de cor e o recorte por fragmento pode afetar passes de sombra/profundidade de maneira distinta. Transparência e oclusão também exigem cuidado.

**Abordagem:** estabelecer referências de cor e luminância na visão direta e em níveis recursivos, verificar configuração HDR/tone mapping/espaço de cor, investigar sombras do personagem e cubo na abertura e ordenar passes transparentes. Avaliar redução da projeção triplanar em superfícies cuja UV já seja adequada somente após perfilamento.

**Aceitação:** diferenças visuais medidas ou justificadas, sem acúmulo de mudanças de cor por nível, sem sombras/oclusão incorretas nos casos de referência.

### M14 — Testes de regressão e benchmarks reproduzíveis

**Motivação:** foram realizados muitos testes manuais e os seis testes gerais passaram em clone limpo antes da correção final do clipping do cubo; os quatro testes direcionados do clipping também passaram. Não há evidência de uma suíte automatizada na revisão dos arquivos principais. Alterações sucessivas podem reintroduzir erros já resolvidos.

**Abordagem:** criar cenas de teste mínimas e scripts Godot headless para matemática e lógica física; executar testes visuais em ambiente com GPU, com capturas e tolerâncias de comparação. Registrar commit, versão Godot, driver, resolução, configuração, sequência de inputs e resultados. Cobrir todos os pares de orientação, margem inferior, limpeza durante travessia, portais adjacentes, janela, cubo e interação. Medir tempos de quadro e uso de memória em cenários sem portais, um portal, par e recursão. Tratar automação de build e testes no CI quando houver benefício.

**Aceitação:** procedimento documentado e repetível em clone limpo; regressões conhecidas detectáveis sem depender apenas de observação subjetiva. Não afirmar suporte a outro hardware/SO sem testes.

### M15 — Modularização e fonte única de parâmetros

**Motivação:** `jogador.gd` tem 957 linhas e reúne input, movimento, posicionamento, travessia, consulta de colisões e retenção do cubo. `portal.gd` tem 417 linhas e reúne renderização, estado e transporte físico. Dimensões e tolerâncias (por exemplo 1,0/1,75/0,05) aparecem em diferentes scripts e shaders. Os globais de posição das câmeras (`corte_*_cam*`) ainda são atualizados e declarados apesar de o clipping atual identificar câmeras por máscara.

**Abordagem:** extrair módulos pequenos com contratos tipados (transformação/pareamento, posicionamento, travessia, renderizador, interação, configuração), recurso comum de dimensões e tolerâncias e convenção documentada de camadas. Unificar cálculos repetidos e lógica compartilhada de shader, mantendo material transparente separado quando preciso. Antes de retirar globais legados, localizar todos os consumidores e validar recursão/limpeza. Evitar refatoração ampla sem testes M14.

**Aceitação:** parâmetros não divergentes, componentes reutilizáveis em cenas de teste, responsabilidades claras e resultados equivalentes ao baseline validado.

### M16 — Generalização da interação e dos objetos

**Motivação:** a retenção foi ajustada para o cubo de lado 0,8 m e usa raios/folgas fixos (0,693 e 0,72 m), controle angular e restauração de gravidade 1,0 e amortecimento angular 0,0 ao soltar. Essas escolhas funcionam para o objeto atual, mas não são gerais. A aquisição inicial usa raycast direto; M03 trata a interação remota.

**Abordagem:** componente de objeto carregável com dimensões, massa, propriedades originais e regras de retenção; salvar/restaurar estado real, não valores presumidos. Usar varredura da forma na movimentação, limitar força/velocidade e tratar obstruções sem oscilações, impulsos enormes ou soltura inesperada. Avaliar múltiplos cubos, objetos não cúbicos e interação com mecanismos.

**Aceitação:** objetos de tamanhos/massas diferentes, retenção, soltura e transporte através de portais sem alterações permanentes de propriedades físicas ou interpenetração.

### M17 — Orientação livre e gravidade alternativa

**Motivação:** o jogador permanece vertical; a câmera é reconstruída em yaw/pitch com pitch limitado. Isso favorece o controle e simplifica a cápsula, mas não preserva todo o roll em transformações arbitrárias.

**Abordagem:** estudar modos opcionais de reorientação, transição de roll e gravidade local; avaliar suporte da cápsula, controle de movimento, câmera, conforto e interação com M01/M07. Não substituir o modo vertical padrão automaticamente.

**Aceitação:** modo escolhido explicitamente, controle estável após travessias e compatibilidade com o modo existente. Testar rotações arbitrárias de forma separada.

### M18 — Suportes inclinados, móveis e geometria arbitrária

**Motivação:** o ambiente atual utiliza principalmente superfícies estáticas retangulares; suportes dinâmicos ou malhas complexas extrapolam o contrato de posicionamento e colisão. M05 é um caso específico.

**Abordagem:** representar pose do portal relativamente ao suporte, verificar região coplanar e colisão, definir regras de movimento e impedir perda do suporte. Para suporte móvel, incorporar velocidade linear e angular do referencial na transformação de velocidade relativa; invalidar a passagem de modo seguro se o suporte for removido. Não assumir que toda malha seja portalável.

**Aceitação:** rampas, superfícies em diferentes orientações e, em etapa posterior, plataformas móveis; encaixe estável, renderização consistente e travessia segura.

### M19 — Múltiplos pares e grafo de portais

**Motivação:** as cadeias A/B e camadas reservadas 10–19 foram concebidas para dois portais e até quatro níveis. Mais pares exigiriam distinguir cada caminho de recursão, não apenas o identificador A/B; o limite de camadas não escala indefinidamente.

**Abordagem:** gerenciador de conexões e árvore/grafo de visibilidade por câmera, orçamento global de renderização e identificadores de recorte escaláveis. Definir vínculos direcionais ou bidirecionais e evitar ciclos não limitados de raycasts e renderização. Reutilizar módulos de M15.

**Aceitação:** três ou mais pares em cena, caminhos recursivos distintos, pareamento e desativação consistentes, limites de memória e tempo previsíveis.

### M20 — Demonstração, usabilidade e acessibilidade

**Motivação:** menu inicial/pausa e controles de teclado/mouse foram validados, mas o gamepad ainda não foi testado fisicamente. O usuário não recebe necessariamente indicação clara do motivo de disparos rejeitados.

**Abordagem:** testar controles em gamepads reais (eixos, deadzone, desconexão, pausa e salto), oferecer sensibilidade/FOV e opções de qualidade gráfica, remapeamento, contraste das bordas e distinção além da cor. Exibir FPS e profundidade opcional, ajuda contextual, reset de jogador/cubo e cenas de demonstração selecionáveis.

**Aceitação:** executar toda a demonstração com teclado/mouse e gamepad testado; configurações previsíveis e recuperação de posições inválidas. Não declarar compatibilidade universal.

### M21 — Design de níveis, mecanismos e acabamento audiovisual

**Motivação:** a arena serve para demonstrar a tecnologia; uma expansão para jogo exigiria objetivos e progressão próprios.

**Abordagem:** criar desafios curtos de conservação de impulso, recursão, transporte de cubos, botões/placas de pressão, portas e plataformas. Melhorar animações, áudio, efeitos de disparo, feedback de travessia e HUD. Introduzir checkpoints e reset, sem transformar a arena de referência em nível experimental instável.

**Aceitação:** níveis com objetivos verificáveis, soluções jogáveis e cenas de teste preservadas; efeitos não ocultam erros gráficos nem reduzem indevidamente a legibilidade.

### M22 — Som, raios e outros fenômenos através dos portais

**Motivação:** além da luz (M04), uma conexão espacial pode transportar raios de interação, projéteis, lasers e som. A arquitetura atual não generaliza todos esses caminhos.

**Abordagem:** definir consultas de raio com alcance/energia e transformação por portal, limite de travessias e detecção de ciclos. Implementar primeiro lasers e interação, depois áudio espacial virtual com atenuação, oclusão e prevenção de dupla reprodução. Tratar reflexos e iluminação indireta como pesquisa distinta.

**Aceitação:** caminhos visualmente e geometricamente coerentes, efeito desativado quando o par é fechado e custo limitado em ciclos.

### M23 — Distribuição, documentação e procedência dos recursos

**Motivação:** README remoto no commit de referência ainda diz que a validação em clone limpo está pendente, embora os seis testes tenham passado; a correção posterior do clipping teve testes direcionados. A textura do cubo foi gerada por IA, mas ferramenta e termos não estão confirmados. A branch `Final` é a entrega, `main` permanece padrão histórica e `release/portal3d` é a consolidação posterior.

**Abordagem:** corrigir README, vincular este backlog, registrar commits e resultados de teste, documentar requisitos e procedimento de importação/exportação. Confirmar procedência/licenças dos recursos (ou substituir os não verificáveis). Avaliar build executável para Windows, presets e testes em outras máquinas; não prometer suporte multiplataforma sem validar. Manter arquivos temporários e cache fora do Git, preservar licenças originais.

**Aceitação:** documentação coerente com a revisão realmente testada, execução a partir de clone ou pacote distribuído, créditos completos, versão acadêmica preservada.

## Decisões de engenharia a preservar

| Decisão | Justificativa / condição de revisão |
| --- | --- |
| `Final` permanece como versão de entrega acadêmica; `main` permanece padrão histórica. | Não solicitar mudança administrativa, não fazer merge nem reescrever branches históricas. Novas experiências partem da release ou de branches derivadas. |
| Sem alinhamento automático entre pares opostos ou recentralização do jogador. | Preservar liberdade de disparo e coerência da transformação. Deriva/rotação pode ser resultado geométrico esperado; diagnosticar antes de corrigir (M06). |
| Manter o personagem vertical por padrão. | Controle previsível, cápsula e câmera estáveis. Orientação livre apenas como extensão testada (M17). |
| Margem de posicionamento 2 cm; tolerância inferior de travessia 6 cm; offset visual 5 cm. | Valores validados no ambiente atual; investigar por função e geometria, não reduzir indiscriminadamente. |
| Recorte padrão 2 cm, cubo 6 cm. | Correção de face desaparecendo junto à superfície, aprovada nos quatro testes direcionados. Não aplicar a folga do cubo ao cenário inteiro. |
| Identificação de câmeras por máscaras, sem comparação de posição. | Corrigiu artefato lateral e recorte indevido; manter na refatoração. |
| Vulkan no Windows, Forward+; profundidade padrão 3, máximo 4 na arquitetura atual. | Configuração testada; D3D12 apresentou congelamentos antes da mudança. Causa raiz não isolada. Novos perfis dependem de medições. |
| Colisões e preservação de trajetória antes de suavidade visual. | Não remover folgas/exceções sem solução equivalente e teste de regressão. |
| Manter uma representação física autoritativa por objeto. | Cópias visuais não devem duplicar massa, energia ou interação; colisões distribuídas exigem projeto específico. |
| Registrar autoria e licenças sem inferir direitos. | Textura do cubo gerada por IA; ferramenta e termos ainda pendentes. |

## Roteiro recomendado e critérios de parada

1. **Fundação verificável:** M23 (correção documental), M14 e M06; reproduzir M09 e riscos de M08 antes de classificar como defeito. Validar gamepad (M20) quando houver hardware. Resultados mensuráveis e baseline registrado.
2. **Continuidade e física:** M01, M02, M07, M08 e M11 em incrementos separados. Priorizar passagem sem artefatos e sem perda de colisão; parar quando os testes de referência passarem. Não fazer simultaneamente todas as mudanças de câmera, física e recorte.
3. **Arquitetura e desempenho:** M15 em pequenas refatorações protegidas por testes; M12 e M13 guiados por perfilamento. Avaliar ganhos versus risco; não otimizar sem identificar gargalo.
4. **Ampliação funcional:** M03, M16, M10 e M05; M18 depois de definir o contrato das superfícies. M20 e M21 conforme objetivo de demonstração ou jogo.
5. **Pesquisa e expansões:** M04, M22, M17 e M19 em protótipos isolados; só integrar ao núcleo após prova de viabilidade e medição de custo. Não são pré-requisitos da versão consolidada.

## Referências internas para investigação

- `new-game-project/jogador.gd`: `_atirar_portal`, `_ajustar_portal_na_superficie`, `_portal_sem_obstrucao`, `_portais_sobrepostos`, `_trajetoria_valida`, `_finalizar_travessia`, `_restaurar_colisao`, `_limitar_movimento_na_abertura`, `_tentar_pegar_objeto`, `_soltar_objeto`, `_calcular_destino_segurar_atraves_de_portais`, `_atualizar_objeto_segurado`, `_process`.
- `new-game-project/portal.gd`: `_mapear_para_saida`, `_atualizar_perspectiva_portal`, `_physics_process`, `_teletransportar_jogador`, `_teletransportar_rigidbody`, `_compensar_elevacao_piso`, `_ajustar_tamanhos`.
- `new-game-project/CenarioComCorte.gdshader`, `JanelaComCorte.gdshader`, `portal.gdshader`: clipping, composição, cor e identificação de câmeras.
- `README.md`, `new-game-project/CREDITOS_RECURSOS.md`: versão, execução, limitações e recursos externos.

Este registro não constitui autorização para iniciar todos os itens. Cada nova implementação deve ter escopo, teste e condição de conclusão próprios, preservando a versão acadêmica e a release validada.
