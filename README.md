# Hardware load widgets

Two live-updating Windows desktop widgets inspired by the meters in `htop` and `nvtop`:

- `cpu-widget.ps1`: per-logical-CPU bars, total CPU, memory, process count, and uptime.
- `gpu-widget.ps1`: NVIDIA GPU/memory bars, clocks, temperature, power, and a rolling 60-second graph.

Requires Windows 10/11, PowerShell 7, and (for the GPU widget) an NVIDIA driver providing `nvidia-smi`.

Run both now:

```powershell
pwsh -File .\start-widgets.ps1
```

After installation, launch both from any terminal with:

```powershell
usage-widget
```

Install both at logon and start them:

```powershell
pwsh -File .\install.ps1
```

Drag either widget to move it; positions are remembered. Right-click a widget to close it.
