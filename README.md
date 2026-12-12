# Portal3D — Renderização de Portais e Transformações Espaciais em Tempo Real

Projeto acadêmico da disciplina PSI3572 — Computação Visual, Escola Politécnica da Universidade de São Paulo (2026).

**Integrantes:** Alexandre Kei Murata, Cauê Junji Tamagusku, Enzo Gevartosky e Vinicius Rocco Testa.

> Este README descreve a versão aprimorada da branch `release/portal3d`. A branch `Final` permanece como versão de entrega acadêmica; a `main` permanece como base histórica e branch padrão do repositório.

## Sobre o projeto

Protótipo interativo em primeira pessoa inspirado no jogo Portal. Dois portais conectam regiões de um cenário tridimensional, permitindo a visualização em tempo real da região de destino, a travessia do jogador e o transporte de objetos. O posicionamento dos portais é realizado por raycasting, com ajuste automático na superfície e verificações de encaixe, obstrução e sobreposição.

## Como executar

1. Instale o Godot Engine 4.7 (edição padrão). O ambiente de desenvolvimento utilizado foi Windows.
2. Clone o repositório e selecione a branch ou o commit da versão que deseja executar.
3. No gerenciador de projetos do Godot, importe `new-game-project/project.godot`.
4. Aguarde a importação dos recursos e execute a cena principal com F5.
5. Na tela inicial, selecione Jogar.

O projeto utiliza GDScript, o renderizador Forward+ e Jolt Physics. Na versão consolidada, recomenda-se manter o driver Vulkan padrão no Windows; não é necessário instalar bibliotecas Python para executar o jogo.

## Controles

| Ação | Teclado e mouse | Gamepad |
| --- | --- | --- |
| Mover | W, A, S, D | Analógico esquerdo |
| Olhar | Mouse | Analógico direito |
| Pular | Espaço | A / Cruz |
| Portal azul | Botão esquerdo | LB / L1 |
| Portal laranja | Botão direito | RB / R1 |
| Pegar ou soltar cubo | E | X / Quadrado |
| Limpar portais | R | Y / Triângulo |
| Pausar ou retomar | Esc | Start / Options |
| Confirmar menu | Enter | A / Cruz |

O mapeamento de gamepad foi integrado, mas ainda não foi validado fisicamente na versão consolidada.

## Implementação

- `portal.gd`: câmeras virtuais, renderização recursiva com SubViewports, máscaras de visibilidade, otimizações e transformações físicas.
- `portal.gdshader`: composição da imagem renderizada e bordas dos portais.
- `CenarioComCorte.gdshader` e `JanelaComCorte.gdshader`: recorte de fragmentos em relação ao plano de saída.
- `jogador.gd`: movimentação, posicionamento dos portais, verificação da trajetória e da cápsula de colisão, manipulação de corpos rígidos.
- `sala_grande.tscn`: ambiente de demonstração, obstáculos, plataformas e janela com abertura circular.
- `MenuControles.gd` e `MenuControles.tscn`: menu inicial e de pausa.
- `bloco.tscn`: objeto transportável com física e textura.

A transformação entre os referenciais dos portais é `T_AB = M_B * R_y(180°) * inverse(M_A)`. Ela é utilizada na renderização e na travessia; a velocidade é transformada pela parte rotacional. A travessia utiliza exceções temporárias de colisão, e a orientação do jogador é mantida vertical.

A renderização recursiva possui profundidade configurável de 1 a 4 níveis por portal; a configuração padrão consolidada utiliza 3 níveis e resolução decrescente. O recorte geométrico combina o plano near dinâmico com descarte de fragmentos, distinguindo as cadeias de câmeras por máscaras de visibilidade.

## Demonstração sugerida

1. Posicione os dois portais em paredes diferentes e observe a perspectiva durante a movimentação.
2. Atravesse os portais e observe a mudança de posição e orientação.
3. Posicione um portal no chão e outro na parede para demonstrar a transformação da velocidade.
4. Pegue o cubo e transporte-o através do portal.
5. Posicione os portais de forma que um seja visível através do outro para demonstrar a recursão.
6. Dispare através da abertura da janela para conectar as regiões do cenário.

## Validação e limitações

A versão consolidada reúne as contribuições das branches `integration/portal3d` e `Final`. Foram realizados testes funcionais de movimentação, menu, posicionamento, travessia, transporte do cubo, recursão e clipping, incluindo a correção de artefatos ao lado de portais adjacentes. Os seis testes gerais em clone limpo foram aprovados antes da correção final do clipping do cubo; após essa correção, quatro testes direcionados também foram aprovados. Não foi repetida a bateria completa em clone limpo após a última alteração.

O desempenho depende do hardware, da resolução e da profundidade de recursão. O posicionamento é restrito às superfícies compatíveis com a abertura e as verificações geométricas; a janela não aceita portais. A travessia inclui correções de posição e energia e não representa uma simulação física perfeitamente conservativa. Diferenças de altura entre portais podem produzir pequenos deslocamentos verticais. Portais com centros ou orientações diferentes podem produzir deslocamentos ou rotações acumulados em travessias repetidas. Não há alinhamento automático entre portais opostos nem centralização artificial do jogador; ciclos infinitos estáveis dependem da configuração geométrica e da trajetória. A manipulação de objetos em espaços estreitos pode exigir que o objeto seja solto.

## Trabalhos futuros

Consulte [MELHORIAS_FUTURAS.md](MELHORIAS_FUTURAS.md) para o registro de limitações, decisões de engenharia, propostas, prioridades e critérios de validação. As propostas não integram a versão atual nem constituem requisitos da entrega acadêmica.

## Créditos

Consulte [`new-game-project/CREDITOS_RECURSOS.md`](new-game-project/CREDITOS_RECURSOS.md) e os arquivos de licença dos recursos externos. A textura do cubo (`Textures/cubomagico.jpeg`) foi gerada por inteligência artificial, conforme informado pelo grupo. A ferramenta de geração e seus termos de uso não foram confirmados.

## Histórico

A apresentação acadêmica utilizou a branch `Final`, commit `cb692e39443c34036b5e4616d9e6e832812c3276`. A versão consolidada posterior parte de `integration/portal3d`, commit `8f0109e1b9d8a5a31ea54cfe6d17e9abb9431b70`, e incorpora seletivamente as contribuições da versão apresentada.

## Registro tecnico

Consulte [REGISTRO_TECNICO.md](REGISTRO_TECNICO.md) para o historico de desenvolvimento, problemas, solucoes, resultados, limitacoes e decisoes de engenharia.
