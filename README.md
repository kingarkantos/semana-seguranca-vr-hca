# Semana da Segurança VR — Grupo Solda & Roda HCA

Jogo dos **7 Erros em Realidade Virtual 360°** desenvolvido para **Meta Quest 3S / Quest 2 / Quest 3** (APK standalone 100% offline via OpenXR).

## Arquivo APK Compilado

- **APK pronto para instalação:** `builds/SemanaSegurancaVR_HCA.apk`
- **Pacote Android:** `br.com.soldaerodahca.vrseguranca`
- **Nome na Biblioteca (Fontes Desconhecidas):** `Semana da Segurança VR - HCA`

### Como reinstalar via ADB em outros óculos Meta Quest

```powershell
adb install -r "d:\ProjetosGit\apps\games\vrseguranca\builds\SemanaSegurancaVR_HCA.apk"
```

## Cenários e Dinâmica

1. **Segurança no Lar (`assets/panoramas/home_360.jpg`):**
   - Panorama 360° fotorrealista em conceito aberto (sala, escada, cozinha e lavanderia) com 11 zonas reais de risco mapeadas (meta: encontrar **7 erros** em até **01:00 minuto**).
2. **Segurança no Trânsito (`assets/panoramas/traffic_360.jpg`):**
   - Panorama 360° fotorrealista de cruzamento urbano com 10 zonas reais de infração/risco mapeadas (meta: encontrar **7 erros** em até **01:00 minuto**).

As coordenadas angulares (`yaw`, `pitch` e `radius`) e mensagens educativas podem ser editadas diretamente em `data/scenarios.json`.

## Créditos e Licenças Open-Source

- **Godot Engine 4.5.1** (`godotengine/godot`) — Licença **MIT**
- **Godot OpenXR Vendors Plugin 4.3.1** (`GodotVR/godot_openxr_vendors`) — Licença **MIT**
- **Kenney Interface Sounds** (`Calinou/kenney-interface-sounds` / Kenney.nl) — Licença **CC0 1.0 Universal (Domínio Público)** (`assets/audio/KENNEY_LICENSE_CC0.md`)
