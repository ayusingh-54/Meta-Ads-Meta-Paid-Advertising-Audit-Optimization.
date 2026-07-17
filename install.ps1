#Requires -Version 5.1
<#
.SYNOPSIS
    Meta Ads Installer for Windows (multi-host).
.DESCRIPTION
    Installs the Meta Ads skill, sub-skills, agents, and reference files
    for Claude Code (default) or any of the supported experimental host CLIs.

    Targets:
      claude     Claude Code (verified)
      codex      OpenAI Codex CLI (experimental)
      cursor     Cursor IDE (experimental)
      windsurf   Windsurf IDE (experimental)
      gemini     Gemini CLI (experimental)
      goose      Goose CLI (experimental)
.PARAMETER Target
    Which host CLI to install for. Default: claude.
.PARAMETER SkillDir
    Override the target's default skill install root.
.PARAMETER AgentDir
    Override the target's default agent install root.
.EXAMPLE
    .\install.ps1
.EXAMPLE
    .\install.ps1 -Target codex
.EXAMPLE
    .\install.ps1 -SkillDir C:\Custom\Skills
#>

param(
    [ValidateSet('claude','codex','cursor','windsurf','gemini','goose')]
    [string]$Target = 'claude',
    [string]$SkillDir = '',
    [string]$AgentDir = ''
)

$ErrorActionPreference = "Stop"

function Resolve-TargetPaths {
    param([string]$T)
    switch ($T) {
        'claude' {
            return @{
                SkillBase = Join-Path $env:USERPROFILE ".claude\skills"
                AgentDir  = Join-Path $env:USERPROFILE ".claude\agents"
                AllowPip  = $true
                Label     = "Claude Code"
            }
        }
        'codex' {
            return @{
                SkillBase = Join-Path $env:USERPROFILE ".codex\skills"
                AgentDir  = Join-Path $env:USERPROFILE ".codex\agents"
                AllowPip  = $true
                Label     = "OpenAI Codex CLI"
            }
        }
        'cursor' {
            return @{
                SkillBase = Join-Path $env:USERPROFILE ".cursor\extensions\meta-ads\skills"
                AgentDir  = Join-Path $env:USERPROFILE ".cursor\extensions\meta-ads\agents"
                AllowPip  = $false
                Label     = "Cursor IDE"
            }
        }
        'windsurf' {
            return @{
                SkillBase = Join-Path $env:USERPROFILE ".windsurf\skills"
                AgentDir  = Join-Path $env:USERPROFILE ".windsurf\agents"
                AllowPip  = $false
                Label     = "Windsurf IDE"
            }
        }
        'gemini' {
            return @{
                SkillBase = Join-Path $env:USERPROFILE ".gemini\extensions\meta-ads\skills"
                AgentDir  = Join-Path $env:USERPROFILE ".gemini\extensions\meta-ads\agents"
                AllowPip  = $false
                Label     = "Gemini CLI"
            }
        }
        'goose' {
            return @{
                SkillBase = Join-Path $env:USERPROFILE ".config\goose\skills"
                AgentDir  = Join-Path $env:USERPROFILE ".config\goose\agents"
                AllowPip  = $false
                Label     = "Goose CLI"
            }
        }
        default {
            throw "Unknown target: $T"
        }
    }
}

function Test-InstallPath {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    if ($Path -match '[\;\&\|\$\(\)\<\>\`]') { return $false }
    if ($Path -match '\.\.') { return $false }
    if ($Path -match '^[-]') { return $false }
    if ($Path -match '^(\\\\|//)') { return $false }   # UNC paths
    return $true
}

function Main {
    $paths = Resolve-TargetPaths -T $Target
    $SkillBase = $paths.SkillBase
    $AgentDirResolved = $paths.AgentDir
    $AllowPip = $paths.AllowPip
    $HostLabel = $paths.Label

    if ($SkillDir) {
        if (-not (Test-InstallPath -Path $SkillDir)) {
            Write-Host "X Invalid -SkillDir: contains forbidden characters or traversal" -ForegroundColor Red
            exit 1
        }
        $SkillBase = $SkillDir
    }
    if ($AgentDir) {
        if (-not (Test-InstallPath -Path $AgentDir)) {
            Write-Host "X Invalid -AgentDir: contains forbidden characters or traversal" -ForegroundColor Red
            exit 1
        }
        $AgentDirResolved = $AgentDir
    }

    $SkillDirResolved = Join-Path $SkillBase "meta-ads"
    # Install from the bundled package files next to this installer — no git clone.
    $SrcDir = $PSScriptRoot
    if (-not $SrcDir) { $SrcDir = Split-Path -Parent $PSCommandPath }

    Write-Host "=================================="
    Write-Host "   Meta Ads - Installer"
    Write-Host "   Target: $HostLabel"
    Write-Host "=================================="
    Write-Host ""

    # Verify the bundled package files are present next to this installer
    if (-not (Test-Path (Join-Path $SrcDir "meta-ads\SKILL.md"))) {
        Write-Host "X Package files not found next to install.ps1 (expected $SrcDir\meta-ads\SKILL.md)." -ForegroundColor Red
        Write-Host "  Run this installer from inside the unpacked Meta Ads package directory."
        exit 1
    }
    Write-Host "OK Package files detected" -ForegroundColor Green

    # Create directories
    New-Item -ItemType Directory -Path (Join-Path $SkillDirResolved "references") -Force | Out-Null
    New-Item -ItemType Directory -Path $AgentDirResolved -Force | Out-Null

    try {
        # Copy main skill + references
        Write-Host "Installing skill files..."
        Copy-Item "$SrcDir\meta-ads\SKILL.md" -Destination "$SkillDirResolved\SKILL.md" -Force
        Copy-Item "$SrcDir\meta-ads\references\*.md" -Destination "$SkillDirResolved\references\" -Force

        # Copy sub-skills
        Write-Host "Installing sub-skills..."
        Get-ChildItem "$SrcDir\skills" -Directory | ForEach-Object {
            $TargetDir = Join-Path $SkillBase $_.Name
            New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
            Copy-Item (Join-Path $_.FullName "SKILL.md") -Destination "$TargetDir\SKILL.md" -Force

            # Copy assets (industry templates) if they exist
            $AssetsDir = Join-Path $_.FullName "assets"
            if (Test-Path $AssetsDir) {
                $TargetAssets = Join-Path $TargetDir "assets"
                New-Item -ItemType Directory -Path $TargetAssets -Force | Out-Null
                Copy-Item "$AssetsDir\*.md" -Destination "$TargetAssets\" -Force
            }
        }

        # Copy agents
        Write-Host "Installing subagents..."
        Copy-Item "$SrcDir\agents\*.md" -Destination "$AgentDirResolved\" -Force

        # Copy scripts (optional Python tools)
        $ScriptsSource = "$SrcDir\scripts"
        if (Test-Path $ScriptsSource) {
            Write-Host "Installing Python scripts..."
            $ScriptsDir = Join-Path $SkillDirResolved "scripts"
            New-Item -ItemType Directory -Path $ScriptsDir -Force | Out-Null
            Copy-Item "$ScriptsSource\*.py" -Destination "$ScriptsDir\" -Force
            Copy-Item "$SrcDir\requirements.txt" -Destination "$SkillDirResolved\requirements.txt" -Force
        }

        Write-Host ""
        if ($AllowPip) {
            Write-Host "Installing Python dependencies..."
            $ErrorActionPreference = "Continue"
            pip install -q -r "$SkillDirResolved\requirements.txt" 2>$null
            if ($LASTEXITCODE -eq 0) {
                Write-Host "  OK Python dependencies installed" -ForegroundColor Green
            } else {
                Write-Host "  Warning: pip install failed. Run manually: pip install -r $SkillDirResolved\requirements.txt" -ForegroundColor Yellow
            }
            $ErrorActionPreference = "Stop"
        } else {
            Write-Host "i  Skipping Python dependencies - $HostLabel host runtime may not execute Python skills directly." -ForegroundColor Yellow
            Write-Host "   If you need PDF reports / landing-page analysis / screenshots, install manually:"
            Write-Host "     pip install -r $SkillDirResolved\requirements.txt"
        }

        # Image generation setup (bundled scripts\generate_image.py + a provider API key)
        Write-Host ""
        if ($env:GOOGLE_API_KEY -or $env:OPENAI_API_KEY -or $env:STABILITY_API_KEY -or $env:REPLICATE_API_TOKEN) {
            Write-Host "  OK Image generation ready (provider API key detected)" -ForegroundColor Green
        } else {
            Write-Host "  i  Image generation (/meta-ads generate, /meta-ads photoshoot) needs an image provider API key." -ForegroundColor Yellow
            Write-Host "     Set one before generating: GOOGLE_API_KEY (Gemini, default),"
            Write-Host "     or OPENAI_API_KEY / STABILITY_API_KEY / REPLICATE_API_TOKEN."
            Write-Host "     Pick a provider with ADS_IMAGE_PROVIDER (gemini|openai|stability|replicate)."
        }

        Write-Host ""
        Write-Host "Meta Ads installed successfully for $HostLabel!" -ForegroundColor Green
        Write-Host ""
        Write-Host "  Installed to:"
        Write-Host "    Skills: $SkillBase"
        Write-Host "    Agents: $AgentDirResolved"
        Write-Host ""
        Write-Host "  Bundled:"
        Write-Host "    - 1 main skill (meta-ads orchestrator)"
        Write-Host "    - 15 sub-skills (audit + functional + creative)"
        Write-Host "    - 9 agents (5 audit + 4 creative)"
        Write-Host "    - 15 reference files"
        Write-Host "    - 12 industry templates"
        Write-Host ""
        Write-Host "Usage:"
        Write-Host "  1. Start your host CLI"
        Write-Host "  2. Run commands:       /meta-ads audit"
        Write-Host "                         /meta-ads plan saas"
        Write-Host "                         /meta-ads analyze"
        Write-Host ""
        Write-Host "To uninstall: .\uninstall.ps1 -Target $Target"
    }
    finally {
        # No temporary files to clean up (install copies from local package files).
    }
}

Main
