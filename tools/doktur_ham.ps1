# Doktur boceginin ham repligini Windows'un Turkce sesiyle (Tolga) uretir: tools/doktur_ham.wav
# Sonra: python tools/ses_uret.py doktur   ->  sounds/doktur.wav (inceltilmis, telasli bocek sesi)
Add-Type -AssemblyName System.Runtime.WindowsRuntime
[void][Windows.Media.SpeechSynthesis.SpeechSynthesizer,Windows.Media.SpeechSynthesis,ContentType=WindowsRuntime]
$asTask = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
$s = New-Object Windows.Media.SpeechSynthesis.SpeechSynthesizer
$s.Voice = [Windows.Media.SpeechSynthesis.SpeechSynthesizer]::AllVoices | Where-Object { $_.Language -eq 'tr-TR' } | Select-Object -First 1
$ssml = '<speak version="1.0" xmlns="http://www.w3.org/2001/10/synthesis" xml:lang="tr-TR"><prosody rate="0.85" pitch="+20%">Lüülüülüülüülüü!</prosody><break time="60ms"/><prosody rate="1.15" pitch="+20%">Doktur yok mu? Doktur!</prosody></speak>'
$t = $asTask.MakeGenericMethod([Windows.Media.SpeechSynthesis.SpeechSynthesisStream]).Invoke($null, @($s.SynthesizeSsmlToStreamAsync($ssml)))
$in = [System.IO.WindowsRuntimeStreamExtensions]::AsStreamForRead($t.Result)
$out = [System.IO.File]::Create((Join-Path $PSScriptRoot 'doktur_ham.wav'))
$in.CopyTo($out); $out.Close(); "yazildi"
