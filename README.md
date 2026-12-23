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

## Files in this repository

| File | Purpose |
|---|---|
| [config/app_info.xml](config/app_info.xml) | BOINC anonymous platform definition for Moo! (`dnetc`, version 105, `opencl_ati_101`) |
| [config/job-opencl_ati_101-linux-local.xml](config/job-opencl_ati_101-linux-local.xml) | Job file for the wrapper, runs the Linux OpenCL dnetc client |
| [config/20-opencl.conf](config/20-opencl.conf) | systemd drop-in that enables Rusticl on radeonsi for the BOINC service |

The Moo! wrapper and the distributed.net client are **not** included. Download them from the Moo! Wrapper project as shown above.

## Notes

Unofficial community guide, not affiliated with Moo! Wrapper, distributed.net, BOINC or AMD. By **Toczler**, with AI assistance (Claude). License: [MIT](LICENSE) (applies to the files in this repository only).
