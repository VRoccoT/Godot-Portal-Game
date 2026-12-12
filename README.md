# Portal3D — Visualização e interação inicial com objetos

Projeto acadêmico da disciplina PSI3572 — Computação Visual, Escola Politécnica da USP, 2026.

**Branch:** `visualisação-correta` · **Referência técnica:** [65e73cd](https://github.com/VRoccoT/Godot-Portal-Game/tree/65e73cd66983f73d98ebb528bd8dc2f5fe34a004).

**Frente / autoria registrada no Git:** Vinicius Rocco Testa (`VRoccoT`).

**Estado:** Frente gráfica e de objetos anterior à recursão multinível.

Integrantes: Alexandre Kei Murata, Cauê Junji Tamagusku, Enzo Gevartosky e Vinicius Rocco Testa.

## Objetivo

Aprimorar a visualização através do par de portais, introduzir recorte do cenário e permitir interação com um corpo rígido transportável.

## Implementação

- `portal.gd`: câmera virtual, identificação A/B, atualização de parâmetros de corte, lógica de passagem do jogador e do cubo.
- `portal.gdshader`: amostragem de textura em `SCREEN_UV`, bordas coloridas, conversão de cor e aparência do portal fechado.
- `CenarioComCorte.gdshader`: descarte dos fragmentos atrás do plano de saída. A câmera é identificada pela proximidade da sua posição (`distance < 0.05`).
- `bloco.tscn`: corpo rígido transportável; `jogador.gd` inclui captura/soltura, cálculo do alvo de retenção através do portal e transformação do bloco quando o alvo muda de lado.

O controle do jogador utiliza limite de velocidade de 25 m/s nesta etapa. As funções de pegar/soltar e calcular o alvo já estão presentes, não tendo sido criadas apenas pela etapa de integração.

## Limitações e destino das contribuições

O recorte por comparação de posição pode confundir câmeras próximas. A recursão multinível ainda não está implementada. A lógica de travessia do jogador usa exceções e áreas, antes da adoção do controlador geométrico da frente de colisões. Não há aquisição inicial remota de um objeto através do portal; o transporte do objeto já segurado é uma funcionalidade distinta.

O método visual, shader de composição, bordas e conceito de manipulação foram aproveitados. [`portal-recursivo`](https://github.com/VRoccoT/Godot-Portal-Game/tree/5d45467db49ec95deb7445d81f46662047c09057) amplia a renderização. A integração adapta a física e o controle do cubo; a release substitui a identificação espacial de câmeras por bits de visibilidade e utiliza material de clipping no cubo. Os ZIPs de backup não são necessários à execução.

## Histórico

- [4fe11f1](https://github.com/VRoccoT/Godot-Portal-Game/commit/4fe11f1): correção da imagem.
- [d01ac6f](https://github.com/VRoccoT/Godot-Portal-Game/commit/d01ac6f) e [65e73cd](https://github.com/VRoccoT/Godot-Portal-Game/commit/65e73cd): visualização, objeto passante e preservação de momento.

## Como executar e verificar

1. Obtenha o código do commit de referência, por exemplo em um clone independente:

   ```powershell
   git clone https://github.com/VRoccoT/Godot-Portal-Game.git
   cd Godot-Portal-Game
   git switch --detach 65e73cd66983f73d98ebb528bd8dc2f5fe34a004
   ```

2. Importe `new-game-project/project.godot` no Godot 4.7 (edição padrão). O projeto utiliza Forward+ e Jolt Physics.
3. Aguarde a importação e execute com F5. A cena principal registrada é `sala.tscn`.

Esta versão registra explicitamente o driver D3D12 no Windows. A estabilidade depende do ambiente; a recomendação posterior de Vulkan refere-se à integração/release, não a uma alteração já realizada nesta branch.

Controles: WASD para movimentação, mouse para olhar, Espaço para salto, botões esquerdo/direito do mouse para os portais e R para limpar os portais. E para pegar/soltar o cubo, quando presente na cena. Esc libera a captura do mouse nas versões intermediárias; consulte `_unhandled_input` para o comportamento exato. As instruções são derivadas do código/configuração, não de uma nova execução desta versão.

## Relação com o projeto consolidado

- Versão acadêmica: [`Final`](https://github.com/VRoccoT/Godot-Portal-Game/tree/cb692e39443c34036b5e4616d9e6e832812c3276) (apresentada em 11/12/2026, segundo o registro do grupo).
- Integração técnica: [`integration/portal3d`](https://github.com/VRoccoT/Godot-Portal-Game/tree/8f0109e1b9d8a5a31ea54cfe6d17e9abb9431b70).
- Versão aprimorada: [`release/portal3d`](https://github.com/VRoccoT/Godot-Portal-Game/tree/8bc372cd4adcf154e56d5f47de9d77c4fdc849eb), com [README](https://github.com/VRoccoT/Godot-Portal-Game/blob/8bc372cd4adcf154e56d5f47de9d77c4fdc849eb/README.md), [registro técnico](https://github.com/VRoccoT/Godot-Portal-Game/blob/8bc372cd4adcf154e56d5f47de9d77c4fdc849eb/REGISTRO_TECNICO.md) e [roadmap](https://github.com/VRoccoT/Godot-Portal-Game/blob/8bc372cd4adcf154e56d5f47de9d77c4fdc849eb/MELHORIAS_FUTURAS.md).

Este README descreve o commit de referência e a evolução posterior, não atribui à branch funcionalidades que só surgiram em outras versões. A análise é estática e histórica; não foram realizados novos testes no Godot. Autoria de commits não equivale a autoria exclusiva de cada linha nem mede participação individual.
