#!/bin/bash
# Download AMD's ROCm OpenCL runtime, check the SHA256 sums and unpack it to ./root.
# Does not need root and does not install anything.
set -euo pipefail
V=7.2.3
R=https://repo.radeon.com/rocm/apt/$V
curl -fsS "$R/dists/noble/main/binary-amd64/Packages" -o Packages
for p in rocm-core hsa-rocr comgr rocprofiler-register rocm-opencl; do
  awk -v p="$p" '$1=="Package:"{f=($2==p)} f&&$1=="Filename:"{n=$2} f&&$1=="SHA256:"{s=$2} END{print s, n}' Packages
done > list.txt
while read -r sum file; do
  deb=$(basename "$file")
  curl -fsS "$R/$file" -o "$deb"
  echo "$sum  $deb" | sha256sum -c
  dpkg-deb -x "$deb" root
done < list.txt
echo "Unpacked to $PWD/root/opt/rocm-$V"
