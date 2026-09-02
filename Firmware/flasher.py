import subprocess
import os
import sys

PORT = "/dev/ttyUSB0"
PROJECT_DIR = os.path.dirname(os.path.abspath(__file__))

BUILD_DIR = os.path.join(
    PROJECT_DIR,
    ".pio",
    "build",
    "esp32dev"
)
PYTHON = sys.executable

def run(cmd):
    print("\n>", " ".join(cmd))
    result = subprocess.run(cmd)
    if result.returncode != 0:
        exit(result.returncode)

# 2) Percorsi dei binari
bootloader = os.path.join(BUILD_DIR, "bootloader.bin")
partitions = os.path.join(BUILD_DIR, "partitions.bin")
firmware = os.path.join(BUILD_DIR, "firmware.bin")

for f in [bootloader, partitions, firmware]:
    if not os.path.exists(f):
        print(f"File mancante: {f}")
        sys.exit(1)


# 4) Flash
run([
    PYTHON,
    "-m",
    "esptool",
    "--chip",
    "esp32",
    "--port",
    PORT,
    "--baud",
    "115200",
    "--no-stub",
    "write-flash",
    "0x1000",
    bootloader,
    "0x8000",
    partitions,
    "0x10000",
    firmware
])


print("\nFlash completato!")