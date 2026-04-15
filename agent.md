Quero que você atue como um arquiteto de software sênior e desenvolvedor Flutter especialista em aplicações mobile com integração nativa, AR, processamento geométrico e visualização de dados espaciais.

Sua missão é projetar e implementar um aplicativo mobile profissional em Flutter para Android e iOS, focado em análise de redes Wi-Fi em ambientes internos, inspirado em apps como WiFi Analyzer e WiFi Surveyor, porém com recursos mais avançados de criação de planta baixa, calibração espacial precisa e geração de heatmap de cobertura.

IMPORTANTE:
- Não entregue apenas uma ideia ou protótipo visual.
- Quero uma solução com arquitetura profissional, escalável e pronta para evolução.
- Gere o projeto com estrutura de pastas organizada, separação por camadas, modelos, serviços, casos de uso, adapters nativos e componentes de UI.
- Sempre que uma funcionalidade depender de recursos nativos do Android/iOS, crie a abstração em Flutter e também descreva claramente a implementação nativa necessária via platform channels ou plugins federados.
- Ao final, forneça também instruções de execução, dependências, limitações por plataforma e próximos passos.

==================================================
1. OBJETIVO DO PRODUTO
==================================================

Criar uma ferramenta profissional, porém acessível, para mapear com precisão a cobertura Wi-Fi de um ambiente interno, permitindo ao usuário:

- criar ou reconstruir uma planta baixa do local;
- percorrer o ambiente coletando medições de sinal;
- visualizar essas medições em tempo real sobre a planta;
- gerar um heatmap claro e útil da cobertura Wi-Fi;
- identificar áreas de sombra, regiões com boa cobertura e possíveis zonas de interferência;
- salvar projetos para uso posterior;
- exportar resultados finais em imagem e PDF.

O app deve ser útil tanto para usuários técnicos quanto para usuários comuns que desejam otimizar a posição de roteadores e entender a qualidade do sinal no ambiente.

==================================================
2. ESCOPO FUNCIONAL GERAL
==================================================

O aplicativo deve possuir 4 grandes módulos:

1) Módulo de planta baixa / floor plan
2) Módulo de escaneamento automático por AR
3) Módulo de coleta e análise Wi-Fi
4) Módulo de visualização, persistência e exportação

Todos os fluxos devem convergir para uma estrutura de dados única de planta, reutilizável em qualquer tela do sistema.

==================================================
3. REQUISITOS DE CRIAÇÃO DE PLANTA BAIXA
==================================================

O aplicativo deve oferecer dois modos principais de criação de planta:

--------------------------------------------------
3.1. Modo manual
--------------------------------------------------

O usuário poderá importar:
- uma planta baixa;
- um desenho;
- uma foto do ambiente;
- uma imagem escaneada.

Após importar a imagem, o sistema deverá executar uma calibração espacial avançada.

Requisitos da calibração:
- exigir no mínimo 8 pontos de referência;
- cada ponto deve poder ser associado a coordenadas reais em metros;
- alternativamente, o usuário poderá definir distâncias conhecidas entre pares de pontos;
- a interface deve guiar o usuário no processo de marcação dos pontos;
- a calibração não deve ser simplista: ela deve calcular uma transformação espacial baseada em múltiplos pontos.

O sistema deve ser capaz de:
- calcular escala;
- calcular rotação;
- ajustar proporção;
- corrigir possíveis distorções;
- corrigir perspectiva quando a imagem for uma foto tirada em ângulo;
- mapear coordenadas da imagem para coordenadas reais do ambiente.

Implemente uma abordagem geométrica robusta, preferencialmente baseada em:
- transformação afim ou projetiva/homográfica quando necessário;
- ajuste por mínimos quadrados com múltiplos pontos;
- possibilidade de refinamento posterior.

Após a calibração, o usuário deve poder desenhar e editar paredes sobre a imagem.

Ferramentas de edição de paredes:
- desenhar segmentos de parede;
- criar vértices;
- remover segmentos;
- mover pontos com arraste;
- editar espessura visual;
- snap em ângulos de 90 graus;
- snap em vértices existentes;
- ajuste fino de posicionamento;
- zoom e pan;
- grade opcional;
- undo/redo.

--------------------------------------------------
3.2. Modo automático com AR
--------------------------------------------------

O app deve permitir escanear o ambiente usando a câmera do dispositivo com ARCore (Android) e/ou ARKit (iOS).

Objetivos do modo AR:
- detectar planos verticais;
- capturar pontos espaciais;
- acompanhar a movimentação do usuário no ambiente;
- reconstruir automaticamente uma planta simplificada em 2D, em visão top-down;
- gerar linhas de parede aproximadas;
- simplificar a geometria;
- privilegiar segmentos retos;
- aproximar ângulos próximos de 90 graus quando fizer sentido;
- gerar automaticamente uma planta base editável.

Após a geração automática, o usuário obrigatoriamente deve entrar em um modo de edição e revisão para:
- corrigir imperfeições;
- ajustar paredes;
- unir segmentos quebrados;
- remover falsos positivos;
- garantir a fidelidade do layout.

==================================================
4. ESTRUTURA DE DADOS CENTRAL DA PLANTA
==================================================

Crie uma estrutura de dados única para representar a planta, compatível com ambos os modos de entrada.

Essa estrutura deve conter, no mínimo:
- id do projeto;
- nome do projeto;
- unidade em metros;
- escala;
- vértices;
- segmentos de parede;
- portas e elementos opcionais preparados para expansão futura;
- contorno do ambiente;
- imagem base importada, quando existir;
- metadados da calibração;
- pontos de referência usados na calibração;
- medições Wi-Fi associadas ao projeto.

Defina modelos claros, por exemplo:
- FloorPlan
- WallSegment
- Vertex
- CalibrationPoint
- MeasurementPoint
- HeatmapLayer
- SurveySession
- AccessPointSnapshot

Todos os módulos devem trabalhar em cima dessa estrutura central.

==================================================
5. FUNCIONALIDADE PRINCIPAL: SITE SURVEY WI-FI
==================================================

O aplicativo deve permitir realizar um levantamento de sinal Wi-Fi no ambiente.

Durante o survey, o sistema deve:
- capturar continuamente a intensidade do sinal Wi-Fi (RSSI em dBm);
- associar cada medição à posição do usuário dentro da planta;
- permitir pontos coletados automaticamente;
- permitir pontos coletados manualmente por toque;
- exibir feedback visual da coleta sobre o mapa em tempo real.

A interface do modo survey deve mostrar, em destaque:
- intensidade do sinal atual, por exemplo: -45 dBm;
- qualidade interpretada da conexão, por exemplo: Excelente / Boa / Fraca;
- indicador visual dinâmico com cores:
  - verde para sinal forte;
  - amarelo para sinal médio;
  - vermelho para sinal fraco.

Regras da coleta:
- modo automático baseado em movimento, distância percorrida ou mudança relevante de posição;
- modo manual por toque do usuário;
- possibilidade de pausar e retomar uma sessão;
- marcação visual dos pontos amostrados;
- filtro de suavização opcional de medições;
- desacoplamento entre a camada de captura Wi-Fi e a camada de posicionamento na planta.

==================================================
6. POSICIONAMENTO DO USUÁRIO DENTRO DA PLANTA
==================================================

Crie uma estratégia de posicionamento compatível com os dois modos de planta.

No mínimo, o sistema deve suportar:
- posicionamento manual do usuário no mapa;
- posicionamento guiado com atualização enquanto o usuário anda;
- integração futura com sensores inerciais;
- estrutura preparada para dead reckoning / PDR;
- associação de medições a coordenadas 2D no plano da planta.

Mesmo que o posicionamento indoor exato varie por plataforma/dispositivo, a arquitetura deve permitir:
- fonte de posição manual;
- fonte de posição por AR;
- fonte de posição híbrida futura.

Crie interfaces/abstrações para isso.

==================================================
7. HEATMAP DE COBERTURA
==================================================

Após a coleta, o sistema deve gerar um heatmap sobreposto à planta.

Características do heatmap:
- representação visual contínua da intensidade do sinal;
- gradiente verde → amarelo → vermelho;
- sobreposição semi-transparente sobre a planta;
- renderização eficiente;
- atualização ao editar/filtrar medições.

Interpolação:
- usar IDW (Inverse Distance Weighting) como algoritmo padrão;
- deixar a arquitetura preparada para adicionar Kriging futuramente;
- permitir configuração de parâmetros do IDW, como potência e raio de influência;
- opcionalmente permitir grade de resolução configurável.

O resultado final deve permitir identificar:
- áreas de sombra;
- zonas com boa cobertura;
- regiões possivelmente problemáticas;
- áreas com baixa qualidade de conexão.

==================================================
8. FUNCIONALIDADES ADICIONAIS
==================================================

Implementar também:

- identificação de canais Wi-Fi;
- análise básica de interferência;
- suporte a redes 2.4 GHz e 5 GHz;
- exibição de SSID, BSSID, frequência e tipo de segurança;
- filtragem por rede;
- persistência de projetos localmente;
- salvamento e carregamento de plantas e medições;
- exportação do resultado final em imagem;
- exportação do resultado final em PDF;
- tela de lista de projetos;
- tela de detalhes do projeto;
- configurações do survey;
- base preparada para internacionalização.

==================================================
9. REQUISITOS TÉCNICOS E DE ARQUITETURA
==================================================

Use Flutter como base do projeto, com arquitetura modular e profissional.

Quero uma arquitetura do tipo Clean Architecture ou MVVM + separação rigorosa de responsabilidades.

Separar claramente:
- captura de dados;
- processamento geométrico;
- processamento de interpolação;
- persistência;
- visualização.

Estrutura desejada:
- presentation
- domain
- data
- core
- platform/native

Sugestão de responsabilidades:
- presentation: telas, widgets, controllers/viewmodels, estado
- domain: entidades, contratos, casos de uso
- data: repositories, dtos, mappers, data sources
- core: utilitários, geometria, matemática, temas, erros, types
- native/platform: integração com Wi-Fi e AR por plataforma

Quero:
- código limpo;
- nomes claros;
- boas práticas de SOLID;
- baixo acoplamento;
- facilidade de teste;
- documentação inline onde necessário.

==================================================
10. INTEGRAÇÕES NATIVAS
==================================================

Você deve prever e implementar abstrações para integração nativa.

--------------------------------------------------
10.1. Wi-Fi
--------------------------------------------------

No Android:
- usar APIs nativas para obter dados de Wi-Fi;
- capturar RSSI;
- listar redes visíveis quando possível;
- expor SSID, BSSID, canal/frequência e segurança;
- observar limitações modernas de permissões e throttling de scans.

No iOS:
- estruturar suporte dentro das limitações da plataforma;
- isolar as diferenças em adapters específicos;
- documentar claramente o que é suportado ou não;
- não acoplar a regra de negócio às limitações de uma única plataforma.

Crie interfaces como:
- WifiScannerService
- CurrentConnectionService
- AccessPointSurveyService

--------------------------------------------------
10.2. AR
--------------------------------------------------

Integrar com:
- ARCore no Android
- ARKit no iOS

Criar abstrações como:
- SpatialCaptureService
- PlaneDetectionService
- FloorReconstructionService

A camada Flutter não deve depender diretamente de detalhes específicos do SDK nativo.

==================================================
11. ALGORITMOS E PROCESSAMENTO
==================================================

Implemente ou estruture os seguintes blocos matemáticos/geométricos:

1. Calibração por múltiplos pontos
- mínimo de 8 pontos
- suporte a pontos com coordenadas reais
- suporte a restrições de distância entre pontos
- ajuste geométrico robusto
- transformação entre coordenadas de imagem e coordenadas reais

2. Correção de perspectiva
- quando aplicável, permitir estimar homografia
- mapear a imagem para um plano corrigido

3. Simplificação geométrica de paredes
- mesclar segmentos próximos
- ajustar ângulos quase ortogonais
- reduzir ruído do escaneamento AR

4. Interpolação espacial
- IDW como padrão
- arquitetura extensível para outros interpoladores

5. Classificação de qualidade do sinal
- definir faixas configuráveis de RSSI para Excelente, Boa, Regular, Fraca

==================================================
12. INTERFACE E EXPERIÊNCIA DO USUÁRIO
==================================================

A interface deve ser moderna, clara e profissional.

Desejo:
- Material Design moderno;
- navegação simples;
- telas bem organizadas;
- feedback visual forte durante coleta;
- UX acessível mesmo com recursos avançados.

Telas mínimas:
- Splash / inicialização
- Lista de projetos
- Criar projeto
- Importar imagem / calibrar planta
- Editor de planta
- Escaneamento AR
- Survey Wi-Fi em tempo real
- Heatmap final
- Detalhes técnicos da rede
- Configurações
- Exportação

Elementos de UX importantes:
- zoom e pan fluidos no mapa;
- camadas ligáveis/desligáveis;
- legenda do heatmap;
- painel com métricas atuais;
- botões claros para iniciar/parar coleta;
- modo edição intuitivo;
- tratamento amigável de permissões.

==================================================
13. PERSISTÊNCIA
==================================================

Implementar persistência local dos projetos.

Salvar:
- metadados do projeto;
- planta;
- pontos de calibração;
- paredes;
- medições Wi-Fi;
- heatmap processado ou insumos para recalcular;
- miniatura do projeto;
- imagem base importada.

Pode usar:
- Hive / Isar / Drift, escolhendo a opção mais adequada;
- armazenamento local de arquivos para imagens e exportações.

Explique a escolha da tecnologia.

==================================================
14. EXPORTAÇÃO
==================================================

Implementar exportação de:
- imagem PNG/JPG do mapa com heatmap;
- PDF com planta, heatmap e resumo técnico.

O PDF deve poder incluir:
- nome do projeto;
- data;
- quantidade de medições;
- SSID analisado;
- estatísticas básicas de sinal;
- imagem do heatmap.

==================================================
15. TESTES E QUALIDADE
==================================================

Quero que o projeto seja preparado para testes.

Implemente:
- testes unitários para processamento geométrico;
- testes unitários para interpolação IDW;
- testes de lógica dos casos de uso;
- testes básicos de widget nas telas mais importantes.

==================================================
16. ENTREGA ESPERADA
==================================================

Quero que você entregue:

1. Estrutura completa do projeto Flutter
2. Código principal das telas e módulos centrais
3. Modelos e arquitetura de dados
4. Abstrações de serviços nativos
5. Implementação inicial funcional do editor de planta
6. Implementação inicial funcional do fluxo de survey Wi-Fi
7. Geração inicial funcional de heatmap por IDW
8. Persistência local de projetos
9. Exportação de imagem/PDF
10. README técnico explicando:
   - arquitetura;
   - dependências;
   - decisões técnicas;
   - limitações por plataforma;
   - como rodar;
   - próximos passos.

==================================================
17. DIRETRIZES IMPORTANTES
==================================================

- Não simplifique excessivamente.
- Não trate isso como um app de demonstração trivial.
- Gere código realista e estruturado.
- Sempre que alguma parte exigir implementação nativa específica, isole essa dependência e documente.
- Quando houver limitações de iOS ou Android, trate isso elegantemente na arquitetura.
- Priorize extensibilidade, clareza e robustez.
- Prefira componentes reutilizáveis.
- Evite gambiarra.
- Use comentários apenas quando agregarem valor real.

==================================================
18. ORDEM DE EXECUÇÃO
==================================================

Execute o trabalho nesta ordem:

1. Defina a arquitetura do sistema
2. Liste dependências Flutter e integrações nativas recomendadas
3. Modele as entidades principais
4. Crie a estrutura de pastas
5. Implemente o núcleo matemático e geométrico
6. Implemente o editor de planta
7. Implemente o módulo de survey Wi-Fi
8. Implemente o gerador de heatmap
9. Implemente persistência
10. Implemente exportação
11. Gere README final

Sempre explique rapidamente as decisões técnicas antes de apresentar os arquivos/códigos.

Se achar necessário, pode dividir a entrega em etapas, mas mantendo consistência arquitetural desde o início.