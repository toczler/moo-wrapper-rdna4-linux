# Moo! Wrapper on Linux with an AMD RDNA4 GPU (Mesa Rusticl OpenCL)

*Deutsch: [README.de.md](README.de.md)*

Get [Moo! Wrapper](https://moowrap.net/) (BOINC, distributed.net RC5-72) GPU work on Linux with a recent AMD card and Mesa's Rusticl OpenCL, using BOINC's **anonymous platform** (`app_info.xml`).

## Problem

On Linux with a recent AMD GPU (RDNA4, e.g. RX 9060 XT / 9070 XT, `gfx120x`) and Mesa's Rusticl OpenCL driver, the Moo! Wrapper scheduler never sends GPU work:

```
[Moo! Wrapper] Requesting new tasks for AMD/ATI GPU
[Moo! Wrapper] Scheduler request completed: got 0 new tasks
```

The server gives no reason. Other OpenCL projects (e.g. Einstein@Home) run fine on the same card, and Windows users with the same cards do get Moo! work. The server apparently rejects this GPU/driver combination for the `opencl_ati_101` plan class.

The Linux app itself works on this hardware. The distributed.net client passes its built-in self-test (`dnetc -test rc5-72`: 32/32 passed) and crunches at about 8.3 Gkeys/s on an RX 9060 XT. Running it via BOINC's **anonymous platform** (`app_info.xml`) bypasses the server-side check.

There is also a [faster alternative with AMD's own OpenCL driver](#alternative-driver-amds-opencl-rocm), which the Eternity II GPU app needs as well.

## Tested setup

- Debian 13 (trixie), kernel 7.3, BOINC client 8.2.13
- AMD Radeon `gfx1200`, Mesa 26.1 (`mesa-opencl-icd`, Rusticl), OpenCL 3.0
- Moo! Wrapper 1.5 `opencl_ati_101`, dnetc v2.9112-521

## Prerequisite: Rusticl must expose the GPU

Rusticl hides radeonsi devices unless `RUSTICL_ENABLE=radeonsi` is set. Without it, dnetc reports `No OpenCL compatible devices found`. For the BOINC service, use a systemd drop-in ([config/20-opencl.conf](config/20-opencl.conf)):

```ini
# /etc/systemd/system/boinc-client.service.d/20-opencl.conf
[Service]
Environment=RUSTICL_ENABLE=radeonsi
Environment=RUSTICL_FEATURES=fp64
```

```sh
sudo systemctl daemon-reload
sudo systemctl restart boinc-client
```

## 1. Download the app files

The files are served from `https://moowrap.net/download/<filename>`:

```sh
mkdir moo && cd moo
for f in dnetc_wrapper_1.5_x86_64-pc-linux-gnu__opencl_ati_101 \
         dnetc521-linux-amd64-opencl \
         dnetc-gpu-1.5.ini; do
  curl -fO "https://moowrap.net/download/$f"
done
```

## 2. Adjust `dnetc-gpu-1.5.ini`

Two changes are needed. Note that the file uses **Windows line endings (CRLF)**, so keep them:

- **`core=1` in `[rc5-72]`:** The client does not recognize the GPU for automatic core selection ("Automatic processor type detection did not recognize the processor") and exits immediately. Core 1 (`CL 1-pipe`) was the fastest in `dnetc -bench rc5-72` on RDNA4.
- **`detached=no` in `[display]`:** With `detached=yes`, dnetc forks into the background on Linux, and the wrapper treats that as a premature exit.

```sh
sed -i -e 's/^\[rc5-72\]\r$/[rc5-72]\r\ncore=1\r/' \
       -e 's/^detached=yes\r$/detached=no\r/' dnetc-gpu-1.5.ini
grep -a -E 'core=|detached=' dnetc-gpu-1.5.ini   # check both lines are present
```

## 3. Create the job file

Copy [config/job-opencl_ati_101-linux-local.xml](config/job-opencl_ati_101-linux-local.xml) into the download folder, or create it with this content:

```xml
<job_desc>
 <task>
  <application>dnetc521-linux-amd64-opencl</application>
  <checkpoint_filename>chkpoint</checkpoint_filename>
  <command_line>-ini dnetc.ini -runoffline -multiok=1</command_line>
 </task>
</job_desc>
```

## 4. Create `app_info.xml`

Copy [config/app_info.xml](config/app_info.xml) into the download folder, or create it with this content:

```xml
<app_info>
  <app>
    <name>dnetc</name>
    <user_friendly_name>Distributed.net Client</user_friendly_name>
  </app>
  <file_info>
    <name>dnetc_wrapper_1.5_x86_64-pc-linux-gnu__opencl_ati_101</name>
    <executable/>
  </file_info>
  <file_info>
    <name>dnetc521-linux-amd64-opencl</name>
    <executable/>
  </file_info>
  <file_info>
    <name>dnetc-gpu-1.5.ini</name>
  </file_info>
  <file_info>
    <name>job-opencl_ati_101-linux-local.xml</name>
  </file_info>
  <app_version>
    <app_name>dnetc</app_name>
    <version_num>105</version_num>
    <platform>x86_64-pc-linux-gnu</platform>
    <plan_class>opencl_ati_101</plan_class>
    <avg_ncpus>0.5</avg_ncpus>
    <max_ncpus>1.0</max_ncpus>
    <coproc>
      <type>ATI</type>
      <count>1</count>
    </coproc>
    <file_ref>
      <file_name>dnetc_wrapper_1.5_x86_64-pc-linux-gnu__opencl_ati_101</file_name>
      <main_program/>
    </file_ref>
    <file_ref>
      <file_name>dnetc521-linux-amd64-opencl</file_name>
      <copy_file/>
    </file_ref>
    <file_ref>
      <file_name>dnetc-gpu-1.5.ini</file_name>
      <open_name>dnetc.ini</open_name>
      <copy_file/>
    </file_ref>
    <file_ref>
      <file_name>job-opencl_ati_101-linux-local.xml</file_name>
      <open_name>job.xml</open_name>
      <copy_file/>
    </file_ref>
  </app_version>
</app_info>
```

## 5. Install with the BOINC client stopped

Stop the client before placing or changing files in the project directory. BOINC records the file sizes. If a file changes while the client is running, BOINC treats it as missing, discards the app version and errors out all Moo! tasks.

```sh
P=/var/lib/boinc/projects/moowrap.net
sudo systemctl stop boinc-client
sudo install -o boinc -g boinc -m 775 dnetc_wrapper_1.5_x86_64-pc-linux-gnu__opencl_ati_101 dnetc521-linux-amd64-opencl "$P/"
sudo install -o boinc -g boinc -m 664 dnetc-gpu-1.5.ini job-opencl_ati_101-linux-local.xml app_info.xml "$P/"
sudo systemctl start boinc-client
```

The event log should show `[Moo! Wrapper] Found app_info.xml; using anonymous platform` with no "file missing" errors. Make sure "Use AMD GPU" is enabled in the Moo! project preferences, then update the project:

```sh
boinccmd --project http://moowrap.net/ update
```

## Result

Tasks are sent, complete and validate:

```
RC5-72: using core #1 (CL 1-pipe).
1 cruncher has been started.
RC5-72: Completed BB:8D9B5200:00000000 (64.00 stats units)
        0.00:00:33.22 - [8,272.48 Mkeys/s]
```

About 33 s per packet on an RX 9060 XT at its 170 W power limit, with exactly one `dnetc` process per task.

## Optional: test the client by hand first

```sh
RUSTICL_ENABLE=radeonsi ./dnetc521-linux-amd64-opencl -test rc5-72    # self-test, should pass 32/32
RUSTICL_ENABLE=radeonsi ./dnetc521-linux-amd64-opencl -bench rc5-72   # find the fastest core
```

If your system has an integrated GPU as well (e.g. Ryzen 7000/9000), dnetc lists it as a second OpenCL device. The BOINC wrapper passes `-devicenum` for the GPU that BOINC assigns, so only the dedicated card is used.

## Alternative driver: AMD's OpenCL (ROCm)

Everything above uses Mesa's Rusticl. The same `app_info.xml` setup also works with **AMD's own OpenCL driver** from ROCm, and it is faster on our card:

| OpenCL driver | dnetc speed (RX 9060 XT) | Self-test |
|---|---|---|
| Mesa Rusticl 26.1 | about 8.3 Gkeys/s | 32/32 |
| AMD ROCm 7.2.3 | about 10.5 Gkeys/s | 32/32 |

It is also **required for the GPU app of [Eternity II](https://boinc.eternityathome.org/eternity/)** (`opencl_e2_amd…`). That app only accepts the platform "AMD Accelerated Parallel Processing". With Rusticl alone, its GPU tasks stop after up to two minutes with:

```
bwgpu: GPU 0 does not exist; this runtime has 0 (no substitution)
```

Details for Eternity II: [eternity2-boinc-amd-linux](https://github.com/toczler/eternity2-boinc-amd-linux).

AMD has no ROCm 7.2.3 packages for Debian 13, so this uses the ones for Ubuntu 24.04, unpacked to `/opt` without adding a package source. There are no automatic updates.

**1. Download and unpack** (about 60 MB, SHA256 sums are checked) with [config/get-rocm-opencl.sh](config/get-rocm-opencl.sh). Run it in an empty folder:

```sh
mkdir rocm && cd rocm
bash /path/to/get-rocm-opencl.sh
```

**2. Install it for the BOINC service only.** The separate vendor folder keeps the rest of the system on Mesa:

```sh
sudo cp -a --no-preserve=ownership root/opt/rocm-7.2.3 /opt/
sudo mkdir -p /etc/boinc-client/opencl-vendors
echo /opt/rocm-7.2.3/lib/libamdocl64.so | sudo tee /etc/boinc-client/opencl-vendors/amdocl64.icd
```

**3. Check that BOINC's user sees the card.** It must be in the `render` group (`sudo usermod -aG render boinc`):

```sh
sudo -u boinc env LD_LIBRARY_PATH=/opt/rocm-7.2.3/lib ROCR_VISIBLE_DEVICES=0 \
  OCL_ICD_VENDORS=/etc/boinc-client/opencl-vendors clinfo -l
```

This should list exactly one device, your dedicated card (`gfx1200` here). If it shows the integrated GPU, use another number for `ROCR_VISIBLE_DEVICES`, here and in the next step.

**4. Switch the service over** with [config/40-amd-opencl.conf](config/40-amd-opencl.conf):

```sh
sudo cp 40-amd-opencl.conf /etc/systemd/system/boinc-client.service.d/
sudo systemctl daemon-reload
sudo systemctl restart boinc-client
```

The event log should now show a driver version like `3581.0 (HSA1.1,LC)` for the GPU. This affects the OpenCL tasks of **all** BOINC projects. To go back to Rusticl, delete `40-amd-opencl.conf`, then reload and restart again.

## Lower hotspot temperature

Moo! keeps every shader busy, so the hotspot runs hotter than with other projects (85–90 °C at 170 W on an RX 9060 XT). A lower power limit helps a lot: at 135 W the hotspot drops by about 8 °C for 5 % fewer keys. Measurements, a sweep script and a systemd service: [rdna4-boinc-power-tuning](https://github.com/toczler/rdna4-boinc-power-tuning).

## Files in this repository

| File | Purpose |
|---|---|
| [config/app_info.xml](config/app_info.xml) | BOINC anonymous platform definition for Moo! (`dnetc`, version 105, `opencl_ati_101`) |
| [config/job-opencl_ati_101-linux-local.xml](config/job-opencl_ati_101-linux-local.xml) | Job file for the wrapper, runs the Linux OpenCL dnetc client |
| [config/20-opencl.conf](config/20-opencl.conf) | systemd drop-in that enables Rusticl on radeonsi for the BOINC service |
| [config/get-rocm-opencl.sh](config/get-rocm-opencl.sh) | Downloads, checks and unpacks AMD's OpenCL runtime (optional) |
| [config/40-amd-opencl.conf](config/40-amd-opencl.conf) | systemd drop-in that switches the BOINC service to AMD's OpenCL (optional) |

The Moo! wrapper and the distributed.net client are **not** included. Download them from the Moo! Wrapper project as shown above.

## Notes

Unofficial community guide, not affiliated with Moo! Wrapper, distributed.net, BOINC or AMD. By **Toczler**, with AI assistance (Claude). License: [MIT](LICENSE) (applies to the files in this repository only).
