# Portal3D — Ambiente e recursos gráficos

Projeto acadêmico da disciplina PSI3572 — Computação Visual, Escola Politécnica da USP, 2026.

**Branch:** `cenas` · **Referência técnica:** [0a8c4e8](https://github.com/VRoccoT/Godot-Portal-Game/tree/0a8c4e8bed4070d2b42beb3626abb0a3f340c1ee).

**Frente / autoria registrada no Git:** Enzo Gevartosky (`EnzoGevartosky`).

**Estado:** Frente de cenário baseada na feature/teleportation.

Integrantes: Alexandre Kei Murata, Cauê Junji Tamagusku, Enzo Gevartosky e Vinicius Rocco Testa.

## Objetivo

Criar uma arena mais adequada à demonstração das transformações espaciais, com superfícies de diferentes orientações, obstáculos, plataformas e recursos visuais.

## Implementação

- `sala_grande.tscn`: arena texturizada, pisos, paredes, plataformas, arco, cobertura e janela com abertura circular CSG.
- `sala_grande.gd`: ferramenta de geração de geometria CSG no editor (`@tool`, `build_room`, `generate_arena` e `_add_box`). O gerador e a cena salva não são equivalentes; não regenere a cena sobre a versão existente sem backup.
- `Textures/`: 21 imagens PNG e arquivos de importação; a cena usa um subconjunto para os materiais.
- `spacesuit.tscn`: cena de personagem incluída nesta etapa; a implementação posterior utiliza outro recurso organizado em `Personagem/`.

A branch herda a física de `feature/teleportation`; não possui a versão posterior de colisões e recursão.

## Limitações e destino das contribuições

A geometria CSG com colisão compartilhada não atende diretamente ao modelo posterior de exceções por superfície. No merge [6a57566](https://github.com/VRoccoT/Godot-Portal-Game/commit/6a57566), a organização espacial foi aproveitada, mas as superfícies foram reconstruídas em corpos estáticos independentes e materiais com clipping. A arena foi ampliada e recebeu céu, personagem e outras adaptações. A janela CSG com abertura circular foi restaurada na integração posterior.

As 21 texturas PNG desta branch estão preservadas byte a byte na `Final` e na release, conforme comparação dos hashes Git. Isso não significa que todas sejam referenciadas pela cena principal. O gerador foi mantido como arquivo, mas não é anexado à cena principal consolidada. A origem/licença dos recursos empregados nas versões posteriores é registrada nos respectivos créditos.

## Histórico

- [0a8c4e8](https://github.com/VRoccoT/Godot-Portal-Game/commit/0a8c4e8): adição da cena e recursos sobre [58d231b](https://github.com/VRoccoT/Godot-Portal-Game/commit/58d231b).

## Como executar e verificar

1. Obtenha o código do commit de referência, por exemplo em um clone independente:

   ```powershell
   git clone https://github.com/VRoccoT/Godot-Portal-Game.git
   cd Godot-Portal-Game
   git switch --detach 0a8c4e8bed4070d2b42beb3626abb0a3f340c1ee
   ```

2. Importe `new-game-project/project.godot` no Godot 4.7 (edição padrão). O projeto utiliza Forward+ e Jolt Physics.
3. Aguarde a importação e execute com F5. A cena principal registrada é `sala.tscn`. Para testar a contribuição principal, abra `sala_grande.tscn` explicitamente e execute a cena atual com F6; F5 ainda aponta para `sala.tscn`.

Esta versão registra explicitamente o driver D3D12 no Windows. A estabilidade depende do ambiente; a recomendação posterior de Vulkan refere-se à integração/release, não a uma alteração já realizada nesta branch.

Controles: WASD para movimentação, mouse para olhar, Espaço para salto, botões esquerdo/direito do mouse para os portais e R para limpar os portais. Esc libera a captura do mouse nas versões intermediárias; consulte `_unhandled_input` para o comportamento exato. As instruções são derivadas do código/configuração, não de uma nova execução desta versão.

## Relação com o projeto consolidado

- Versão acadêmica: [`Final`](https://github.com/VRoccoT/Godot-Portal-Game/tree/cb692e39443c34036b5e4616d9e6e832812c3276) (apresentada em 11/12/2026, segundo o registro do grupo).
- Integração técnica: [`integration/portal3d`](https://github.com/VRoccoT/Godot-Portal-Game/tree/8f0109e1b9d8a5a31ea54cfe6d17e9abb9431b70).
- Versão aprimorada: [`release/portal3d`](https://github.com/VRoccoT/Godot-Portal-Game/tree/8bc372cd4adcf154e56d5f47de9d77c4fdc849eb), com [README](https://github.com/VRoccoT/Godot-Portal-Game/blob/8bc372cd4adcf154e56d5f47de9d77c4fdc849eb/README.md), [registro técnico](https://github.com/VRoccoT/Godot-Portal-Game/blob/8bc372cd4adcf154e56d5f47de9d77c4fdc849eb/REGISTRO_TECNICO.md) e [roadmap](https://github.com/VRoccoT/Godot-Portal-Game/blob/8bc372cd4adcf154e56d5f47de9d77c4fdc849eb/MELHORIAS_FUTURAS.md).

Este README descreve o commit de referência e a evolução posterior, não atribui à branch funcionalidades que só surgiram em outras versões. A análise é estática e histórica; não foram realizados novos testes no Godot. Autoria de commits não equivale a autoria exclusiva de cada linha nem mede participação individual.
