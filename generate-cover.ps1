# ComfyUI Book Cover Generator
# Production script for KDP book cover generation

param(
    [Parameter(Mandatory=$false)]
    [string]$Series = "Imani",
    
    [Parameter(Mandatory=$false)]
    [ValidateSet("80s Action", "Dark Fantasy", "Romantic Fantasy", "Epic Fantasy", "Urban Fantasy")]
    [string]$Style = "80s Action",
    
    [Parameter(Mandatory=$false)]
    [string]$Title,
    
    [Parameter(Mandatory=$false)]
    [switch]$Batch,
    
    [Parameter(Mandatory=$false)]
    [string]$CustomPrompt,
    
    [Parameter(Mandatory=$false)]
    [string]$ComfyUIUrl = "http://127.0.0.1:8188",
    
    [Parameter(Mandatory=$false)]
    [string]$OutputDir = "output"
)

$ErrorActionPreference = "Stop"

# Book series character descriptions
$SeriesPrompts = @{
    "Imani" = "Imani the Warrior Nun, Divine Armored Saint, ultra-detailed masterpiece, photorealistic 8k, cinematic portrait. East African woman, deep caramel skin glowing with golden light, eyes blazing with white celestial fire. Wearing papal battle armor: blackened steel breastplate with golden Keys of Peter, crimson gem, wing-shaped silver pauldrons. Long wavy hair violet and rose gold, halo-veil of starlight."
    "Amara" = "Amara the Enchantress, mystical sorceress supreme, ultra-detailed masterpiece, photorealistic 8k, cinematic portrait. Ethereal beauty with luminous silver eyes, flowing midnight hair threaded with starlight. Wearing robes of living shadow and moonlight, ancient rune tattoos glowing soft blue. Holding crystal staff topped with phoenix flame. Background: enchanted forest at twilight, floating magic orbs, mist swirling."
    "Wendy" = "Wendy the Chosen Empress, imperial ruler of realms, ultra-detailed masterpiece, photorealistic 8k, cinematic portrait. Regal bearing, piercing sapphire eyes, crown of pure starlight. Wearing imperial gown of deep purple and gold, ermine cloak, jeweled scepter. Background: grand throne room, towering marble columns, stained glass windows, courtiers in shadows, divine light from above."
}

# Style modifiers
$StyleModifiers = @{
    "80s Action" = "1980s action movie poster style, neon lighting, volumetric god rays, dramatic rim light, high-contrast chiaroscuro, Bayonetta × Dark Souls × Renaissance religious icon painting, shallow depth of field, cinematic composition."
    "Dark Fantasy" = "Dark fantasy gothic style, cathedral architecture, candlelight and shadows, mist and fog, dramatic chiaroscuro, Bloodborne × Dark Souls aesthetic, deep blacks and crimson accents, medieval atmosphere."
    "Romantic Fantasy" = "Romantic fantasy style, soft ethereal lighting, pastel color palette, dreamy atmosphere, flowing fabrics, magical sparkles, gentle bokeh, romantic composition, warm golden hour tones."
    "Epic Fantasy" = "Epic fantasy style, vast landscape, stormy dramatic sky, mountain backdrop, epic scale, Lord of the Rings aesthetic, sweeping composition, atmospheric perspective, grand and majestic."
    "Urban Fantasy" = "Urban fantasy style, modern cityscape at night, magical glow effects, contemporary setting, neon signs, street lights, magical realism, urban atmosphere, modern meets magical."
}

# Negative prompt (common to all)
$NegativePrompt = "(worst quality, low quality), anime, cartoon, 3d render, cgi, deformed, bad anatomy, watermark, text, logo, blurry, jpeg artifacts, distorted features, extra limbs, malformed hands"

function Test-ComfyUI {
    param([string]$Url)
    try {
        $response = Invoke-RestMethod -Uri "$Url/system_stats" -TimeoutSec 5 -ErrorAction Stop
        Write-Host "✅ ComfyUI connected at $Url" -ForegroundColor Green
        return $true
    } catch {
        Write-Host "❌ Cannot connect to ComfyUI at $Url" -ForegroundColor Red
        Write-Host "Ensure ComfyUI is running: python main.py --listen" -ForegroundColor Yellow
        return $false
    }
}

function Get-Workflow {
    param(
        [string]$Series,
        [string]$Style
    )
    
    $workflowPath = "workflows\$Series-$Style.json"
    if (Test-Path $workflowPath) {
        return Get-Content $workflowPath -Raw | ConvertFrom-Json
    } else {
        throw "Workflow not found: $workflowPath"
    }
}

function Update-Workflow-Prompt {
    param(
        $Workflow,
        [string]$PositivePrompt,
        [string]$NegativePrompt
    )
    
    # Clone workflow to avoid modifying original
    $wf = $Workflow | ConvertTo-Json -Depth 100 | ConvertFrom-Json
    
    # Find CLIPTextEncode nodes and update prompts
    foreach ($nodeId in $wf.PSObject.Properties.Name) {
        $node = $wf.$nodeId
        if ($node.class_type -eq "CLIPTextEncode") {
            if ($node.inputs.text -like "*Imani*" -or $node.inputs.text -like "*Imani*") {
                # This is the positive prompt node
                $node.inputs.text = $PositivePrompt
            } elseif ($node.inputs.text -like "*worst quality*" -or $node.inputs.text -like "*blurry*") {
                # This is the negative prompt node
                $node.inputs.text = $NegativePrompt
            }
        }
    }
    
    return $wf
}

function Invoke-ComfyUI-API {
    param(
        $Workflow,
        [string]$Url,
        [string]$OutputDir
    )
    
    # Queue prompt
    $jsonBody = $Workflow | ConvertTo-Json -Depth 100 -Compress
    $queueResponse = Invoke-RestMethod -Uri "$Url/prompt" -Method Post -ContentType "application/json" -Body $jsonBody
    
    $promptId = $queueResponse.prompt_id
    Write-Host "📊 Queued prompt: $promptId" -ForegroundColor Cyan
    
    # Poll for completion
    $maxAttempts = 120
    $attempt = 0
    $status = "running"
    
    while ($status -eq "running" -and $attempt -lt $maxAttempts) {
        Start-Sleep -Seconds 2
        $historyResponse = Invoke-RestMethod -Uri "$Url/history/$promptId"
        
        if ($historyResponse.$promptId) {
            $status = "complete"
            Write-Host "✅ Generation complete" -ForegroundColor Green
            
            # Get image info
            $outputs = $historyResponse.$promptId.outputs
            foreach ($nodeId in $outputs.PSObject.Properties.Name) {
                $node = $outputs.$nodeId
                if ($node.images) {
                    foreach ($img in $node.images) {
                        $filename = $img.filename
                        $subfolder = $img.subfolder
                        $type = $img.type
                        
                        # Download image
                        $imageUrl = "$Url/view?filename=$filename&subfolder=$subfolder&type=$type"
                        $imageBytes = Invoke-RestMethod -Uri $imageUrl -AsByteArray
                        
                        # Create output directory
                        $timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
                        $outputPath = Join-Path $OutputDir "$timestamp\_cover.png"
                        
                        if (-not (Test-Path $OutputDir)) {
                            New-Item -ItemType Directory -Path $OutputDir | Out-Null
                        }
                        
                        [System.IO.File]::WriteAllBytes($outputPath, $imageBytes)
                        Write-Host "💾 Saved: $outputPath" -ForegroundColor Green
                        
                        return $outputPath
                    }
                }
            }
        }
        
        $attempt++
        Write-Host "⏳ Generating... ($attempt/$maxAttempts)" -NoNewline
    }
    
    throw "Generation timeout after $maxAttempts attempts"
}

function Invoke-BatchGeneration {
    param(
        [string]$OutputBaseDir,
        [string]$ComfyUIUrl
    )
    
    $seriesList = @("Imani", "Amara", "Wendy")
    $styleList = @("80s Action", "Dark Fantasy", "Romantic Fantasy", "Epic Fantasy", "Urban Fantasy")
    
    Write-Host "🚀 Starting batch generation: $($seriesList.Count) series × $($styleList.Count) styles = $($seriesList.Count * $styleList.Count) covers" -ForegroundColor Cyan
    
    foreach ($series in $seriesList) {
        foreach ($style in $styleList) {
            Write-Host "`n📚 Generating: $series - $style" -ForegroundColor Yellow
            
            try {
                $outputDir = Join-Path $OutputBaseDir "$series\$style"
                if (-not (Test-Path $outputDir)) {
                    New-Item -ItemType Directory -Path $outputDir -Force | Out-Null
                }
                
                $result = Invoke-BookCoverGeneration -Series $series -Style $style -OutputDir $outputDir -ComfyUIUrl $ComfyUIUrl
                Write-Host "✅ Complete: $result" -ForegroundColor Green
            } catch {
                Write-Host "❌ Failed: $_" -ForegroundColor Red
            }
        }
    }
    
    Write-Host "`n🎉 Batch generation complete!" -ForegroundColor Green
}

function Invoke-BookCoverGeneration {
    param(
        [string]$Series,
        [string]$Style,
        [string]$OutputDir,
        [string]$ComfyUIUrl,
        [string]$CustomPrompt
    )
    
    Write-Host "`n🎨 Generating book cover: $Series ($Style)" -ForegroundColor Cyan
    
    # Build prompt
    if ($CustomPrompt) {
        $positivePrompt = $CustomPrompt + " " + $StyleModifiers[$Style]
    } else {
        $positivePrompt = $SeriesPrompts[$Series] + " " + $StyleModifiers[$Style]
    }
    
    Write-Host "📝 Positive prompt length: $($positivePrompt.Length) chars" -ForegroundColor Gray
    
    # Check if workflow exists
    $workflowPath = "workflows\$Series-$Style.json"
    if (-not (Test-Path $workflowPath)) {
        Write-Host "⚠️ Workflow not found, creating base workflow..." -ForegroundColor Yellow
        # Could auto-generate workflow here
        throw "Workflow not found: $workflowPath"
    }
    
    # Load and update workflow
    $workflow = Get-Content $workflowPath -Raw | ConvertFrom-Json
    $updatedWorkflow = Update-Workflow-Prompt -Workflow $workflow -PositivePrompt $positivePrompt -NegativePrompt $NegativePrompt
    
    # Send to ComfyUI
    $result = Invoke-ComfyUI-API -Workflow $updatedWorkflow -Url $ComfyUIUrl -OutputDir $OutputDir
    
    return $result
}

# Main execution
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  ComfyUI Book Cover Generator" -ForegroundColor White
Write-Host "  KDP Production Pipeline" -ForegroundColor Gray
Write-Host "========================================" -ForegroundColor Cyan

# Test connection
if (-not (Test-ComfyUI -Url $ComfyUIUrl)) {
    exit 1
}

if ($Batch) {
    Invoke-BatchGeneration -OutputBaseDir $OutputDir -ComfyUIUrl $ComfyUIUrl
} else {
    $result = Invoke-BookCoverGeneration -Series $Series -Style $Style -OutputDir $OutputDir -ComfyUIUrl $ComfyUIUrl -CustomPrompt $CustomPrompt
    Write-Host "`n✅ Generated: $result" -ForegroundColor Green
}

Write-Host "`n📊 Output directory: $OutputDir" -ForegroundColor Cyan
