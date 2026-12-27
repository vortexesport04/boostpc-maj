$ErrorActionPreference = 'Stop'
try {
  $source = Join-Path $PSScriptRoot 'BoostPC.ps1'
  if (-not (Test-Path $source)) { throw 'BoostPC.ps1 introuvable. Extrais tout le zip avant de lancer.' }
  $cle = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'boostpc_cle_privee.xml'
  $rsa = New-Object Security.Cryptography.RSACryptoServiceProvider 3072
  $rsa.PersistKeyInCsp = $false
  if (Test-Path $cle) {
    $rsa.FromXmlString([IO.File]::ReadAllText($cle))
  } else {
    Add-Type -AssemblyName System.Windows.Forms
    $choix = [Windows.Forms.MessageBox]::Show('As-tu deja ta cle privee (.xml) ?', 'Signer BoostPC', 'YesNoCancel')
    if ($choix -eq 'Cancel') { exit }
    if ($choix -eq 'Yes') {
      $f = New-Object Windows.Forms.OpenFileDialog
      $f.Filter = 'Cle XML|*.xml'
      if ($f.ShowDialog() -ne 'OK') { exit }
      $rsa.FromXmlString([IO.File]::ReadAllText($f.FileName))
    }
    [IO.File]::WriteAllText($cle, $rsa.ToXmlString($true))
  }
  $dossier = Join-Path $PSScriptRoot 'A_METTRE_SUR_GITHUB'
  New-Item $dossier -ItemType Directory -Force | Out-Null
  $ps1 = Join-Path $dossier 'BoostPC.ps1'
  $texte = [regex]::Replace([IO.File]::ReadAllText($source), '<RSAKeyValue>.*?</RSAKeyValue>', $rsa.ToXmlString($false))
  [IO.File]::WriteAllText($ps1, $texte, (New-Object Text.UTF8Encoding $true))
  $octets = [IO.File]::ReadAllBytes($ps1)
  $signature = $rsa.SignData($octets, 'SHA256')
  if (-not $rsa.VerifyData($octets, 'SHA256', $signature)) { throw 'La verification de la signature a echoue.' }
  [IO.File]::WriteAllBytes((Join-Path $dossier 'BoostPC.sig'), $signature)
  Write-Host 'OK : envoie les 2 fichiers du dossier qui va s''ouvrir.' -ForegroundColor Green
  Write-Host "Ta cle reste ici, ne la partage jamais : $cle"
  Invoke-Item $dossier
} catch {
  Write-Host "ERREUR : $_" -ForegroundColor Red
}
Read-Host 'Entree pour fermer'
