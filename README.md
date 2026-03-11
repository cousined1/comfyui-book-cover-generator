# 🎨 ComfyUI Book Cover Generator

**Production pipeline for generating KDP book covers** for Edward's fantasy book series.

Built March 10, 2026 by Javante

---

## 📚 Book Series

### Imani: The Warrior Nun
Divine armored saint, celestial fire, papal battle armor. East African warrior with glowing caramel skin and violet-rose hair.

### Amara: The Enchantress
Mystical sorceress with silver eyes and midnight hair threaded with starlight. Wielding ancient magic in enchanted forests.

### Wendy: The Chosen Empress
Regal ruler with sapphire eyes and crown of starlight. Imperial grandeur in grand throne rooms with divine light.

---

## 🎭 Style Presets

1. **80s Action** - Neon lighting, VHS degradation, Bayonetta × Dark Souls
2. **Dark Fantasy** - Gothic architecture, mist, candlelight, dramatic shadows
3. **Romantic Fantasy** - Soft lighting, pastel colors, dreamy atmosphere
4. **Epic Fantasy** - Mountain landscapes, stormy skies, epic scale
5. **Urban Fantasy** - Modern cityscape, magical glow, contemporary setting

---

## 📐 KDP Cover Specifications

- **Print Cover**: 1600 × 2560 pixels (recommended minimum)
- **Ebook Cover**: 1600 × 2560 pixels (ideal for Kindle)
- **Aspect Ratio**: 1.6:1 (standard trade paperback)
- **DPI**: 300 for print, 72+ for ebook

---

## 🚀 Usage

### Web UI (Recommended)
Open `index.html` in your browser for an interactive interface:
```bash
.\index.html
```

### PowerShell CLI

#### Generate Single Cover
```powershell
.\generate-cover.ps1 -Series "Imani" -Style "80s Action" -Title "Imani: The Warrior Nun"
```

#### Batch Generate (All Series × All Styles)
```powershell
.\generate-cover.ps1 -Batch
```

#### Custom Prompt
```powershell
.\generate-cover.ps1 -Series "Imani" -CustomPrompt "Your detailed prompt here"
```

---

## 📁 Output

Covers saved to: `output/{series}/{style}/{timestamp}_cover.png`

---

## ⚙️ Requirements

- **ComfyUI server** running at `http://127.0.0.1:8188`
- **Models**: juggernautXL_v9Rdphoto.safetensors, epiCRealism_v10.safetensors
- **LoRAs**: 80s_Action_Movie_Poster, Neon_Glow_Cinematic, VHS_Degradation_Effect
- **Custom nodes**: ComfyUI-Manager, AnimateDiff, VHS

---

## 📋 Workflow Files

- `workflows/imani-{style}.json` - Imani series workflows
- `workflows/amara-{style}.json` - Amara series workflows
- `workflows/wendy-{style}.json` - Wendy series workflows

---

## 🔌 API Integration

Uses ComfyUI API endpoints:
- `POST /prompt` - Queue generation
- `GET /history/{prompt_id}` - Check status
- `GET /view` - Download image

---

## 🌐 Web UI Features

- Series selector (Imani / Amara / Wendy)
- Style picker (5 presets)
- Custom prompt override
- ComfyUI server URL config
- Live status updates
- Preview gallery

---

## 📊 Production Notes

- **Batch Mode**: Generates all 15 combinations (3 series × 5 styles)
- **Error Handling**: Validates ComfyUI connection before queueing
- **Timeout Protection**: 120-second max wait per generation
- **Output Organization**: Separate folders per series/style

---

**Built by Javante** for Edward's KDP book marketing
**Nightly Build Session** - March 10, 2026
