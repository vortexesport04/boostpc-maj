$ErrorActionPreference = 'Stop'
$ps1 = Join-Path $PSScriptRoot 'BoostPC.ps1'
$defaut = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'boostpc_cle_privee.xml'
$cle = (Read-Host 'Chemin de ta cle privee (.xml). Entree si tu n''en as pas').Trim('"')
if (-not $cle) { $cle = $defaut }
$rsa = New-Object Security.Cryptography.RSACryptoServiceProvider 3072
$rsa.PersistKeyInCsp = $false
if (Test-Path $cle) {
  $rsa.FromXmlString([IO.File]::ReadAllText($cle))
} elseif ($cle -eq $defaut) {
  [IO.File]::WriteAllText($cle, $rsa.ToXmlString($true))
  Write-Host "Nouvelle cle creee : $cle (garde-la, ne la partage jamais)"
} else { throw "Cle introuvable : $cle" }
$texte = [IO.File]::ReadAllText($ps1)
$publique = $rsa.ToXmlString($false)
$texte = [regex]::Replace($texte, '<RSAKeyValue>.*?</RSAKeyValue>', $publique)
[IO.File]::WriteAllText($ps1, $texte, (New-Object Text.UTF8Encoding $true))
[IO.File]::WriteAllBytes((Join-Path $PSScriptRoot 'BoostPC.sig'), $rsa.SignData([IO.File]::ReadAllBytes($ps1), 'SHA256'))
Read-Host 'Termine : envoie BoostPC.ps1 et BoostPC.sig sur GitHub. Entree pour fermer'
