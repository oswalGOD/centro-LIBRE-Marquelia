<#
.SYNOPSIS
  Verificador determinista de rutas protegidas para carriles de apoyo de Codex CLI en Centro LIBRE Marquelia.

.DESCRIPTION
  Comprueba que un worktree/rama de apoyo (codex/...) no haya modificado, renombrado ni creado
  rutas protegidas (SQL de Supabase, núcleo de auth/cifrado/expedientes/permisos/kiosko/sync/db,
  sw.js, HTML con CSP, js/vendor/, reglas, secretos ni configuración de agentes/CI), incluyendo rutas ignoradas.
  Devuelve código de salida 0 si está limpio y 2 si detecta cualquier violación.
#>

[CmdletBinding()]
param(
    [string]$Repo = ".",
    [string]$Base = "origin/main"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Add-GitPaths([string]$RepoDir, [string[]]$GitArgs, [System.Collections.Generic.List[string]]$Dest) {
    $psi = [System.Diagnostics.ProcessStartInfo]::new("git")
    $psi.WorkingDirectory = $RepoDir
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false
    $psi.StandardOutputEncoding = [System.Text.UTF8Encoding]::new($false)
    $psi.StandardErrorEncoding = [System.Text.UTF8Encoding]::new($false)
    $allArgs = @("-c", "core.quotePath=false") + $GitArgs
    $escaped = $allArgs | ForEach-Object {
        if ($_ -match '[\s"]') { '"' + ($_ -replace '"', '\"') + '"' } else { $_ }
    }
    $psi.Arguments = $escaped -join " "
    $proc = [System.Diagnostics.Process]::Start($psi)
    $stdout = $proc.StandardOutput.ReadToEnd()
    $stderr = $proc.StandardError.ReadToEnd()
    $proc.WaitForExit()
    if ($proc.ExitCode -ne 0) {
        [Console]::Error.WriteLine("Error ejecutando git $($GitArgs -join ' ') en ${RepoDir}: $stderr")
        exit 1
    }
    if (-not [string]::IsNullOrEmpty($stdout)) {
        foreach ($entry in $stdout.Split([char]0)) {
            if (-not [string]::IsNullOrEmpty($entry)) {
                $Dest.Add($entry)
            }
        }
    }
}

$inputPath = (Resolve-Path -LiteralPath $Repo).Path
$topRaw = @(& git -C $inputPath rev-parse --show-toplevel 2>&1)
if ($LASTEXITCODE -ne 0 -or $topRaw.Count -eq 0) {
    [Console]::Error.WriteLine("Error resolviendo la raíz Git desde ${inputPath}: $($topRaw -join ' ')")
    exit 1
}
$repoPath = (Resolve-Path -LiteralPath ($topRaw[0].ToString().Trim())).Path
& git -C $repoPath rev-parse --verify "${Base}^{commit}" *> $null
if ($LASTEXITCODE -ne 0) {
    [Console]::Error.WriteLine("Error: -Base '$Base' no identifica un commit válido en $repoPath.")
    exit 1
}
& git -C $repoPath merge-base --is-ancestor $Base HEAD *> $null
if ($LASTEXITCODE -ne 0) {
    [Console]::Error.WriteLine("Error: -Base '$Base' no es ancestro de HEAD en $repoPath.")
    exit 1
}

$rawFiles = [System.Collections.Generic.List[string]]::new()
Add-GitPaths -RepoDir $repoPath -GitArgs @("diff", "-z", "--no-renames", "--name-only", "$Base...HEAD") -Dest $rawFiles
Add-GitPaths -RepoDir $repoPath -GitArgs @("ls-files", "-z", "--others", "--exclude-standard") -Dest $rawFiles
Add-GitPaths -RepoDir $repoPath -GitArgs @("ls-files", "-z", "--others", "--ignored", "--exclude-standard", "--", ".") -Dest $rawFiles
Add-GitPaths -RepoDir $repoPath -GitArgs @("diff", "-z", "--no-renames", "--name-only", "--cached") -Dest $rawFiles
Add-GitPaths -RepoDir $repoPath -GitArgs @("diff", "-z", "--no-renames", "--name-only") -Dest $rawFiles

$allFiles = @($rawFiles | Select-Object -Unique)

$protectedPatterns = @(
    '^supabase/',
    '^js/core/(auth|cifrado|expedientes|permisos|kiosko|sync|db|config)\.js$',
    '^sw\.js$',
    '^(index|panel|verificar)\.html$',
    '^js/vendor/',
    '^AGENTS\.md$',
    '^CLAUDE\.md$',
    '^GEMINI\.md$',
    '^docs/',
    '^\.codex/',
    '^\.claude/',
    '^\.gemini/',
    '^\.agents/',
    '^\.github/',
    '^\.gitea/',
    '^\.gitignore$',
    '^\.nojekyll$',
    '(^|/)\.env(\.|$)',
    '(^|/)respaldo.*\.json$',
    '\.(pem|key|p12)$'
)

$violations = [System.Collections.Generic.List[string]]::new()
foreach ($f in $allFiles) {
    $norm = $f -replace '\\', '/'
    foreach ($pat in $protectedPatterns) {
        if ($norm -match $pat) {
            $violations.Add("$norm (regla: $pat)")
            break
        }
    }
}

if ($violations.Count -gt 0) {
    [Console]::Error.WriteLine("VIOLACIÓN DE RUTAS PROTEGIDAS:")
    foreach ($v in $violations) {
        [Console]::Error.WriteLine(" - $v")
    }
    exit 2
}

Write-Output "OK: $($allFiles.Count) archivo(s) revisado(s), 0 violaciones de rutas protegidas."
exit 0
