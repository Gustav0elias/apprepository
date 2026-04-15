# Wi-Fi Survey App

Aplicativo profissional Flutter para levantamento de sinal Wi-Fi (site survey), com editor de planta baixa, captura AR, coleta de sinais em tempo real e geração de heatmaps.

## Arquitetura

Clean Architecture com 5 camadas:

```
lib/
├── core/           # Constantes, tema, erros, utilitários, matemática
│   ├── constants/
│   ├── errors/
│   ├── math/       # Calibração, interpolação IDW, simplificação de paredes
│   ├── theme/
│   └── utils/
├── data/           # Implementações concretas de repositórios
│   └── repositories/
├── domain/         # Entidades, repositórios (interfaces), casos de uso
│   ├── entities/
│   ├── repositories/
│   └── usecases/
├── platform/       # Abstrações de plataforma (Wi-Fi, AR, posicionamento)
│   ├── ar/
│   ├── positioning/
│   └── wifi/
└── presentation/   # Telas, provedores Riverpod, navegação
    ├── navigation/
    ├── providers/
    └── screens/
```

## Funcionalidades

- **Editor de Planta Baixa**: Desenho manual de paredes com snap ortogonal, undo/redo
- **Captura AR**: Abstração para ARCore/ARKit com reconstrução de paredes 2D
- **Calibração Espacial**: Transformação afim e homográfica com mínimos quadrados (8+ pontos)
- **Survey Wi-Fi**: Coleta manual e automática de RSSI/BSSID/canal/frequência/segurança
- **Heatmaps**: Interpolação IDW (Inverse Distance Weighting) com grade configurável
- **Exportação**: PDF com relatório completo, exportação de imagem, compartilhamento
- **Persistência**: JSON por projeto em sistema de arquivos local

## Tecnologias

| Componente | Pacote |
|---|---|
| State Management | flutter_riverpod |
| Navegação | go_router |
| Wi-Fi Scanning | wifi_scan, network_info_plus |
| Permissões | permission_handler |
| PDF | pdf, printing |
| Imagens | image, image_picker |
| Compartilhamento | share_plus, screenshot |
| Matemática | vector_math (+ implementações custom) |

## Setup

```bash
# Instalar dependências
flutter pub get

# Rodar testes
flutter test

# Build Android
flutter build apk

# Build iOS
flutter build ios
```

## Permissões Android

O `AndroidManifest.xml` já inclui:
- `ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION` — necessário para scan Wi-Fi
- `ACCESS_WIFI_STATE` / `CHANGE_WIFI_STATE` — acesso à API Wi-Fi
- `CAMERA` — captura AR

## Limitações Conhecidas

- **iOS**: A Apple não permite scan ativo de redes Wi-Fi via APIs públicas. O `IosWifiScanner` é um placeholder para futura integração via NEHotspotHelper (requer entitlement especial da Apple) ou platform channels.
- **AR**: Os serviços AR (`SpatialCaptureService`, `PlaneDetectionService`, `FloorReconstructionService`) são abstrações. A implementação nativa requer `MethodChannel` com código Kotlin (ARCore) e Swift (ARKit).
- **Persistência**: Usa JSON em arquivos locais. Para volumes maiores de dados, considerar migração para SQLite ou Isar.

## Testes

41 testes unitários cobrindo:
- `CalibrationEngine` — transformações afim e homográficas, round-trip
- `IdwInterpolator` — interpolação espacial, limites, raio máximo
- `HeatmapGenerator` — dimensões de grade, bounding box
- `WallSimplifier` — Douglas-Peucker, snap ortogonal, merge colinear
- `SignalUtils` — classificação de sinal, labels, normalização

```bash
flutter test
```
