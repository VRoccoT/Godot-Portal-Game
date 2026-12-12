# Portal3D - Versão de apresentação acadêmica

Projeto acadêmico da disciplina PSI3572 - Computação Visual, Escola Politécnica da USP, 2026.

**Branch:** `Final` - **Referência técnica:** [cb692e3](https://github.com/VRoccoT/Godot-Portal-Game/tree/cb692e39443c34036b5e4616d9e6e832812c3276).

**Desenvolvimento:** Equipe Portal3D, com consolidação por Vinicius Rocco Testa (`VRoccoT`).

**Estado:** Versão apresentada em 11/12/2026 e utilizada como referência para a entrega acadêmica.

Integrantes: Alexandre Kei Murata, Cauê Junji Tamagusku, Enzo Gevartosky e Vinicius Rocco Testa.

## Objetivo e resultado

Apresentar um protótipo interativo de Computação Visual com dois portais, renderização da região de destino, recursão, travessia do jogador e transporte de um cubo em uma arena texturizada. Esta é a versão acadêmica, não a release posterior.

## Implementação

- `portal.gd`, `portal.gdshader`: câmeras virtuais, transformação espacial, recursão multinível com escalas 1,0 / 0,75 / 0,5 / 0,4 e composição de imagem.
- `CenarioComCorte.gdshader`: clipping de fragmentos, identificação de câmeras por proximidade e projeção triplanar de texturas.
- `jogador.gd`: controle com aceleração e controle aéreo, validação da cápsula e da trajetória, exceções temporárias, disparo antecipado nos portais voltados para cima (`Z_DISPARO_CHAO = 0.65`), ajuste automático de posicionamento e manipulação de objetos.
- `sala_grande.tscn`: arena com colisores independentes, plataformas, obstáculos, céu e iluminação. A janela CSG circular da integração não está presente na mesma forma.
- `bloco.tscn`: cubo com textura `cubomagico.jpeg`, material convencional.
- `MenuControles.gd` / `.tscn` e `project.godot`: menu, pausa e controles por teclado, mouse e gamepad.
- `Personagem/`, `Ceu/`, `Textures/`: recursos gráficos e licenças. Consulte `new-game-project/CREDITOS_RECURSOS.md`.

## Contribuições integradas

Integramos a base visual e de objetos desenvolvida por Vinicius, a recursão de Alexandre, o cenário e as texturas de Enzo e a física e integração de Cauê. A `Final` reúne essas contribuições, incorporadas sem merges formais de todas as branches originais.

## Demonstração sugerida

Inicie pelo menu e teste dois portais em paredes diferentes. Observe a perspectiva em movimento, atravesse os portais em diferentes orientações e transporte o cubo. Posicione o par para observar a recursão.

## Validação e limitações

Apresentamos esta versão em 11/12/2026. Os seis testes em clone limpo e os quatro testes direcionados de clipping foram realizados posteriormente na release. Recursão finita, recorte aproximado, travessia discreta, posição de saída com folga e ausência de transporte de luz são limites do modelo. A configuração Windows registra D3D12. O código usa `ui_accept` para o salto. A separação entre salto e confirmação de menu foi feita depois na release. Validamos os controles por gamepad e os demonstramos ao vivo durante a apresentação acadêmica.

## Versão posterior

A release parte de `integration/portal3d` e incorpora seletivamente menu, gamepad, textura e ideias de encaixe desta versão. A `Final` foi preservada como referência acadêmica. As melhorias posteriores não são resultados da versão apresentada.

## Histórico

- [ed149c9](https://github.com/VRoccoT/Godot-Portal-Game/commit/ed149c9): etapa `Juncao`.
- [cb692e3](https://github.com/VRoccoT/Godot-Portal-Game/commit/cb692e3): versão acadêmica apresentada.

## Como executar e verificar

1. Obtenha o código do commit de referência, por exemplo em um clone independente:

   ```powershell
   git clone https://github.com/VRoccoT/Godot-Portal-Game.git
   cd Godot-Portal-Game
   git switch --detach cb692e39443c34036b5e4616d9e6e832812c3276
   ```

2. Importe `new-game-project/project.godot` no Godot 4.7 (edição padrão). O projeto utiliza Forward+ e Jolt Physics.
3. Aguarde a importação e execute com F5. A cena principal registrada é `sala_grande.tscn`.

Esta versão registra explicitamente o driver D3D12 no Windows. A estabilidade depende do ambiente. A recomendação de Vulkan refere-se às versões de integração e release.

Controles: WASD para movimentação, mouse para olhar, Espaço para salto, botões esquerdo e direito do mouse para os portais e R para limpar os portais. Use E para pegar ou soltar o cubo, quando presente na cena. Use Enter para confirmar o menu e Esc para pausar ou retomar o jogo. O mapeamento de gamepad está configurado.

## Relação com o projeto consolidado

- Versão acadêmica: [`Final`](https://github.com/VRoccoT/Godot-Portal-Game/tree/cb692e39443c34036b5e4616d9e6e832812c3276) (apresentada em 11/12/2026).
- Integração técnica: [`integration/portal3d`](https://github.com/VRoccoT/Godot-Portal-Game/tree/8f0109e1b9d8a5a31ea54cfe6d17e9abb9431b70).
- Versão aprimorada: [`release/portal3d`](https://github.com/VRoccoT/Godot-Portal-Game/tree/release/portal3d), com [README](https://github.com/VRoccoT/Godot-Portal-Game/blob/release/portal3d/README.md), [registro técnico](https://github.com/VRoccoT/Godot-Portal-Game/blob/release/portal3d/REGISTRO_TECNICO.md) e [roadmap](https://github.com/VRoccoT/Godot-Portal-Game/blob/release/portal3d/MELHORIAS_FUTURAS.md).
