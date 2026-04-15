Quero que você atue como um desenvolvedor Flutter sênior e especialista em modelagem geométrica 2D, UX de edição técnica e arquitetura limpa.

Sua missão é criar um novo módulo/agente dentro do aplicativo já existente para permitir que o usuário desenhe a planta baixa manualmente, diretamente no app, usando linhas retas e medidas reais.

IMPORTANTE:
- Esse novo agente não deve substituir os fluxos já existentes.
- Ele deve complementar o aplicativo com uma nova opção de criação de planta.
- O foco é precisão, simplicidade de uso e edição fluida.
- A funcionalidade deve ser profissional, com base em um editor vetorial 2D orientado a planta baixa.

==================================================
1. OBJETIVO DO NOVO MÓDULO
==================================================

Adicionar ao aplicativo uma nova opção de criação de planta chamada:

- "Criar planta manualmente"

Nesse modo, o usuário poderá construir a planta do zero dentro do próprio aplicativo, desenhando paredes através de linhas retas e informando as medidas reais de cada segmento.

A experiência deve ser semelhante a um editor técnico simples de planta 2D, com foco em praticidade e precisão.

==================================================
2. FLUXO DE USO ESPERADO
==================================================

O fluxo deve funcionar assim:

1. O usuário escolhe a opção "Criar planta manualmente"
2. O sistema abre um canvas/editor 2D vazio
3. O usuário toca para iniciar um ponto
4. O usuário cria uma linha reta até um segundo ponto
5. Ao criar a linha, o sistema permite:
   - inserir a medida da parede em metros
   - ajustar a direção da linha
   - reposicionar o ponto final
6. A partir do ponto final, o usuário pode continuar desenhando os próximos segmentos
7. O sistema deve formar uma planta conectando vértices e paredes
8. O usuário pode editar depois:
   - medidas
   - posição dos pontos
   - segmentos
   - fechamento do contorno
9. Ao final, a planta gerada deve ser salva na mesma estrutura de dados central já existente no app

==================================================
3. REQUISITOS FUNCIONAIS
==================================================

O editor manual deve permitir:

- criar linhas retas representando paredes
- informar a medida real de cada segmento
- exibir a medida sobre a própria linha
- editar a medida depois de criada
- mover vértices
- excluir segmentos
- adicionar novos segmentos a partir de vértices existentes
- criar polígonos fechados ou plantas abertas em edição
- ajustar paredes conectadas automaticamente quando um vértice for movido
- trabalhar com zoom e pan
- usar grade opcional no fundo
- salvar e reabrir a planta para continuar editando

Cada segmento deve possuir:
- ponto inicial
- ponto final
- comprimento real em metros
- ângulo/direção
- tipo: parede comum, divisória ou expansão futura
- espessura visual opcional

==================================================
4. COMPORTAMENTO GEOMÉTRICO
==================================================

O sistema deve ser geometricamente consistente.

Regras importantes:
- paredes devem ser linhas retas
- dois segmentos conectados devem compartilhar o mesmo vértice
- ao alterar a medida de uma parede, a geometria deve ser recalculada
- ao arrastar um vértice, segmentos conectados devem acompanhar
- a representação visual deve respeitar a escala interna do projeto

Implementar suporte a:
- snap em ângulos comuns: 0°, 45°, 90°, 135°, 180°
- snap em 90° como padrão prioritário
- snap em vértices existentes
- snap em grade
- fechamento automático quando o usuário aproximar o último ponto do primeiro
- indicação visual de alinhamento horizontal e vertical

==================================================
5. MEDIDAS E ESCALA
==================================================

A funcionalidade de medidas é obrigatória.

Cada linha criada deve permitir:
- definir comprimento em metros
- editar o valor depois
- exibir etiqueta visual com a medida
- manter consistência entre valor numérico e representação geométrica

Quando o usuário desenhar uma linha:
- ele pode arrastar livremente
- depois informar a medida exata
- o sistema ajusta o comprimento da linha mantendo a direção
- alternativamente, o usuário pode primeiro escolher a direção e depois digitar a medida

Também permitir:
- escolha da unidade principal em metros
- suporte futuro para centímetros
- validação para impedir medidas inválidas ou zero

==================================================
6. FERRAMENTAS DO EDITOR
==================================================

O editor deve ter, no mínimo, estas ferramentas:

- selecionar
- desenhar parede
- mover vértice
- editar medida
- excluir segmento
- desfazer
- refazer
- centralizar planta
- alternar grade
- alternar snap
- fechar contorno

Extras desejáveis:
- duplicar segmento
- dividir segmento
- inserir vértice em uma parede existente
- travar movimento no eixo X ou Y
- mostrar comprimento total do perímetro

==================================================
7. INTERFACE E UX
==================================================

A experiência deve ser intuitiva, mesmo sendo técnica.

A tela deve conter:
- área principal de desenho em canvas
- barra superior com ações do projeto
- barra lateral ou inferior com ferramentas de edição
- painel contextual quando uma parede ou vértice for selecionado
- indicação clara da ferramenta ativa

Ao selecionar uma parede, o painel contextual deve permitir:
- editar medida
- editar tipo
- excluir
- visualizar ângulo
- visualizar coordenadas dos pontos

Ao selecionar um vértice, permitir:
- mover
- excluir conexões quando aplicável
- visualizar coordenadas

UX desejada:
- interação fluida
- feedback visual forte
- linhas destacadas quando selecionadas
- vértices visíveis
- etiquetas de medidas legíveis
- suporte a gestos de zoom e pan

==================================================
8. INTEGRAÇÃO COM A ESTRUTURA DO APP EXISTENTE
==================================================

Esse novo módulo deve reutilizar a estrutura de dados central já existente no aplicativo.

A planta criada manualmente deve ser convertida para a mesma estrutura usada pelos outros modos do sistema, incluindo:
- FloorPlan
- Vertex
- WallSegment
- escala/unidade
- metadados do projeto

O módulo deve se integrar ao restante do app sem duplicar modelos desnecessariamente.

Se necessário, criar:
- entidades de edição temporária
- mappers entre estado de edição e modelo persistido

==================================================
9. ARQUITETURA TÉCNICA
==================================================

Use arquitetura limpa e modular.

Separar:
- UI do editor
- estado do editor
- regras geométricas
- manipulação de medidas
- persistência

Sugestão:
- presentation/editor
- domain/floorplan
- domain/geometry
- data/repositories
- core/math
- core/canvas

Criar abstrações claras para:
- cálculo geométrico
- snaps
- transformação tela <-> coordenada do mundo
- edição de segmentos
- renderização de medidas

==================================================
10. RENDERIZAÇÃO
==================================================

Implementar o editor com abordagem adequada para desenho vetorial 2D em Flutter.

A renderização deve suportar:
- paredes
- vértices
- grade
- seleção
- destaque
- etiquetas de medidas
- previews temporários durante o desenho

Avaliar uso de:
- CustomPainter
- camada de interação separada
- controlador de viewport para zoom/pan

Quero boa performance e organização do código.

==================================================
11. REGRAS DE NEGÓCIO IMPORTANTES
==================================================

- uma parede não pode ter comprimento zero
- segmentos conectados devem permanecer consistentes
- medidas devem ser persistidas
- a planta pode ser editada posteriormente sem perder integridade
- o sistema deve tolerar planta incompleta durante edição
- para concluir o projeto, validar se há estrutura minimamente consistente

==================================================
12. PERSISTÊNCIA
==================================================

A planta criada manualmente deve poder:
- ser salva como projeto
- ser reaberta para edição
- manter medidas e vértices
- ser usada depois nos módulos de survey Wi-Fi e heatmap

Se houver autosave no app, integrar esse editor ao autosave também.

==================================================
13. ENTREGÁVEIS
==================================================

Quero que você entregue:

1. arquitetura proposta para esse novo módulo
2. telas e fluxo de navegação
3. modelos/entidades necessários
4. motor geométrico básico do editor
5. lógica de criação e edição de segmentos
6. suporte a medidas por parede
7. renderização no canvas
8. integração com o modelo central de FloorPlan
9. persistência
10. explicação técnica das decisões adotadas

==================================================
14. DIRETRIZES IMPORTANTES
==================================================

- Não criar uma solução simplista demais
- Não fazer apenas um mock visual
- Implementar base real de editor técnico
- Priorizar precisão e boa UX
- Manter o código extensível para futuras portas, janelas e objetos internos
- Fazer com que a planta manual gerada fique pronta para uso nos módulos de análise Wi-Fi já existentes

==================================================
15. ORDEM DE IMPLEMENTAÇÃO
==================================================

Implemente nesta ordem:

1. analisar a arquitetura atual do app
2. identificar os modelos centrais já existentes
3. definir como o editor manual se encaixa no fluxo atual
4. criar entidades e estado de edição
5. implementar canvas com zoom/pan
6. implementar criação de linhas retas
7. implementar medidas por segmento
8. implementar snaps
9. implementar seleção e edição
10. implementar persistência e integração com FloorPlan
11. documentar limitações e próximos passos

Antes de gerar o código, descreva resumidamente a arquitetura e a estratégia de implementação.