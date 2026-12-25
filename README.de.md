# Moo! Wrapper unter Linux mit AMD-RDNA4-Grafikkarte (Mesa-Rusticl-OpenCL)

*English: [README.md](README.md)*

Der Moo!-Wrapper-Server schickt unter Linux keine GPU-Aufgaben an neue AMD-Karten (RDNA4, z. B. RX 9060 XT / 9070 XT) mit Mesa-OpenCL („got 0 new tasks“, ohne Begründung). Die Linux-App selbst läuft auf dieser Hardware: Der dnetc-Selbsttest besteht 32/32, eine RX 9060 XT schafft ca. 8,3 Mrd. Schlüssel pro Sekunde.

Die Lösung ist BOINCs **anonymous platform** (`app_info.xml`):

1. `RUSTICL_ENABLE=radeonsi` für den BOINC-Dienst setzen ([config/20-opencl.conf](config/20-opencl.conf)).
2. Wrapper 1.5 `opencl_ati_101`, `dnetc521-linux-amd64-opencl` und `dnetc-gpu-1.5.ini` von `https://moowrap.net/download/` laden.
3. In der `.ini` (Windows-Zeilenenden!) `core=1` unter `[rc5-72]` ergänzen und `detached=no` setzen.
4. [config/job-opencl_ati_101-linux-local.xml](config/job-opencl_ati_101-linux-local.xml) und [config/app_info.xml](config/app_info.xml) dazulegen.
5. Alles **bei gestopptem BOINC-Client** nach `/var/lib/boinc/projects/moowrap.net/` kopieren, dann den Client starten.

## Alternative: OpenCL von AMD (ROCm)

Mit dem AMD-eigenen OpenCL aus ROCm 7.2.3 läuft Moo! auf derselben Karte schneller: etwa 10,5 statt 8,3 Mrd. Schlüssel pro Sekunde, Selbsttest ebenfalls 32/32. Die GPU-App von **Eternity II** läuft sogar nur damit. Mit Mesa allein brechen ihre Aufgaben ab (`GPU 0 does not exist; this runtime has 0`), siehe [eternity2-boinc-amd-linux](https://github.com/toczler/eternity2-boinc-amd-linux).

1. [config/get-rocm-opencl.sh](config/get-rocm-opencl.sh) lädt die AMD-Pakete (für Ubuntu 24.04), prüft die Prüfsummen und entpackt sie.
2. Nach `/opt/rocm-7.2.3` kopieren und einen eigenen Treiberordner nur für BOINC anlegen.
3. Mit [config/40-amd-opencl.conf](config/40-amd-opencl.conf) den BOINC-Dienst umstellen. Das gilt für die OpenCL-Aufgaben aller Projekte, der Rest des Systems bleibt bei Mesa.

Alle Befehle und Erklärungen stehen in der [englischen README](README.md).

Inoffizielle Anleitung, nicht verbunden mit Moo! Wrapper, distributed.net, BOINC oder AMD. Von **Toczler**, mit KI-Unterstützung (Claude). Lizenz: [MIT](LICENSE) (gilt nur für die Dateien in diesem Repo).

**Hotspot zu heiß?** Bei 135 statt 170 W ist der Hotspot etwa 8 °C kühler, Moo! nur 5 % langsamer: [rdna4-boinc-power-tuning](https://github.com/toczler/rdna4-boinc-power-tuning).
