# Portal3D — Base inicial e navegação em primeira pessoa

Projeto acadêmico da disciplina PSI3572 — Computação Visual, Escola Politécnica da USP, 2026.

**Branch:** `main` · **Referência técnica:** [0a9acf4](https://github.com/VRoccoT/Godot-Portal-Game/tree/0a9acf4798c6f8adddca5c5619623b8ef7db2168).

**Frente / autoria registrada no Git:** Vinicius Rocco Testa (`VRoccoT`).

**Estado:** Base histórica e branch padrão; não é a entrega final.

Integrantes: Alexandre Kei Murata, Cauê Junji Tamagusku, Enzo Gevartosky e Vinicius Rocco Testa.

## Objetivo

Estabelecer a estrutura mínima de um protótipo inspirado em Portal: jogador em primeira pessoa, dois portais relocáveis, visualização da região conectada e teletransporte. Esta é a base compartilhada pelas frentes posteriores.

## Implementação

- `jogador.gd` / `jogador.tscn`: movimentação, câmera, raycast para disparar os portais e remoção do par.
- `portal.gd` / `portal.tscn`: par de portais, câmera virtual em SubViewport, transformação entre referenciais, detecção de travessia e bloqueio temporário de reentrada.
- `portal.gdshader`: composição visual da superfície do portal.
- `sala.tscn`: ambiente inicial de demonstração.

A câmera virtual é mapeada por `M_B * R_y(pi) * inverse(M_A)` e recebe FOV e distância far da câmera do jogador. O plano near é ajustado pela distância perpendicular ao portal de saída. O jogador recebe transformação de posição e velocidade, com ajuste de orientação vertical e deslocamento de saída de 0,5 m.

## Limitações e evolução

O teletransporte inicial é baseado em área de detecção e cooldown. O posicionamento usa o impacto do raio e a normal, sem a validação de encaixe/obstrução desenvolvida mais tarde. O controle WASD pode sobrescrever a velocidade horizontal adquirida. Não há nesta branch o cubo transportável, recursão multinível, arena ampliada ou menu final.

A base gráfica e de interação evoluiu em [`visualisação-correta`](https://github.com/VRoccoT/Godot-Portal-Game/tree/65e73cd66983f73d98ebb528bd8dc2f5fe34a004); a física foi desenvolvida em [`feature/teleportation`](https://github.com/VRoccoT/Godot-Portal-Game/tree/58d231b832fb070808fc9f149058901bdf6dbef1) e [`feature/portal-collision`](https://github.com/VRoccoT/Godot-Portal-Game/tree/9796e0fa1a92eb709f13e5539e0162b884c9d310). Para conhecer o resultado mais completo, consulte a release, não a `main`.

## Histórico

- [0a9acf4](https://github.com/VRoccoT/Godot-Portal-Game/commit/0a9acf4): portalgun e movimentação WASD; ponto de partida das frentes.

## Como executar e verificar

1. Obtenha o código do commit de referência, por exemplo em um clone independente:

   ```powershell
   git clone https://github.com/VRoccoT/Godot-Portal-Game.git
   cd Godot-Portal-Game
   git switch --detach 0a9acf4798c6f8adddca5c5619623b8ef7db2168
   ```

2. Importe `new-game-project/project.godot` no Godot 4.7 (edição padrão). O projeto utiliza Forward+ e Jolt Physics.
3. Aguarde a importação e execute com F5. A cena principal registrada é `sala.tscn`.

Esta versão registra explicitamente o driver D3D12 no Windows. A estabilidade depende do ambiente; a recomendação posterior de Vulkan refere-se à integração/release, não a uma alteração já realizada nesta branch.

Controles: WASD para movimentação, mouse para olhar, Espaço para salto, botões esquerdo/direito do mouse para os portais e R para limpar os portais. Esc libera a captura do mouse nas versões intermediárias; consulte `_unhandled_input` para o comportamento exato. As instruções são derivadas do código/configuração, não de uma nova execução desta versão.

## Relação com o projeto consolidado

- Versão acadêmica: [`Final`](https://github.com/VRoccoT/Godot-Portal-Game/tree/cb692e39443c34036b5e4616d9e6e832812c3276) (apresentada em 11/12/2026, segundo o registro do grupo).
- Integração técnica: [`integration/portal3d`](https://github.com/VRoccoT/Godot-Portal-Game/tree/8f0109e1b9d8a5a31ea54cfe6d17e9abb9431b70).
- Versão aprimorada: [`release/portal3d`](https://github.com/VRoccoT/Godot-Portal-Game/tree/8bc372cd4adcf154e56d5f47de9d77c4fdc849eb), com [README](https://github.com/VRoccoT/Godot-Portal-Game/blob/8bc372cd4adcf154e56d5f47de9d77c4fdc849eb/README.md), [registro técnico](https://github.com/VRoccoT/Godot-Portal-Game/blob/8bc372cd4adcf154e56d5f47de9d77c4fdc849eb/REGISTRO_TECNICO.md) e [roadmap](https://github.com/VRoccoT/Godot-Portal-Game/blob/8bc372cd4adcf154e56d5f47de9d77c4fdc849eb/MELHORIAS_FUTURAS.md).

Este README descreve o commit de referência e a evolução posterior, não atribui à branch funcionalidades que só surgiram em outras versões. A análise é estática e histórica; não foram realizados novos testes no Godot. Autoria de commits não equivale a autoria exclusiva de cada linha nem mede participação individual.
